import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/army.dart';
import 'package:app/features/account_state/domain/entities/research.dart';
import 'package:app/features/account_state/domain/troop_training.dart';
import 'package:app/features/autopilot/domain/auto_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

LevelCost price(int food, int stone, int wood, int ore, int gold) => LevelCost(
  seconds: 30,
  food: food,
  stone: stone,
  wood: wood,
  ore: ore,
  gold: gold,
);

final tables = GameTables(
  soldierNames: const {(0, 2): 'Đấu Sĩ', (2, 2): 'Lính cưỡi Bò sát'},
  soldierCosts: {
    (0, 1): price(50, 0, 50, 50, 0),
    (0, 2): price(100, 0, 100, 100, 5),
    (2, 2): price(100, 100, 0, 100, 5),
    (0, 3): price(150, 0, 150, 150, 10),
    (1, 3): price(150, 150, 150, 0, 10),
    (2, 3): price(150, 150, 0, 150, 10),
    (3, 3): price(150, 150, 150, 150, 10),
  },
  soldierResearch: const {(0, 1): 0, (0, 2): 44, (2, 2): 50},
  buildingLevelEffects: const {
    (6, 22): {266: 2080},
    (6, 24): {266: 2500},
    (6, 25): {266: 5000},
  },
  researchLevels: {
    (108, 6): ResearchLevel(
      cost: price(0, 0, 0, 0, 0),
      academyLevel: 1,
      requires: const [],
      power: 0,
      effect: 267,
      value: 350,
    ),
    (95, 1): ResearchLevel(
      cost: price(0, 0, 0, 0, 0),
      academyLevel: 1,
      requires: const [],
      power: 0,
      effect: 284,
      value: 1000,
    ),
  },
  resourceItems: const {1010: (1, 10000), 1015: (1, 50000)},
);

AccountState account({
  List<int> barracks = const [22, 24, 25],
  Map<int, int> research = const {44: 1, 50: 1},
  int stock = 10000000,
  Training? training = const Training(kind: 0, tier: 1, quantity: 0),
  Map<int, int> bag = const {},
  SoldierGrid soldiers = const {(0, 2): 1000},
}) {
  var s = const AccountState()
      .apply(
        ResourcesLoaded({
          for (final kind in ResourceKind.values.take(5))
            kind: Resource(stock: stock, perHour: 0),
        }),
      )
      .apply(
        BuildingsLoaded([
          for (var i = 0; i < barracks.length; i++)
            Building(x: i, y: 0, buildId: 6, level: barracks[i]),
        ]),
      )
      .apply(
        ResearchLoaded(
          ResearchState(levels: research, runningId: 0, targetLevel: 0),
        ),
      )
      .apply(SoldiersLoaded(soldiers))
      .apply(BagPartLoaded(first: true, items: bag));
  if (training != null) s = s.apply(TrainingLoaded(training));
  return s;
}

