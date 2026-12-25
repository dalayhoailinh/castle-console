import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/hero.dart';
import 'package:app/features/account_state/domain/entities/hero_stages.dart';
import 'package:app/features/autopilot/domain/auto_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/autopilot/domain/hero_goals.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

final now = DateTime(2026, 12, 8, 6);

HeroStage stage(
  int mode,
  int point, {
  int stamina = 6,
  int medal = 0,
  List<int> items = const [],
  int exp = 0,
}) => HeroStage(
  mode: mode,
  point: point,
  chapter: 1,
  index: point,
  starred: true,
  stamina: stamina,
  medal: medal,
  items: items,
  name: 'Ải $point',
  exp: exp,
);

final tables = GameTables(
  heroLevels: const {1: 65, 2: 73, 40: 30000, 56: 129660, 57: 140021},
  heroMedals: const {307: 6},
  heroGear: const {
    (6, 3): [86, 86, 86, 86, 86, 86],
    (6, 4): [21, 21, 21, 21, 21, 21],
  },
  heroGearLevels: const {86: 45, 21: 50},
  heroStages: {
    (1, 3): stage(1, 3, items: [517], exp: 180),
    (1, 6): stage(1, 6, stamina: 8, items: [21], exp: 3000),
    (2, 1): stage(2, 1, stamina: 12, medal: 307, exp: 7000),
  },
  gearRecipes: const {
    86: [(417, 1)],
    417: [(517, 10)],
  },
  vipEliteRuns: const {10: 255},
);

OwnedHero hero(
  int id, {
  int level = 60,
  int exp = 0,
  int rank = 3,
  int star = 1,
  int mask = 0,
}) => OwnedHero(
  heroId: id,
  level: level,
  exp: exp,
  enhance: rank,
  star: star,
  equipMask: mask,
  skills: const [1, 1, 1, 1],
);

AccountState account({
  List<OwnedHero> heroes = const [],
  Map<int, int> bag = const {},
  int? pool,
  int lordLevel = 57,
  List<int>? normal,
  int stamina = 100,
}) => const AccountState()
    .apply(BagPartLoaded(first: true, items: bag))
    .apply(HeroesPartLoaded(first: true, heroes: heroes))
    .apply(
      RoleLoaded(
        gems: 0,
        stamina: stamina,
        vipLevel: 10,
        lordLevel: lordLevel,
        heroExpPool: pool,
        heroQueues: const HeroQueues(),
        stages: HeroStages(
          normalStars: normal ?? List.filled(48, 3),
          eliteStars: List.filled(48, 3),
          normalReached: 144,
          eliteReached: 48,
          stamina: stamina,
          staminaAt: now,
        ),
      ),
    );

List<AutoAction> plan(AccountState state, AccountSettings s) => [
  for (final i in AutoPlanner.decide(
    state: state,
    settings: s,
    tables: tables,
    now: now,
  ))
    if (i.action case final AutoAction a
        when a is HeroLevelUpAction || a is SweepStageAction)
      a,
];

const levelUp = AccountSettings();

