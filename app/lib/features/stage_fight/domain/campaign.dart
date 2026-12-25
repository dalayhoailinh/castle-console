import 'dart:math';

import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/entities/hero.dart';
import '../../account_state/domain/entities/hero_stages.dart';
import '../../autopilot/domain/hero_goals.dart';
import '../../settings/domain/entities/account_settings.dart';
import 'entities/fight.dart';
import 'hero_ladder.dart';
import 'stage_search.dart';

abstract final class Campaign {
  static const eliteNeedsNormal = 3; // elite point p opens at normal 3p
  static const chapterPoints = 18;
  static const hired = HeroForm(1, 1, 1, 0);

  // Skips points the game hides
  static HeroStage? nextNormal(HeroStages stages, GameTables tables) {
    final from = stages.normalReached + 1;
    for (var p = from; p < from + chapterPoints; p++) {
      final stage = tables.heroStages[(HeroStages.normalMode, p)];
      if (stage != null) return stage;
    }
    return null;
  }

  static HeroStage? nextElite(HeroStages stages, GameTables tables) {
    final stage =
        tables.heroStages[(HeroStages.eliteMode, stages.eliteReached + 1)];
    if (stage == null) return null;
    return stages.normalReached >= eliteNeedsNormal * stage.point
        ? stage
        : null;
  }

  static HeroStage? target(
    AccountState state,
    GameTables tables, {
    int mode = HeroStages.normalMode,
  }) {
    final stages = state.heroStages;
    if (stages == null) return null;
    return mode == HeroStages.eliteMode
        ? nextElite(stages, tables)
        : nextNormal(stages, tables);
  }

  static final _ordered = Expando<List<HeroStage>>();

  static List<HeroStage> inOrder(GameTables tables) {
    double at(HeroStage s) => s.mode == HeroStages.eliteMode
        ? s.point * eliteNeedsNormal + 0.5
        : s.point.toDouble();
    return _ordered[tables] ??= [...tables.heroStages.values]
      ..sort((a, b) => at(a).compareTo(at(b)));
  }

  static HeroStage? dropStage(int item, AccountState state, GameTables tables) {
    final stages = state.heroStages;
    final ahead = [
      for (final s in inOrder(tables))
        if (stages == null || !s.starred || stages.stars(s.mode, s.point) == 0)
          s,
    ];
    return HeroGoals.dropFor(item, 1, {...?state.bag}, tables, ahead)?.$2;
  }

  static List<(int, int, int)> needs(
    SearchGoal goal,
    AccountState state,
    GameTables tables,
  ) {
    final bag = {...?state.bag};
    final out = <(int, int, int)>[];
    for (final id in goal.team) {
      final want = goal.forms[id];
      if (want == null) continue;
      final have = goal.now[id];
      var rank = have?.rank ?? hired.rank;
      var mask = have?.mask ?? hired.mask;
      while (rank <= want.rank) {
        final slots = tables.heroGear[(id, rank)] ?? const <int>[];
        final needed = rank == want.rank ? want.mask : HeroForm.fullGear;
        for (var i = 0; i < slots.length; i++) {
          final gear = slots[i];
          if (gear == 0 || mask >> i & 1 == 1 || needed >> i & 1 == 0) continue;
          if ((bag[gear] ?? 0) > 0) {
            bag[gear] = bag[gear]! - 1;
            continue;
          }
          out.add((id, gear, 1));
        }
        rank++;
        mask = 0;
      }
      final medal = tables.medalOf(id);
      if (medal == null) continue;
      var count = 0;
      for (var s = have == null ? 0 : have.star; s < want.star; s++) {
        count += HeroGoals.medals[s];
      }
      final spare = min(bag[medal] ?? 0, count);
      bag[medal] = (bag[medal] ?? 0) - spare;
      if (count > spare) out.add((id, medal, count - spare));
    }
    return out;
  }

  static bool reached(Map<int, HeroForm> forms, AccountState state) {
    final owned = {
      for (final h in state.heroes ?? const <OwnedHero>[])
        h.heroId: HeroForm.of(h),
    };
    return forms.entries.every((e) {
      final have = owned[e.key];
      final want = e.value;
      return have != null &&
          have.level >= want.level &&
          have.star >= want.star &&
          (have.rank > want.rank ||
              have.rank == want.rank && have.mask & want.mask == want.mask);
    });
  }

