import 'dart:math';

import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/entities/hero.dart';
import '../../account_state/domain/entities/hero_stages.dart';
import '../../settings/domain/entities/account_settings.dart';

class HeroGoal {
  final int level; // 0 = none
  final int rank;
  final int star;
  final bool levelFromRank;

  const HeroGoal({
    required this.level,
    required this.rank,
    required this.star,
    required this.levelFromRank,
  });
}

sealed class HeroNeed {
  const HeroNeed();
}

final class HeroGoalReached extends HeroNeed {
  const HeroGoalReached();
}

final class HeroLevelCapped extends HeroNeed {
  final int lordLevel;

  const HeroLevelCapped(this.lordLevel);
}

final class HeroExpShort extends HeroNeed {
  final int target;
  final int pool;
  final int need;

  const HeroExpShort(this.target, this.pool, this.need);
}

final class HeroLevelReady extends HeroNeed {
  final int target;

  const HeroLevelReady(this.target);
}

final class HeroGearLevelShort extends HeroNeed {
  final int gear;
  final int level;

  const HeroGearLevelShort(this.gear, this.level);
}

// stage null = dropped by no passed stage
final class HeroGearShort extends HeroNeed {
  final int gear;
  final int item;
  final HeroStage? stage;

  const HeroGearShort(this.gear, this.item, this.stage);
}

final class HeroRankReady extends HeroNeed {
  final int rank;

  const HeroRankReady(this.rank);
}

final class HeroMedalsShort extends HeroNeed {
  final int have;
  final int need;
  final HeroStage? stage;

  const HeroMedalsShort(this.have, this.need, this.stage);
}

final class HeroStarReady extends HeroNeed {
  final int star;

  const HeroStarReady(this.star);
}

final class HeroNotOwned extends HeroNeed {
  const HeroNotOwned();
}

abstract final class HeroGoals {
  static const medals = [10, 20, 50, 100, 150];
  static const maxStar = 5;
  static const fullGear = 63;
  static const topRank = 8;
  static const topLevel = 60;
  static const freeLevels = 15; // open to any lord
  static const _maxRecipeDepth = 3;

  static HeroGoal of(
    int hero,
    OwnedHero? owned,
    AccountSettings settings,
    GameTables tables,
  ) {
    final rank =
        settings.targets(TargetSetting.heroRank)[hero] ??
        settings.number(IntSetting.heroMaxRank);
    final set = settings.targets(TargetSetting.heroLevel)[hero] ?? 0;
    final forRank = settings.flag(BoolSetting.heroRankUp)
        ? levelForRank(hero, owned?.enhance ?? 1, rank, tables)
        : 0;
    return HeroGoal(
      level: max(set, forRank),
      rank: rank,
      star: settings.targets(TargetSetting.heroStar)[hero] ?? maxStar,
      levelFromRank: forRank > set,
    );
  }

  static int lastGearRank(int goal) => goal >= topRank ? goal : goal - 1;

  static int levelForRank(int hero, int from, int rank, GameTables tables) {
    var level = 0;
    for (var r = from; r <= lastGearRank(rank); r++) {
      for (final item in tables.heroGear[(hero, r)] ?? const <int>[]) {
        level = max(level, tables.heroGearLevels[item] ?? 0);
      }
    }
    return level;
  }

  static int levelCap(int? lordLevel) =>
      lordLevel == null ? topLevel : max(freeLevels, lordLevel);

  static bool wearable(int gear, int? lordLevel, GameTables tables) =>
      (tables.heroGearLevels[gear] ?? 0) <= levelCap(lordLevel);

  static bool canLevel(OwnedHero hero, int? lordLevel) =>
      hero.level < freeLevels || hero.level < (lordLevel ?? freeLevels);

  static int expToNext(OwnedHero hero, GameTables tables) =>
      max(0, (tables.heroLevels[hero.level] ?? 0) - hero.exp);

  static List<(int, int)> missingGear(
    OwnedHero hero,
    int rankGoal,
    GameTables tables,
  ) {
    final mask = hero.equipMask;
    final full = mask & fullGear == fullGear;
    final rank = full ? hero.enhance + 1 : hero.enhance;
    if (rank > lastGearRank(rankGoal)) return const [];
    final slots = tables.heroGear[(hero.heroId, rank)];
    if (slots == null) return const [];
    final counts = <int, int>{};
    for (var i = 0; i < slots.length; i++) {
      if (slots[i] != 0 && (full || mask >> i & 1 == 0)) {
        counts[slots[i]] = (counts[slots[i]] ?? 0) + 1;
      }
    }
    return [for (final e in counts.entries) (e.key, e.value)];
  }

