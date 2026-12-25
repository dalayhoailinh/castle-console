import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/hero.dart';
import 'package:app/features/account_state/domain/entities/hero_stages.dart';
import 'package:app/features/autopilot/domain/auto_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

HeroStage stage(
  int mode,
  int point, {
  int stamina = 12,
  int medal = 0,
  List<int> items = const [],
}) => HeroStage(
  mode: mode,
  point: point,
  chapter: mode == 2 ? (point - 1) ~/ 6 + 1 : (point - 1) ~/ 18 + 1,
  index: mode == 2 ? (point - 1) % 6 + 1 : (point - 1) % 18 + 1,
  starred: mode == 2 || point % 3 == 0,
  stamina: stamina,
  medal: medal,
  items: items,
  name: 'Ải $point',
);

final tables = GameTables(
  heroStages: {
    (2, 41): stage(2, 41),
    (2, 42): stage(2, 42, medal: 307, items: [218, 521]),
    (1, 123): stage(1, 123, stamina: 6, items: [517]),
    (1, 126): stage(1, 126, stamina: 6, items: [29]),
  },
  heroMedals: const {307: 6},
  heroGear: const {
    (6, 7): [86, 86, 86, 86, 86, 86],
    (6, 8): [21, 21, 21, 21, 21, 21],
  },
  gearRecipes: const {
    86: [(417, 1), (29, 1), (21, 1)],
    417: [(517, 10)],
  },
  vipEliteRuns: const {3: 11, 10: 255},
);

AccountState account({
  int stamina = 65,
  List<int>? elite,
  int runs = 0,
  Map<int, int> bag = const {},
  List<OwnedHero> heroes = const [],
  int vip = 10,
}) => const AccountState()
    .apply(BagPartLoaded(first: true, items: bag))
    .apply(HeroesPartLoaded(first: true, heroes: heroes))
    .apply(
      RoleLoaded(
        gems: 0,
        stamina: stamina,
        vipLevel: vip,
        stages: HeroStages(
          normalStars: List.filled(48, 3),
          eliteStars: elite ?? List.filled(48, 3),
          eliteRuns: List.filled(48, runs),
          normalReached: 144,
          eliteReached: 48,
          stamina: stamina,
          staminaAt: DateTime(2026, 12, 4),
        ),
      ),
    );

OwnedHero hero(int id, {int rank = 7, int star = 2, int mask = 0}) => OwnedHero(
  heroId: id,
  level: 60,
  exp: 0,
  enhance: rank,
  star: star,
  equipMask: mask,
  skills: const [1, 1, 1, 1],
);

List<SweepStageAction> plan(AccountState state, AccountSettings s) => [
  for (final i in AutoPlanner.decide(
    state: state,
    settings: s,
    tables: tables,
    now: DateTime(2026, 12, 4),
  ))
    if (i.action case final SweepStageAction a) a,
];

void main() {
  test('off by default; Quét Ải on the chosen chapter, 10x as kind 2', () {
    expect(plan(account(), const AccountSettings()), isEmpty);
    final on = const AccountSettings()
        .withFlag(BoolSetting.heroStages, true)
        .withFlag(BoolSetting.stageSweep, true)
        .withNumber(IntSetting.stageMode, 2);
    expect(plan(account(), on), [const SweepStageAction(1, 2, 41)]);
    expect(plan(account(), on.withFlag(BoolSetting.stageSweep10, true)), [
      const SweepStageAction(2, 2, 41),
    ]);
    expect(plan(account(stamina: 11), on), isEmpty, reason: '12 STA a run');
    final keep = on.withNumber(IntSetting.stageKeepStamina, 50);
    expect(plan(account(stamina: 61), keep), isEmpty, reason: '61 - 50 < 12');
    expect(plan(account(stamina: 62), keep), [
      const SweepStageAction(1, 2, 41),
    ]);
    final keep10 = keep.withFlag(BoolSetting.stageSweep10, true);
    expect(plan(account(stamina: 169), keep10), [
      const SweepStageAction(1, 2, 41),
    ], reason: '10 runs would go under the 50 kept');
    expect(plan(account(stamina: 170), keep10), [
      const SweepStageAction(2, 2, 41),
    ]);
    final none = List.filled(48, 0);
    expect(plan(account(elite: none), on), isEmpty, reason: 'no stars yet');
    expect(plan(account(runs: 11, vip: 3), on), isEmpty);
    expect(plan(account(runs: 11), on), isNotEmpty, reason: 'VIP 10: 255');
  });

  test('every passed stage of the chapter, one after another', () {
    final all = const AccountSettings()
        .withFlag(BoolSetting.heroStages, true)
        .withFlag(BoolSetting.stageSweep, true)
        .withNumber(IntSetting.stageMode, 2);
    expect(plan(account(), all), [const SweepStageAction(1, 2, 41)]);
    final next = account().apply(
      StageSwept(
        mode: 2,
        point: 41,
        runs: 1,
        stamina: 53,
        staminaAt: DateTime(2026, 12, 4),
        drops: const {},
      ),
    );
    expect(plan(next, all), [const SweepStageAction(1, 2, 42)]);
    expect(next.stamina, 53, reason: 'the lord card shows it');
    final fought = next.apply(
      StageFought(
        stars: 3,
        mode: 1,
        record: 1,
        stamina: 47,
        staminaAt: DateTime(2026, 12, 4),
        lordLevel: 57,
      ),
    );
    expect(fought.stamina, 47);
  });

  group('Dùng chế độ ưu tiên', () {
    final priority = const AccountSettings()
        .withFlag(BoolSetting.heroStages, true)
        .withFlag(BoolSetting.stagePriority, true)
        .withList(ListSetting.heroPriority, const [6]);

    test('medals for the next star, from the elite stage that drops them', () {
      final s = priority
          .withFlag(BoolSetting.stageTrophiesFirst, false)
          .withNumber(IntSetting.heroMaxRank, 7);
      final worn = hero(6, mask: 63);
      expect(plan(account(bag: {307: 30}, heroes: [worn]), s), [
        const SweepStageAction(1, 2, 42),
      ]);
      expect(
        plan(account(bag: {307: 50}, heroes: [worn]), s),
        isEmpty,
        reason: 'star 2 -> 3 needs 50',
      );
      expect(plan(account(bag: {307: 9}), s), [
        const SweepStageAction(1, 2, 42),
      ], reason: 'not owned: 10 to hire');
    });

    test('trophies first: the dropped part of the missing gear', () {
      final state = account(bag: {307: 0}, heroes: [hero(6, mask: 62)]);
      expect(plan(state, priority), [const SweepStageAction(1, 1, 123)]);
      final withScroll = account(
        bag: {307: 0, 417: 1},
        heroes: [hero(6, mask: 62)],
      );
      expect(plan(withScroll, priority), [
        const SweepStageAction(1, 1, 126),
      ], reason: 'recipe in the bag: the book next');
      final worn = account(bag: {307: 0}, heroes: [hero(6, mask: 63)]);
      expect(plan(worn, priority), [
        const SweepStageAction(1, 2, 42),
      ], reason: 'rank 8 gear not dropped: medals then');
      final capped = priority.withNumber(IntSetting.heroMaxRank, 7);
      expect(plan(worn, capped), [const SweepStageAction(1, 2, 42)]);
    });
  });
}