void main() {
  group('mục tiêu', () {
    test('rank goal raises the level goal to its gear', () {
      final s = levelUp.withFlag(BoolSetting.heroRankUp, true).withTargets(
        TargetSetting.heroRank,
        {6: 4},
      );
      final goal = HeroGoals.of(6, hero(6, level: 40), s, tables);
      expect(goal.level, 45, reason: 'rank 3 gear makes rank 4');
      expect(goal.levelFromRank, isTrue);
      expect(HeroGoals.of(6, hero(6), levelUp, tables).level, 0);
    });

    test('level up from the pool, the table EXP less what the hero has', () {
      final s = levelUp.withFlag(BoolSetting.heroLevelUp, true).withTargets(
        TargetSetting.heroLevel,
        {6: 45},
      );
      final state = account(
        heroes: [hero(6, level: 40, exp: 1000)],
        pool: 50000,
      );
      final ticked = s.withList(ListSetting.heroPriority, const [6]);
      expect(plan(state, ticked), [const HeroLevelUpAction(6, 29000)]);
      expect(plan(state, s), isEmpty, reason: 'only ticked heroes');
      expect(plan(state, levelUp), isEmpty, reason: 'off by default');
    });

    test('a short pool waits for the first hero', () {
      final s = levelUp.withFlag(BoolSetting.heroLevelUp, true).withTargets(
        TargetSetting.heroLevel,
        {6: 45, 7: 2},
      );
      final state = account(
        heroes: [hero(6, level: 40), hero(7, level: 1)],
        pool: 100,
      );
      expect(
        plan(state, s.withList(ListSetting.heroPriority, const [6, 7])),
        isEmpty,
      );
    });

    test('not past the lord level from 15 on', () {
      final s = levelUp
          .withFlag(BoolSetting.heroLevelUp, true)
          .withTargets(TargetSetting.heroLevel, {6: 58})
          .withList(ListSetting.heroPriority, const [6]);
      final state = account(heroes: [hero(6, level: 57)], pool: 1 << 30);
      expect(plan(state, s), isEmpty);
      expect(plan(account(heroes: [hero(6, level: 56)], pool: 1 << 30), s), [
        const HeroLevelUpAction(6, 129660),
      ]);
      final only = s.withTargets(TargetSetting.heroRank, {6: 3}).withTargets(
        TargetSetting.heroStar,
        {6: 1},
      );
      expect(HeroGoals.need(6, state, only, tables), isA<HeroLevelCapped>());
    });
  });

  group('xong thì dừng', () {
    final all = const AccountSettings()
        .withFlag(BoolSetting.heroStages, true)
        .withFlag(BoolSetting.stagePriority, true)
        .withFlag(BoolSetting.heroLevelUp, true)
        .withFlag(BoolSetting.heroRankUp, true)
        .withFlag(BoolSetting.heroStarUp, true)
        .withList(ListSetting.heroPriority, const [6])
        .withTargets(TargetSetting.heroLevel, {6: 40})
        .withTargets(TargetSetting.heroRank, {6: 4})
        .withTargets(TargetSetting.heroStar, {6: 1});

    List<AutoAction> actions(AccountState state) => [
      for (final i in AutoPlanner.decide(
        state: state,
        settings: all,
        tables: tables,
        now: now,
      ))
        if (i.action case final AutoAction a
            when a is HeroLevelUpAction ||
                a is HeroUpAction ||
                a is HeroWearAction ||
                a is SweepStageAction)
          a,
    ];

    test('goals reached: nothing, others left alone', () {
      final state = account(
        heroes: [
          hero(6, level: 40, rank: 4, mask: 0),
          hero(7, level: 60, rank: 3, mask: 63),
        ],
        bag: {21: 6, 86: 6, 307: 99},
        pool: 1 << 30,
      );
      expect(actions(state), isEmpty);
      expect(HeroGoals.need(6, state, all, tables), isA<HeroGoalReached>());
    });

    test('capped by the lord: the column still says what is farmed', () {
      final s = all.withTargets(TargetSetting.heroLevel, {6: 60});
      final state = account(heroes: [hero(6, level: 57, mask: 0)]);
      expect(HeroGoals.need(6, state, s, tables), isA<HeroGearShort>());
    });
  });

  group('điều kiện', () {
    test('gear above the lord level: no sweep, no combine, said so', () {
      final s = const AccountSettings()
          .withFlag(BoolSetting.heroStages, true)
          .withFlag(BoolSetting.stagePriority, true)
          .withFlag(BoolSetting.heroRankUp, true)
          .withList(ListSetting.heroPriority, const [6])
          .withTargets(TargetSetting.heroRank, {6: 4})
          .withTargets(TargetSetting.heroStar, {6: 1});
      List<AutoAction> actions(int lord) => [
        for (final i in AutoPlanner.decide(
          state: account(
            heroes: [hero(6, level: lord, mask: 0)],
            bag: {517: 10},
            lordLevel: lord,
          ),
          settings: s,
          tables: tables,
          now: now,
        ))
          if (i.action case final AutoAction a
              when a is GearCombineAction || a is SweepStageAction)
            a,
      ];
      expect(actions(40), isEmpty, reason: 'rank 3 gear needs 45');
      expect(actions(45), isNotEmpty);
      final need = HeroGoals.need(
        6,
        account(heroes: [hero(6, level: 40, mask: 0)], lordLevel: 40),
        s,
        tables,
      );
      expect(need, isA<HeroGearLevelShort>());
    });
  });

  group('quét ải theo mục tiêu', () {
    final priority = levelUp
        .withFlag(BoolSetting.heroStages, true)
        .withFlag(BoolSetting.stagePriority, true)
        .withFlag(BoolSetting.heroLevelUp, true)
        .withList(ListSetting.heroPriority, const [6]);

    test('pool short: the passed stage with the most EXP a STA', () {
      final s = priority
          .withTargets(TargetSetting.heroLevel, {6: 45})
          .withTargets(TargetSetting.heroStar, {6: 1});
      final state = account(
        heroes: [hero(6, level: 40, mask: 63, rank: 4)],
        bag: {21: 6},
        pool: 10,
      );
      final intents = AutoPlanner.decide(
        state: state,
        settings: s.withNumber(IntSetting.heroMaxRank, 4),
        tables: tables,
        now: now,
      );
      final sweep = intents.firstWhere((i) => i.action is SweepStageAction);
      expect(sweep.action, const SweepStageAction(1, 2, 1));
      expect(sweep.why, isA<HeroLevelWanted>());
    });

    test('short of STA for the wanted stage: wait', () {
      final s = priority
          .withTargets(TargetSetting.heroRank, {6: 3})
          .withFlag(BoolSetting.stageSweep, true);
      final full = hero(6, mask: 63);
      List<AutoAction> at(int sta) =>
          plan(account(heroes: [full], bag: {307: 0, 86: 6}, stamina: sta), s);
      expect(at(11), isEmpty, reason: 'elite costs 12');
      expect(at(12), [const SweepStageAction(1, 2, 1)]);
    });

    test('star goal reached: no medal sweep', () {
      final s = priority
          .withFlag(BoolSetting.stageTrophiesFirst, false)
          .withTargets(TargetSetting.heroRank, {6: 3});
      final full = hero(6, mask: 63);
      final medals = account(heroes: [full], bag: {307: 0, 86: 6});
      expect(plan(medals, s), [const SweepStageAction(1, 2, 1)]);
      final done = s.withTargets(TargetSetting.heroStar, {6: 1});
      expect(plan(medals, done), isEmpty);
      expect(HeroGoals.need(6, medals, done, tables), isA<HeroGoalReached>());
    });

    test('gear no passed stage drops: kẹt', () {
      final noSix = List.filled(48, 0)..[0] = 3;
      final state = account(
        heroes: [hero(6, rank: 4, mask: 0)],
        bag: {},
        normal: noSix,
      );
      final need = HeroGoals.need(6, state, priority, tables);
      expect(need, isA<HeroGearShort>());
      expect((need as HeroGearShort).stage, isNull);
    });
  });
}