void main() {
  group('as the game sums it', () {
    test('barracks capacity: two real batches, to the troop', () {
      expect(TroopTraining.capacity(account(), tables), 9580);
      expect(
        TroopTraining.capacity(
          account(barracks: [25, 25], research: {108: 6}),
          tables,
        ),
        10350,
      );
      expect(
        TroopTraining.capacity(const AccountState(), tables),
        isNull,
        reason: 'nothing read yet',
      );
    });

    test('price with the research cut; healing at 40 %', () {
      expect(TroopTraining.cost(account(), tables, 0, 2, 10), {
        ResourceKind.food: 1000,
        ResourceKind.wood: 1000,
        ResourceKind.ore: 1000,
        ResourceKind.gold: 50,
      });
      final cut = account(research: {44: 1, 95: 1});
      expect(TroopTraining.cost(cut, tables, 0, 2, 10)[ResourceKind.food], 900);
      expect(
        TroopTraining.healCost(tables, const {
          (0, 3): 14154,
          (1, 3): 26228,
          (2, 3): 11015,
          (3, 3): 16068,
        }),
        {
          ResourceKind.food: 4047900,
          ResourceKind.stone: 3198660,
          ResourceKind.wood: 3387000,
          ResourceKind.ore: 2474220,
          ResourceKind.gold: 269860,
        },
      );
    });

    test('owned: castle, training, hospital', () {
      final state = account()
          .apply(
            TrainingLoaded(
              Training(kind: 0, tier: 2, quantity: 500, endsAt: DateTime(2030)),
            ),
          )
          .apply(
            const HospitalLoaded(
              Hospital(injured: {(0, 2): 20}, healing: {(0, 2): 5}),
            ),
          );
      expect(TroopTraining.owned(state, 0, 2), 1525);
    });
  });

  group('planner', () {
    const on = AccountSettings();
    final asked = on.withFlag(BoolSetting.autoTrain, true).withTargets(
      TargetSetting.troops,
      {TargetKeys.troop(0, 2): 20000, TargetKeys.troop(2, 2): 3000},
    );

    List<Intent> plan(AccountState state, AccountSettings s) =>
        AutoPlanner.decide(
              state: state,
              settings: s,
              tables: tables,
              now: DateTime(2026, 12, 3),
            )
            .where((i) => i.action is TrainAction || i.action is HealAction)
            .toList();

    test(
      'off unless asked; idle barracks: a full batch of the first short',
      () {
        expect(plan(account(), on), isEmpty);
        final intent = plan(account(), asked).single;
        expect(intent.action, const TrainAction(0, 2, 9580));
        expect(intent.why, const TroopsShort(0, 2, 1000, 20000));
        final limited = asked.withNumber(IntSetting.barracksLimit, 500);
        expect(
          plan(account(), limited).single.action,
          const TrainAction(0, 2, 500),
        );
      },
    );

    test('busy: nothing; none known: idle; locked tier skipped', () {
      final busy = account(
        training: Training(
          kind: 0,
          tier: 2,
          quantity: 9,
          endsAt: DateTime(2030),
        ),
      );
      expect(plan(busy, asked), isEmpty);
      expect(
        plan(account(training: null), asked).single.action,
        const TrainAction(0, 2, 9580),
      );
      expect(
        plan(
          const AccountState().apply(
            const BuildingsLoaded([
              Building(x: 0, y: 0, buildId: 6, level: 25),
            ]),
          ),
          asked,
        ),
        isEmpty,
        reason: 'troops not read yet',
      );
      final locked = account(research: {50: 1});
      expect(plan(locked, asked).single.action, const TrainAction(2, 2, 3000));
    });

    test('rotate: the next troop after the last batch', () {
      final rotate = asked.withFlag(BoolSetting.rotateTraining, true);
      final afterInfantry = account(
        training: const Training(kind: 0, tier: 2, quantity: 0),
      );
      expect(
        plan(afterInfantry, rotate).single.action,
        const TrainAction(2, 2, 3000),
      );
    });

    test('short stock: what it pays for, the bag tops it up', () {
      final poor = account(stock: 150000);
      expect(
        plan(
          poor,
          asked.withFlag(BoolSetting.useBagResources, false),
        ).single.action,
        const TrainAction(0, 2, 1500),
      );
      final boxes = account(stock: 150000, bag: {1010: 100});
      expect(
        plan(
          boxes,
          asked.withTargets(TargetSetting.troops, {
            TargetKeys.troop(2, 2): 3000,
          }),
        ).single.action,
        const TrainAction(2, 2, 1500, boxes: []),
        reason: 'stone boxes only: food and ore still cap it',
      );
    });

    test('heal every injured troop once the hospital is free', () {
      final heal = on.withFlag(BoolSetting.autoHeal, true);
      final hurt = account().apply(
        const HospitalLoaded(Hospital(injured: {(0, 2): 100}, healing: {})),
      );
      final intent = plan(hurt, heal).single;
      expect(intent.action, const HealAction({(0, 2): 100}));
      expect(intent.why, const TroopsInjured(100));
      final healing = account().apply(
        const HospitalLoaded(
          Hospital(injured: {(0, 2): 100}, healing: {(0, 2): 5}),
        ),
      );
      expect(plan(healing, heal), isEmpty);
    });

    test('one wounded does not open a box thousands of times too big', () {
      final heal = on
          .withFlag(BoolSetting.autoHeal, true)
          .withFlag(BoolSetting.useBagResources, true);
      final foodOnly = GameTables(
        soldierCosts: {(0, 2): price(100, 0, 0, 0, 0)},
        resourceItems: const {1184: (0, 10000), 1019: (0, 500000)},
      );
      List<(int, int)>? opened(int wounded, Map<int, int> bag) {
        final state = account(stock: 0, bag: bag).apply(
          HospitalLoaded(Hospital(injured: {(0, 2): wounded}, healing: {})),
        );
        final action = AutoPlanner.decide(
          state: state,
          settings: heal,
          tables: foodOnly,
          now: DateTime(2026, 12, 3),
        ).map((i) => i.action).whereType<HealAction>().firstOrNull;
        return action?.boxes;
      }

      expect(opened(1, {1019: 60}), isNull);
      expect(opened(1, {1019: 60, 1184: 1}), [(1184, 1)]);
      expect(opened(2000, {1019: 60}), [(1019, 1)]);
    });
  });
}