  // Pieces of rank r need goal r + 1
  static Map<int, HeroGoal> goals(
    Map<int, HeroForm> forms,
    AccountState state,
  ) {
    final owned = {
      for (final h in state.heroes ?? const <OwnedHero>[]) h.heroId: h,
    };
    return {
      for (final MapEntry(key: id, value: form) in forms.entries)
        if (owned[id] == null || HeroForm.of(owned[id]!) != form)
          id: HeroGoal(
            level: form.level,
            rank: form.mask != 0
                ? min(form.rank + 1, HeroGoals.topRank)
                : form.rank,
            star: form.star,
            levelFromRank: false,
          ),
    };
  }

  static Map<int, HeroGoal> mergedGoals(
    Iterable<SearchGoal> teams,
    AccountState state,
    Map<int, HeroGoal> waiting,
  ) {
    final merged = {...waiting};
    for (final team in teams) {
      for (final MapEntry(key: id, value: next) in goals(
        team.forms,
        state,
      ).entries) {
        final had = merged[id];
        merged[id] = had == null
            ? next
            : HeroGoal(
                level: max(had.level, next.level),
                rank: max(had.rank, next.rank),
                star: max(had.star, next.star),
                levelFromRank: false,
              );
      }
    }
    return merged;
  }

  static Map<int, HeroGoal> whileWaiting(
    List<int> team,
    AccountState state,
    Set<int> keepStars,
    GameTables tables,
  ) {
    final owned = [
      for (final h in state.heroes ?? const <OwnedHero>[])
        if (team.contains(h.heroId)) h,
    ]..sort((a, b) => team.indexOf(a.heroId) - team.indexOf(b.heroId));
    final level = HeroGoals.levelCap(state.lordLevel);
    bool gearLeft(OwnedHero h) =>
        h.equipMask & HeroGoals.fullGear == HeroGoals.fullGear ||
        HeroGoals.missingGear(
          h,
          h.enhance + 1,
          tables,
        ).any((g) => HeroGoals.wearable(g.$1, state.lordLevel, tables));
    final growing = owned.any(
      (h) => h.level < level || (h.enhance < HeroGoals.topRank && gearLeft(h)),
    );
    final goals = <int, HeroGoal>{};
    for (final h in owned) {
      final goal = HeroGoal(
        level: max(h.level, level),
        rank: h.enhance < HeroGoals.topRank && gearLeft(h)
            ? h.enhance + 1
            : h.enhance,
        star:
            growing ||
                keepStars.contains(h.heroId) ||
                !HeroLadder.canStar(h.heroId, h.star, state, tables)
            ? h.star
            : h.star + 1,
        levelFromRank: false,
      );
      if (goal.level > h.level || goal.rank > h.enhance || goal.star > h.star) {
        goals[h.heroId] = goal;
      }
    }
    return goals;
  }

  static AccountSettings appOnly(AccountSettings user, Map<int, HeroGoal> app) {
    return user
        .withFlag(BoolSetting.stagePriority, true)
        .withList(ListSetting.heroPriority, [...app.keys])
        .withTargets(TargetSetting.heroLevel, {
          for (final MapEntry(key: id, value: g) in app.entries) id: g.level,
        })
        .withTargets(TargetSetting.heroRank, {
          for (final MapEntry(key: id, value: g) in app.entries) id: g.rank,
        })
        .withTargets(TargetSetting.heroStar, {
          for (final MapEntry(key: id, value: g) in app.entries) id: g.star,
        });
  }

  static (int, HeroStage?)? working(
    AccountState account,
    AccountSettings user,
    Map<int, HeroGoal> goals,
    GameTables tables,
  ) {
    final s = appOnly(user, goals);
    for (final id in s.list(ListSetting.heroPriority)) {
      switch (HeroGoals.need(id, account, s, tables)) {
        case HeroGearShort(:final stage?) || HeroMedalsShort(:final stage?):
          return (id, stage);
        case HeroLevelReady() ||
            HeroExpShort() ||
            HeroRankReady() ||
            HeroStarReady():
          return (id, null);
        default:
          continue;
      }
    }
    return null;
  }

  static String rosterOf(AccountState account) => [
    account.lordLevel,
    for (final h in account.heroes ?? const <OwnedHero>[])
      '${h.heroId}:${h.level}:${h.enhance}:${h.star}:'
          '${h.equipMask}',
  ].join(',');

  static String teamOf(HeroStage stage, List<int> team) =>
      '${stage.mode},${stage.point}|${([...team]..sort()).join(',')}';

  static String formsOf(List<int> team, Map<int, HeroForm> forms) => [
    for (final id in [...team]..sort())
      if (forms[id] case final f?) '${f.level}:${f.rank}:${f.star}:${f.mask}',
  ].join(',');
}
