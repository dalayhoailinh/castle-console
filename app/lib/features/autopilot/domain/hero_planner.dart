import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/entities/hero.dart';
import '../../settings/domain/entities/account_settings.dart';
import 'entities/intent.dart';
import 'hero_goals.dart';

abstract final class HeroPlanner {
  static List<Intent> decide({
    required AccountState state,
    required AccountSettings settings,
    required GameTables tables,
    required DateTime now,
    Set<String> givenUp = const {},
  }) {
    final heroes = state.heroes;
    final bag = state.bag;
    final queues = state.heroQueues;
    if (heroes == null || bag == null || queues == null) return const [];
    final priority = settings.list(ListSetting.heroPriority);
    final ordered = [...heroes]
      ..sort((a, b) {
        final pa = priority.indexOf(a.heroId);
        final pb = priority.indexOf(b.heroId);
        if (pa != pb) return (pa < 0 ? 1 << 20 : pa) - (pb < 0 ? 1 << 20 : pb);
        return a.heroId.compareTo(b.heroId);
      });
    final focus = priority.isEmpty && !settings.flag(BoolSetting.stageFight)
        ? ordered
        : [
            for (final h in ordered)
              if (priority.contains(h.heroId)) h,
          ];
    return [
      if (settings.flag(BoolSetting.heroLevelUp))
        ?_level(ordered, state, settings, tables, givenUp),
      if (settings.flag(BoolSetting.heroRankUp))
        ?_rank(
          focus,
          bag,
          queues.rank,
          state.lordLevel,
          settings,
          tables,
          givenUp,
        ),
      if (settings.flag(BoolSetting.heroStarUp))
        ?_star(focus, bag, queues.star, settings, tables, givenUp),
      if (settings.flag(BoolSetting.heroHire))
        ?_hire(heroes, bag, priority, tables, givenUp),
      if (settings.flag(BoolSetting.heroFreeDraw))
        if (state.heroGacha case final gacha? when gacha.freeReady(now))
          Intent(
            key:
                'hero:draw:${gacha.freeUsed}:${gacha.nextFreeAt.millisecondsSinceEpoch}',
            why: FreeDrawReady(
              now.isBefore(gacha.resetAt) ? gacha.freeUsed : 0,
            ),
            action: const HeroFreeDrawAction(),
          ),
    ];
  }

  static Intent? _level(
    List<OwnedHero> heroes,
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    Set<String> givenUp,
  ) {
    final pool = state.heroExpPool;
    if (pool == null || tables.heroLevels.isEmpty) return null;
    final ticked = settings.list(ListSetting.heroPriority);
    for (final hero in heroes) {
      if (!ticked.contains(hero.heroId)) continue;
      final goal = HeroGoals.of(hero.heroId, hero, settings, tables);
      if (hero.level >= goal.level) continue;
      if (!HeroGoals.canLevel(hero, state.lordLevel)) continue;
      final key = 'hero:level:${hero.heroId}:${hero.level}';
      if (givenUp.contains(key)) continue;
      final need = HeroGoals.expToNext(hero, tables);
      if (pool < need) return null;
      return Intent(
        key: key,
        why: HeroLevelWanted(hero.heroId, hero.level, goal.level, pool, need),
        action: HeroLevelUpAction(hero.heroId, need),
      );
    }
    return null;
  }

