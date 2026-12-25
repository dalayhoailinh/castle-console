import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/hero.dart';
import 'package:app/features/account_state/domain/entities/hero_stages.dart';
import 'package:app/features/account_state/presentation/account_state_texts.dart';
import 'package:app/features/autopilot/domain/hero_goals.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:app/features/stage_fight/domain/campaign.dart';
import 'package:app/features/stage_fight/domain/entities/fight.dart';
import 'package:app/features/stage_fight/domain/hero_ladder.dart';
import 'package:app/features/stage_fight/domain/repositories/stage_fight_gateway.dart';
import 'package:app/features/stage_fight/domain/stage_search.dart';
import 'package:flutter_test/flutter_test.dart';

const medal = 999;

HeroStage stage(int mode, int point, {int medal = 0}) => HeroStage(
  mode: mode,
  point: point,
  chapter: mode == 2 ? (point - 1) ~/ 6 + 1 : (point - 1) ~/ 18 + 1,
  index: mode == 2 ? (point - 1) % 6 + 1 : (point - 1) % 18 + 1,
  starred: mode == 2 || point % 3 == 0,
  stamina: mode == 2 ? 12 : 6,
  medal: medal,
  items: const [],
  name: 'Ải $point',
);

final tables = GameTables(
  heroStages: {
    for (var p = 103; p <= 108; p++) (1, p): stage(1, p),
    (2, 34): stage(2, 34),
    (2, 35): stage(2, 35),
    (2, 36): stage(2, 36, medal: medal),
  },
  heroMedals: const {medal: 40},
);

AccountState account({
  int normal = 105,
  int elite = 34,
  Map<int, int> bag = const {},
  int? lordLevel,
}) => const AccountState()
    .apply(BagPartLoaded(first: true, items: bag))
    .apply(const HeroesPartLoaded(first: true, heroes: []))
    .apply(
      RoleLoaded(
        gems: 0,
        stamina: 100,
        lordLevel: lordLevel,
        stages: HeroStages(
          normalStars: List.filled(48, 3),
          eliteStars: List.filled(48, 3),
          normalReached: normal,
          eliteReached: elite,
          stamina: 100,
          staminaAt: DateTime(2026, 12, 8),
        ),
      ),
    );

