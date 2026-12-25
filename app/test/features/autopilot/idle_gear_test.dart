import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/lord_gear.dart';
import 'package:app/features/account_state/domain/entities/world.dart';
import 'package:app/features/autopilot/domain/auto_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

const tables = GameTables(
  gearKinds: {100: (21, 1), 101: (21, 1)},
  gearEffects: {
    (101, 3): {248: 500},
  },
);

LordGear piece(int serial, int item) =>
    LordGear(serial: serial, item: item, colour: 3);

AccountState geared() => const AccountState()
    .apply(GearOwnedLoaded(first: true, pieces: [piece(1, 100), piece(2, 101)]))
    .apply(
      GearWornLoaded([piece(1, 100), null, null, null, null, null, null, null]),
    );

List<Intent> plan(AccountSettings s) => [
  for (final i in AutoPlanner.decide(
    state: geared(),
    settings: s,
    tables: tables,
    now: DateTime(2026, 12, 4),
    lordLevel: 60,
  ))
    if (i.action is WearGearAction) i,
];

List<AutoAction> merging({
  required int worn,
  AccountSettings s = const AccountSettings(),
  List<March> marches = const [],
}) {
  const fast = GameTables(
    gearKinds: {100: (21, 1), 101: (21, 1)},
    gearEffects: {
      (101, 3): {360: 500},
    },
    buildingLevelEffects: {
      (22, 21): {357: 6},
    },
    pactRecipes: {
      3805: PactRecipe(
        id: 17,
        item: 3805,
        cost: LevelCost(
          seconds: 60,
          food: 0,
          stone: 0,
          wood: 0,
          ore: 0,
          gold: 0,
        ),
        anima: 0,
        research: 0,
      ),
    },
  );
  final pieces = [piece(1, 100), piece(2, 101)];
  final state = const AccountState()
      .apply(GearOwnedLoaded(first: true, pieces: pieces))
      .apply(
        GearWornLoaded([
          pieces[worn - 1],
          null,
          null,
          null,
          null,
          null,
          null,
          null,
        ]),
      )
      .apply(const BagPartLoaded(first: true, items: {}))
      .apply(
        const BuildingsLoaded([Building(x: 0, y: 0, buildId: 22, level: 21)]),
      )
      .apply(const FamiliarsLoaded([]))
      .apply(const PactCraftLoaded(null))
      .apply(MarchesLoaded(marches));
  return [
    for (final i in AutoPlanner.decide(
      state: state,
      settings: s
          .withFlag(BoolSetting.mergePacts, true)
          .withFlag(BoolSetting.merge3, true),
      tables: fast,
      now: DateTime(2026, 12, 4),
      lordLevel: 60,
    ))
      if (i.action case final a?
          when a is WearGearAction || a is PactCraftAction)
        a,
  ];
}

List<Intent> upgrading({required int worn, Set<String> givenUp = const {}}) {
  const building = GameTables(
    gearKinds: {100: (21, 1), 101: (21, 1)},
    gearEffects: {
      (101, 3): {248: 500},
    },
    buildingLevels: {
      (AutoPlanner.castle, 2): BuildingLevel(
        cost: LevelCost(
          seconds: 60,
          food: 0,
          stone: 0,
          wood: 0,
          ore: 0,
          gold: 0,
        ),
        group: 0,
        power: 1,
      ),
    },
  );
  final pieces = [piece(1, 100), piece(2, 101)];
  final state = const AccountState()
      .apply(GearOwnedLoaded(first: true, pieces: pieces))
      .apply(
        GearWornLoaded([
          pieces[worn - 1],
          null,
          null,
          null,
          null,
          null,
          null,
          null,
        ]),
      )
      .apply(
        const ResourcesLoaded({
          ResourceKind.food: Resource(stock: 1000, perHour: 0),
        }),
      )
      .apply(
        const BuildingsLoaded([
          Building(x: 0, y: 0, buildId: AutoPlanner.castle, level: 1),
        ]),
      );
  return [
    for (final i in AutoPlanner.decide(
      state: state,
      settings: const AccountSettings().withFlag(BoolSetting.autoUpgrade, true),
      tables: building,
      now: DateTime(2026, 12, 4),
      lordLevel: 60,
      givenUp: givenUp,
    ))
      if (i.action is WearGearAction || i.action is UpgradeBuildingAction) i,
  ];
}

void main() {
  test('familiar gear on first, then the order', () {
    expect(merging(worn: 1), [const WearGearAction(0, 2, item: 101)]);
    expect(merging(worn: 2).single, isA<PactCraftAction>());
    final off = const AccountSettings().withFlag(
      BoolSetting.autoSwitchGear,
      false,
    );
    expect(merging(worn: 1, s: off).single, isA<PactCraftAction>());
  });

  test('building gear first; a refused order wants none', () {
    expect(
      upgrading(worn: 1).single.action,
      const WearGearAction(0, 2, item: 101),
    );
    final order = upgrading(worn: 2).single;
    expect(order.action, isA<UpgradeBuildingAction>());
    expect(
      upgrading(worn: 1, givenUp: {order.key}).single.action,
      isA<UpgradeBuildingAction>(),
    );
  });

  test('Không: nothing to wear', () {
    expect(plan(const AccountSettings()), isEmpty);
  });

  test('Xây Dựng: the building helmet after the idle seconds', () {
    final idle = const AccountSettings().withNumber(IntSetting.idleGearSet, 4);
    final intent = plan(idle).single;
    expect(intent.action, const WearGearAction(0, 2, item: 101));
    expect(intent.why, const GearIdle(4));
    expect(intent.delay, const Duration(seconds: 300));
    final soon = idle.withNumber(IntSetting.idleGearSeconds, 60);
    expect(plan(soon).single.delay, const Duration(seconds: 60));
  });
}