  static Intent? _rank(
    List<OwnedHero> heroes,
    Map<int, int> bag,
    HeroQueue? queue,
    int? lordLevel,
    AccountSettings settings,
    GameTables tables,
    Set<String> givenUp,
  ) {
    if (queue != null) return null;
    for (final hero in heroes) {
      final maxRank = HeroGoals.of(hero.heroId, hero, settings, tables).rank;
      final slots = tables.heroGear[(hero.heroId, hero.enhance)];
      if (slots == null) continue;
      final mask = hero.equipMask;
      if (mask & HeroGoals.fullGear == HeroGoals.fullGear) {
        final key = 'hero:rank:${hero.heroId}:${hero.enhance}';
        if (hero.enhance >= maxRank || givenUp.contains(key)) continue;
        return Intent(
          key: key,
          why: HeroGearReady(hero.heroId, hero.enhance),
          action: HeroUpAction(HeroUp.rank, hero.heroId),
        );
      }
      if (hero.enhance > HeroGoals.lastGearRank(maxRank)) continue;
      for (var i = 0; i < slots.length; i++) {
        final item = slots[i];
        if (item == 0 || mask >> i & 1 == 1) continue;
        if ((bag[item] ?? 0) > 0) {
          final key = 'hero:wear:${hero.heroId}:$i:$mask';
          if (hero.level < (tables.heroGearLevels[item] ?? 0) ||
              givenUp.contains(key)) {
            continue;
          }
          return Intent(
            key: key,
            why: GearInBag(hero.heroId, item),
            action: HeroWearAction(hero.heroId, i, item),
          );
        }
        if (!HeroGoals.wearable(item, lordLevel, tables)) continue;
        final make = _combinable(item, bag, tables, 0);
        final key = 'hero:combine:$make:${bag[make] ?? 0}';
        if (make != null && !givenUp.contains(key)) {
          return Intent(
            key: key,
            why: TrophyWanted(hero.heroId, item, make),
            action: GearCombineAction(make),
          );
        }
      }
    }
    return null;
  }

  static int? _combinable(
    int item,
    Map<int, int> bag,
    GameTables tables,
    int depth,
  ) {
    final parts = tables.gearRecipes[item];
    if (parts == null || parts.isEmpty || depth > 3) return null;
    final need = <int, int>{};
    for (final (part, count) in parts) {
      need[part] = (need[part] ?? 0) + count;
    }
    if (need.entries.every((e) => (bag[e.key] ?? 0) >= e.value)) return item;
    for (final MapEntry(key: part, value: count) in need.entries) {
      if ((bag[part] ?? 0) >= count) continue;
      final make = _combinable(part, bag, tables, depth + 1);
      if (make != null) return make;
    }
    return null;
  }

  static Intent? _star(
    List<OwnedHero> heroes,
    Map<int, int> bag,
    HeroQueue? queue,
    AccountSettings settings,
    GameTables tables,
    Set<String> givenUp,
  ) {
    if (queue != null) return null;
    for (final hero in heroes) {
      final item = tables.medalOf(hero.heroId);
      if (item == null || hero.star >= HeroGoals.medals.length) continue;
      if (hero.star >= HeroGoals.of(hero.heroId, hero, settings, tables).star) {
        continue;
      }
      final need = HeroGoals.medals[hero.star];
      final have = bag[item] ?? 0;
      final key = 'hero:star:${hero.heroId}:${hero.star}';
      if (have < need || givenUp.contains(key)) continue;
      return Intent(
        key: key,
        why: MedalsWanted(hero.heroId, have, need),
        action: HeroUpAction(HeroUp.star, hero.heroId),
      );
    }
    return null;
  }

  static Intent? _hire(
    List<OwnedHero> heroes,
    Map<int, int> bag,
    List<int> priority,
    GameTables tables,
    Set<String> givenUp,
  ) {
    final owned = {for (final h in heroes) h.heroId};
    final need = HeroGoals.medals.first;
    final candidates = [
      ...priority,
      ...{...tables.heroMedals.values}.toList()..sort(),
    ];
    for (final hero in candidates) {
      final key = 'hero:hire:$hero';
      if (owned.contains(hero) || givenUp.contains(key)) continue;
      final item = tables.medalOf(hero);
      final have = item == null ? 0 : bag[item] ?? 0;
      if (have < need) continue;
      return Intent(
        key: key,
        why: MedalsWanted(hero, have, need),
        action: HeroUpAction(HeroUp.hire, hero),
      );
    }
    return null;
  }
}
