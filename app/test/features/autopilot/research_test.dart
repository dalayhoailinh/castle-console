import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/research.dart';
import 'package:app/features/autopilot/domain/auto_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

ResearchLevel level(int seconds, int power, {int food = 100}) => ResearchLevel(
  cost: LevelCost(
    seconds: seconds,
    food: food,
    stone: 0,
    wood: 0,
    ore: 0,
    gold: 0,
  ),
  academyLevel: 1,
  requires: const [],
  power: power,
  effect: 0,
  value: 0,
);

final tables = GameTables(
  researchMaxLevels: const {39: 10, 40: 3, 238: 10},
  researchLevels: {
    (39, 5): level(267540, 33932),
    (39, 9): level(21667740, 2672469),
    (40, 1): level(600, 50),
    (238, 1): level(60, 50), // locked in the game
  },
  resourceItems: const {1009: (0, 30000)},
);

AccountState account({
  Map<int, int> levels = const {39: 4},
  int castle = 10,
  Map<int, int> bag = const {},
  int food = 1000,
  int running = 0,
}) => const AccountState()
    .apply(
      ResourcesLoaded({ResourceKind.food: Resource(stock: food, perHour: 0)}),
    )
    .apply(
      BuildingsLoaded([
        Building(x: 0, y: 0, buildId: 8, level: castle),
        const Building(x: 5, y: 5, buildId: 10, level: 25),
      ]),
    )
    .apply(BagPartLoaded(first: true, items: bag))
    .apply(
      ResearchLoaded(
        ResearchState(
          levels: levels,
          runningId: running,
          targetLevel: 0,
          endsAt: running == 0 ? null : DateTime(2030),
        ),
      ),
    );

void main() {
  group('planner', () {
    final asked = const AccountSettings()
        .withFlag(BoolSetting.autoResearch, true)
        .withTargets(TargetSetting.research, {39: 10});

    List<Intent> plan(AccountState state, AccountSettings s) =>
        AutoPlanner.decide(
              state: state,
              settings: s,
              tables: tables,
              now: DateTime(2026, 12, 3),
            )
            .where(
              (i) => i.action is ResearchAction || i.action is TechnolabeAction,
            )
            .toList();

    test('off unless asked; idle: the next level of a target', () {
      expect(plan(account(), const AccountSettings()), isEmpty);
      final intent = plan(account(), asked).single;
      expect(intent.action, const ResearchAction(39, 5));
      expect(intent.why, const ResearchReady(267540));
      expect(plan(account(running: 40), asked), isEmpty, reason: 'busy');
    });

    test('targets only, or every research when not by target', () {
      final all = asked.withFlag(BoolSetting.researchByTarget, false);
      expect(
        plan(account(), all).first.action,
        const ResearchAction(40, 1),
        reason: 'the shortest first',
      );
    });

    test('short of food: the bag pays', () {
      final intent = plan(account(food: 50, bag: {1009: 1}), asked).single;
      expect(intent.action, const ResearchAction(39, 5, boxes: [(1009, 1)]));
    });

    test('Technolabe: near the top, past the power floor, castle 10+', () {
      final technolabe = asked.withFlag(BoolSetting.useTechnolabe, true);
      final near = account(levels: {39: 8}, bag: {1410: 3});
      expect(
        plan(near, technolabe).single.action,
        const TechnolabeAction(39, 9),
      );
      expect(
        plan(
          account(levels: {39: 4}, bag: {1410: 3}),
          technolabe,
        ).single.action,
        const ResearchAction(39, 5),
        reason: 'level 4 of 10 is not near the top',
      );
      expect(
        plan(
          account(levels: {39: 8}, castle: 9, bag: {1410: 3}),
          technolabe,
        ).single.action,
        isA<ResearchAction>(),
        reason: 'the game allows it from castle 10',
      );
      expect(
        plan(
          near,
          technolabe.withNumber(IntSetting.technolabeMinPower, 3000000),
        ).single.action,
        isA<ResearchAction>(),
        reason: 'below the power floor',
      );
      expect(
        AutoPlanner.decide(
          state: near,
          settings: technolabe,
          tables: tables,
          now: DateTime(2026, 12, 3),
          givenUp: {'technolabe:39:9'},
        ).map((i) => i.action).whereType<ResearchAction>(),
        isNotEmpty,
        reason: 'a refused Technolabe leaves the normal research',
      );
    });

    test(
      'Technolabe: a one-level research skips the percent, not the power',
      () {
        final technolabe = asked.withFlag(BoolSetting.useTechnolabe, true);
        List<AutoAction> plan(int minPower) => [
          for (final i in AutoPlanner.decide(
            state: account(levels: {}, bag: {1410: 3}),
            settings: technolabe.withNumber(
              IntSetting.technolabeMinPower,
              minPower,
            ),
            tables: GameTables(
              researchMaxLevels: const {39: 1},
              researchLevels: {(39, 1): level(2272620, 236653)},
            ),
            now: DateTime(2026, 12, 3),
          ))
            if (i.action case final AutoAction a
                when a is ResearchAction || a is TechnolabeAction)
              a,
        ];
        expect(plan(230000), [const TechnolabeAction(39, 1)]);
        expect(plan(1000000), [isA<ResearchAction>()]);
      },
    );

    test('a level that needs more Technolabe, an item or mana waits', () {
      final technolabe = asked.withFlag(BoolSetting.useTechnolabe, true);
      ResearchLevel needs({int technolabe = 1, int item = 0, int mana = 0}) =>
          ResearchLevel(
            cost: level(21667740, 2672469).cost,
            academyLevel: 1,
            requires: const [],
            power: 2672469,
            effect: 0,
            value: 0,
            item: item,
            itemCount: item == 0 ? 0 : 3,
            technolabesNeeded: technolabe,
            mana: mana,
          );
      List<AutoAction> plan(ResearchLevel nine, Map<int, int> bag) => [
        for (final i in AutoPlanner.decide(
          state: account(levels: {39: 8}, bag: bag),
          settings: technolabe,
          tables: GameTables(
            researchMaxLevels: const {39: 10},
            researchLevels: {(39, 9): nine},
          ),
          now: DateTime(2026, 12, 3),
        ))
          if (i.action case final AutoAction a
              when a is ResearchAction || a is TechnolabeAction)
            a,
      ];
      expect(plan(needs(technolabe: 15), {1410: 3}), [
        isA<ResearchAction>(),
      ], reason: '3 of 15: error 8');
      expect(plan(needs(technolabe: 15), {1410: 15}), [
        const TechnolabeAction(39, 9),
      ]);
      expect(plan(needs(item: 1346), {1410: 3}), isEmpty, reason: 'no item');
      expect(plan(needs(item: 1346), {1410: 3, 1346: 3}), hasLength(1));
      expect(plan(needs(mana: 50), {1410: 3}), isEmpty, reason: 'mana unread');
    });
  });
}