  static bool craftable(
    int item,
    int short,
    Map<int, int> bag,
    GameTables tables, [
    int depth = 0,
  ]) {
    final recipe = tables.gearRecipes[item];
    if (recipe == null || recipe.isEmpty || depth > _maxRecipeDepth) {
      return false;
    }
    return recipe.every((p) {
      final need = p.$2 * short - (bag[p.$1] ?? 0);
      return need <= 0 || craftable(p.$1, need, bag, tables, depth + 1);
    });
  }

  static (int, HeroStage)? dropFor(
    int item,
    int short,
    Map<int, int> bag,
    GameTables tables,
    List<HeroStage> open, [
    int depth = 0,
  ]) {
    final stage = open.where((s) => s.items.contains(item)).firstOrNull;
    if (stage != null) return (item, stage);
    if (depth > _maxRecipeDepth) return null;
    for (final (part, count)
        in tables.gearRecipes[item] ?? const <(int, int)>[]) {
      final need = count * short - (bag[part] ?? 0);
      if (need <= 0) continue;
      final leaf = dropFor(part, need, bag, tables, open, depth + 1);
      if (leaf != null) return leaf;
    }
    return null;
  }

  static List<HeroStage> passed(HeroStages stages, GameTables tables) => [
    for (final s in tables.heroStages.values)
      if (s.starred && stages.stars(s.mode, s.point) > 0) s,
  ]..sort(bestFirst);

  static int bestFirst(HeroStage a, HeroStage b) {
    final byMode = a.mode.compareTo(b.mode);
    if (byMode != 0) return byMode;
    final bySta = a.stamina.compareTo(b.stamina);
    return bySta != 0 ? bySta : b.point.compareTo(a.point);
  }

  static HeroNeed need(
    int heroId,
    AccountState state,
    AccountSettings settings,
    GameTables tables,
  ) {
    final hero = state.heroes?.where((h) => h.heroId == heroId).firstOrNull;
    if (hero == null) return const HeroNotOwned();
    final goal = of(heroId, hero, settings, tables);
    final bag = state.bag ?? const <int, int>{};
    final stages = state.heroStages;
    final open = stages == null ? const <HeroStage>[] : passed(stages, tables);
    final low = hero.level < goal.level;
    final capped = low && !canLevel(hero, state.lordLevel);
    if (low && !capped) {
      final cost = expToNext(hero, tables);
      final pool = state.heroExpPool ?? 0;
      return pool >= cost
          ? HeroLevelReady(goal.level)
          : HeroExpShort(goal.level, pool, cost);
    }
    final full = hero.equipMask & fullGear == fullGear;
    final next = hero.enhance + 1;
    if (hero.enhance < goal.rank && full) return HeroRankReady(next);
    HeroNeed? blocked;
    for (final (gear, count) in missingGear(hero, goal.rank, tables)) {
      if (!wearable(gear, state.lordLevel, tables)) {
        blocked ??= HeroGearLevelShort(gear, tables.heroGearLevels[gear]!);
        continue;
      }
      final have = bag[gear] ?? 0;
      if (have >= count) {
        final level = tables.heroGearLevels[gear] ?? 0;
        if (hero.level < level) return HeroGearLevelShort(gear, level);
        continue;
      }
      final leaf = dropFor(gear, count - have, bag, tables, open);
      if (leaf == null && craftable(gear, count - have, bag, tables)) continue;
      return HeroGearShort(gear, leaf?.$1 ?? gear, leaf?.$2);
    }
    if (hero.star < goal.star && hero.star < medals.length) {
      final item = tables.medalOf(heroId);
      final have = item == null ? 0 : bag[item] ?? 0;
      final need = medals[hero.star];
      if (have >= need) return HeroStarReady(hero.star + 1);
      return HeroMedalsShort(
        have,
        need,
        open.where((s) => item != null && s.medal == item).firstOrNull,
      );
    }
    if (blocked != null) return blocked;
    return capped
        ? HeroLevelCapped(state.lordLevel ?? freeLevels)
        : const HeroGoalReached();
  }
}