void main() {
  test('sweeps: same STA, the highest stage first', () {
    final elite = [stage(2, 6), stage(2, 26), stage(2, 13), stage(1, 3)]
      ..sort(HeroGoals.bestFirst);
    expect(
      [for (final s in elite) (s.mode, s.point)],
      [(1, 3), (2, 26), (2, 13), (2, 6)],
    );
  });

  test('gear from the highest passed stage that drops it', () {
    HeroStage drops(int point) => HeroStage(
      mode: 1,
      point: point,
      chapter: 1,
      index: point,
      starred: true,
      stamina: 6,
      medal: 0,
      items: const [77],
      name: 'Ải $point',
    );
    final tables = GameTables(
      heroStages: {
        for (final p in [3, 6, 9]) (1, p): drops(p),
      },
    );
    final open = HeroGoals.passed(account().heroStages!, tables);
    expect(HeroGoals.dropFor(77, 1, const {}, tables, open)?.$2.point, 9);
  });

  test('parts all in the bag: craft, not stuck', () {
    const tables = GameTables(
      gearRecipes: {
        48: [(13, 1), (6, 1)],
        70: [(40, 1), (15, 1)],
        40: [(21, 1), (1, 1)],
      },
    );
    expect(HeroGoals.craftable(48, 1, const {13: 1, 6: 1}, tables), isTrue);
    expect(HeroGoals.craftable(48, 1, const {13: 1}, tables), isFalse);
    expect(
      HeroGoals.craftable(70, 1, const {21: 1, 1: 1, 15: 1}, tables),
      isTrue,
      reason: 'two levels down',
    );
    expect(HeroGoals.craftable(13, 1, const {}, tables), isFalse);
  });

  test('elite stages read like the game: 1-18, 3-3, 5-6', () {
    expect(
      [
        for (final p in [6, 13, 26]) AccountStateTexts.stageNumber(stage(2, p)),
      ],
      ['1-18', '3-3', '5-6'],
    );
    expect(AccountStateTexts.stageNumber(stage(1, 111)), '7-3');
  });

  test('only the next stage of the chosen mode', () {
    final next = Campaign.target(account(), tables)!;
    expect((next.mode, next.point), (1, 106));
    expect(Campaign.target(account(normal: 108), tables), isNull);
    final elite = Campaign.target(account(), tables, mode: 2)!;
    expect((elite.mode, elite.point), (2, 35));
    expect(
      Campaign.target(account(normal: 105, elite: 35), tables, mode: 2),
      isNull,
      reason: '2-36 opens at normal 108',
    );
  });

  test('a stage the game hides is skipped, not fought', () {
    final hidden = GameTables(
      heroStages: {
        for (final p in [20, 21, 23]) (1, p): stage(1, p),
      },
    );
    final next = Campaign.target(account(normal: 18), hidden)!;
    expect(next.point, 20, reason: '2-1 is hidden');
    expect(Campaign.target(account(normal: 21), hidden)!.point, 23);
  });

  test('app goals replace the user goals, nothing saved', () {
    final user = const AccountSettings()
        .withList(ListSetting.heroPriority, const [5, 2, 9])
        .withTargets(TargetSetting.heroStar, const {5: 2, 2: 4});
    const app = {
      13: HeroGoal(level: 57, rank: 8, star: 5, levelFromRank: false),
      5: HeroGoal(level: 57, rank: 8, star: 3, levelFromRank: false),
    };
    final only = Campaign.appOnly(user, app);
    expect(only.list(ListSetting.heroPriority), [13, 5]);
    expect(only.targets(TargetSetting.heroStar), {13: 5, 5: 3});
    expect(only.targets(TargetSetting.heroRank), {13: 8, 5: 8});
    expect(only.targets(TargetSetting.heroLevel), {13: 57, 5: 57});
    expect(user.list(ListSetting.heroPriority), [5, 2, 9], reason: 'not saved');
    expect(only.flag(BoolSetting.stagePriority), isTrue, reason: 'sweeps');
  });

  test(
    'plan goals: full gear at r means rank r + 1, the top wears its own',
    () {
      final state = const AccountState().apply(
        const HeroesPartLoaded(
          first: true,
          heroes: [
            OwnedHero(
              heroId: 13,
              level: 56,
              exp: 0,
              enhance: 7,
              star: 5,
              equipMask: 23,
              skills: [56, 56, 36, 16],
            ),
            OwnedHero(
              heroId: 5,
              level: 57,
              exp: 0,
              enhance: 7,
              star: 2,
              equipMask: 7,
              skills: [57, 57, 37, 17],
            ),
          ],
        ),
      );
      final goals = Campaign.goals(const {
        13: HeroForm(56, 8, 5, 63),
        5: HeroForm(57, 7, 2, 7),
      }, state);
      expect(goals.keys, [13], reason: 'Felicia unchanged');
      expect((goals[13]!.rank, goals[13]!.star), (8, 5));
    },
  );

  group('StageSearch', () {
    FightResult end(bool won, {int left = 0}) => FightResult(
      ends: [won ? FightResult.won : 2],
      waves: 1,
      heroesDead: 0,
      enemiesLeft: left,
      ticks: 100,
    );

    test('a lost team is the same in any hero order', () {
      final at = tables.heroStages.values.first;
      const forms = {1: HeroForm(10, 1, 1, 0), 2: HeroForm(20, 2, 2, 3)};
      expect(Campaign.teamOf(at, [2, 1]), Campaign.teamOf(at, [1, 2]));
      expect(Campaign.formsOf([2, 1], forms), Campaign.formsOf([1, 2], forms));
    });

    test('every team of five, once', () {
      final teams = StageSearch.allTeams([1, 2, 3, 4, 5, 6, 7]);
      expect(teams, hasLength(21));
      expect({for (final t in teams) t.join(',')}, hasLength(21));
      expect(StageSearch.allTeams([1, 2, 3]), [
        [1, 2, 3],
      ]);
    });

    test('a loss that kills more beats one that kills less', () {
      expect(end(false, left: 1).score, greaterThan(end(false, left: 4).score));
    });

    test('wins count timed ultras on seeds auto loses', () {
      final wins = StageSearch.timedWins(
        const [],
        10,
        (team, seed, gap) => end(seed == StageSearch.seedOf(0).$1),
        (team, seed, gap) => end(seed != StageSearch.seedOf(9).$1),
      );
      expect(wins, 9, reason: 'auto 1, timed 8 more');
    });

    test('need: stops once 3 wins are sure or out of reach', () {
      var fights = 0;
      int count(bool won) => StageSearch.timedWins(
        const [],
        10,
        (team, seed, gap) {
          fights++;
          return end(won);
        },
        (team, seed, gap) => end(won),
        need: 3,
      );
      expect(count(true), 3);
      expect(fights, 3);
      fights = 0;
      expect(count(false), 0);
      expect(fights, 8, reason: '0 of 8: 2 left cannot make 3');
    });

    test('candidates: best auto scores, guide teams always in', () async {
      final forms = {
        for (var id = 1; id <= 7; id++) id: HeroForm(50, id, 1, 0),
      };
      final gateway = _ScoreGateway();
      final kept = await StageSearch.candidates(
        gateway: gateway,
        forms: forms,
        tables: const GameTables(),
        kind: 1,
        id: 1,
        must: const [
          [1, 2, 3, 4, 5],
          [1, 2, 3, 4, 9],
        ],
      );
      expect(kept.first.toSet(), {3, 4, 5, 6, 7}, reason: 'highest ranks');
      expect(
        kept.take(15).every((t) => t.contains(7)),
        isTrue,
        reason: 'quick wins rank first',
      );
      expect(kept.last, [1, 2, 3, 4, 5], reason: 'the guide team');
      expect(kept, hasLength(21), reason: 'the guide team once, 9 unknown');
    });
  });

  group('app goals', () {
    const own = OwnedHero(
      heroId: 40,
      level: 5,
      exp: 0,
      enhance: 1,
      star: 1,
      equipMask: 0,
      skills: [5, 5, 0, 0],
    );
    AccountState owner() =>
        account().apply(const HeroesPartLoaded(first: true, heroes: [own]));

    test('a hero not owned gets a goal too', () {
      final goals = Campaign.goals(const {
        40: HeroForm(5, 1, 1, 0),
        41: HeroForm(10, 1, 1, 0),
      }, owner());
      expect(goals.keys, [41]);
      expect((goals[41]!.level, goals[41]!.star), (10, 1));
    });
  });

  group('while the lord waits', () {
    final gear = GameTables(
      heroGear: {
        for (final id in [1, 2, 3]) (id, 4): [11, 11, 11, 11, 11, 12],
      },
      heroGearLevels: const {11: 20, 12: 40},
      heroMedals: const {901: 1, 902: 2},
    );
    OwnedHero hero(int id, {int level = 28, int star = 1, int mask = 31}) =>
        OwnedHero(
          heroId: id,
          level: level,
          exp: 0,
          enhance: 4,
          star: star,
          equipMask: mask,
          skills: const [],
        );
    AccountState with3(
      List<OwnedHero> heroes, {
      Map<int, int> bag = const {901: 20, 902: 20},
    }) => account(
      lordLevel: 28,
      bag: bag,
    ).apply(HeroesPartLoaded(first: true, heroes: heroes));

    test('level and wearable gear first, no star yet', () {
      final goals = Campaign.whileWaiting(
        [1, 2, 3, 4],
        with3([hero(1, level: 27), hero(2, mask: 30), hero(3)]),
        const {},
        gear,
      );
      expect(goals.keys, [1, 2]);
      expect((goals[1]!.level, goals[1]!.rank, goals[1]!.star), (28, 4, 1));
      expect((goals[2]!.level, goals[2]!.rank, goals[2]!.star), (28, 5, 1));
    });

    test('all grown: +1 star, kept stars stay', () {
      final goals = Campaign.whileWaiting(
        [1, 2, 3],
        with3([hero(1), hero(2), hero(3, star: HeroGoals.maxStar)]),
        {2},
        gear,
      );
      expect(goals.keys, [1]);
      expect((goals[1]!.level, goals[1]!.rank, goals[1]!.star), (28, 4, 2));
    });

    test('no medals in reach: no star', () {
      final goals = Campaign.whileWaiting(
        [1, 2, 3],
        with3([hero(1), hero(2), hero(3)], bag: const {901: 20, 902: 5}),
        const {},
        gear,
      );
      expect(goals.keys, [1], reason: '2 lacks medals, 3 has none');
    });
  });
}

class _ScoreGateway implements StageFightGateway {
  @override
  Future<List<int>> scores({
    required List<TeamLine> teams,
    required int kind,
    required int id,
    required int from,
    required int seeds,
  }) async => [for (final t in teams) t.fold(0, (sum, h) => sum + h.$2.rank)];

  @override
  Future<List<int>> winsOf({
    required List<TeamLine> teams,
    required int kind,
    required int id,
    bool quick = false,
    int? need,
    int seeds = HeroLadder.seeds,
  }) async => [
    for (final t in teams)
      if (t.any((h) => h.$2.rank == 7)) 1 else 0,
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
