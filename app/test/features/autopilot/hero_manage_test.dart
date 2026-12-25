import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/hero.dart';
import 'package:app/features/autopilot/domain/auto_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

final now = DateTime(2026, 12, 4, 12);

const tables = GameTables(
  heroMedals: {307: 6, 302: 1},
  heroGear: {
    (6, 7): [86, 12, 12, 12, 12, 12],
  },
  gearRecipes: {
    86: [(417, 1), (29, 1), (21, 1)],
    417: [(517, 10)],
  },
  heroGearLevels: {86: 59},
);

OwnedHero hero(
  int id, {
  int rank = 7,
  int star = 2,
  int mask = 0,
  int level = 60,
}) => OwnedHero(
  heroId: id,
  level: level,
  exp: 0,
  enhance: rank,
  star: star,
  equipMask: mask,
  skills: const [1, 1, 1, 1],
);

AccountState account({
  Map<int, int> bag = const {},
  List<OwnedHero> heroes = const [],
  HeroQueues queues = const HeroQueues(),
}) => const AccountState()
    .apply(BagPartLoaded(first: true, items: bag))
    .apply(HeroesPartLoaded(first: true, heroes: heroes))
    .apply(RoleLoaded(gems: 0, stamina: 0, vipLevel: 10, heroQueues: queues));

List<AutoAction> plan(AccountState state, AccountSettings s) => [
  for (final i in AutoPlanner.decide(
    state: state,
    settings: s,
    tables: tables,
    now: now,
  ))
    if (i.action case final AutoAction a
        when a is HeroWearAction || a is GearCombineAction || a is HeroUpAction)
      a,
];

void main() {
  group('planner', () {
    final rankUp = const AccountSettings().withFlag(
      BoolSetting.heroRankUp,
      true,
    );

    test('off by default', () {
      expect(
        plan(account(bag: {12: 5}, heroes: [hero(6)]), const AccountSettings()),
        isEmpty,
      );
    });

    test('stage fight on, no app goals: no hero touched', () {
      final state = account(bag: {12: 5}, heroes: [hero(6)]);
      expect(plan(state, rankUp), isNotEmpty, reason: 'none ticked = all');
      expect(
        plan(state, rankUp.withFlag(BoolSetting.stageFight, true)),
        isEmpty,
      );
    });

    test('a piece above the hero level, or given up, is passed over', () {
      final state = account(bag: {86: 1, 12: 5}, heroes: [hero(6, level: 56)]);
      expect(plan(state, rankUp), [const HeroWearAction(6, 1, 12)]);
      final gaveUp = AutoPlanner.decide(
        state: state,
        settings: rankUp,
        tables: tables,
        now: now,
        givenUp: {'hero:wear:6:1:0'},
      ).map((i) => i.action).whereType<HeroWearAction>();
      expect(gaveUp, [const HeroWearAction(6, 2, 12)]);
    });

    test('wear from the bag, combine from parts, rank up when all six', () {
      expect(plan(account(bag: {12: 5}, heroes: [hero(6, mask: 61)]), rankUp), [
        const HeroWearAction(6, 1, 12),
      ]);
      expect(
        plan(
          account(bag: {417: 1, 29: 1, 21: 1}, heroes: [hero(6, mask: 62)]),
          rankUp,
        ),
        [const GearCombineAction(86)],
      );
      expect(
        plan(
          account(bag: {517: 10, 29: 1, 21: 1}, heroes: [hero(6, mask: 62)]),
          rankUp,
        ),
        [const GearCombineAction(417)],
        reason: 'the recipe from its fragments first',
      );
      expect(plan(account(heroes: [hero(6, mask: 63)]), rankUp), [
        const HeroUpAction(HeroUp.rank, 6),
      ]);
      expect(
        plan(
          account(heroes: [hero(6, mask: 63)]),
          rankUp.withNumber(IntSetting.heroMaxRank, 7),
        ),
        isEmpty,
      );
    });

    test('a busy queue waits: the server left the free finish unanswered', () {
      HeroQueues busy(int minutesLeft) => HeroQueues(
        rank: HeroQueue(
          hero: 6,
          begin: now.subtract(const Duration(minutes: 30)),
          seconds: (30 + minutesLeft) * 60,
        ),
      );
      final soon = account(heroes: [hero(6, mask: 63)], queues: busy(3));
      expect(plan(soon, rankUp), isEmpty);
      final later = account(heroes: [hero(6, mask: 63)], queues: busy(10));
      expect(plan(later, rankUp), isEmpty);
    });

    test('star up with enough medals; hire with 10', () {
      final star = const AccountSettings().withFlag(
        BoolSetting.heroStarUp,
        true,
      );
      expect(plan(account(bag: {307: 50}, heroes: [hero(6)]), star), [
        const HeroUpAction(HeroUp.star, 6),
      ]);
      expect(plan(account(bag: {307: 49}, heroes: [hero(6)]), star), isEmpty);
      final hire = const AccountSettings().withFlag(BoolSetting.heroHire, true);
      expect(plan(account(bag: {302: 10}, heroes: [hero(6)]), hire), [
        const HeroUpAction(HeroUp.hire, 1),
      ]);
      expect(plan(account(bag: {302: 9}, heroes: [hero(6)]), hire), isEmpty);
    });
  });
}
