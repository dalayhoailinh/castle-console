import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/furniture.dart';
import 'package:app/features/autopilot/domain/auto_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const mine = 2;
  const stoneDesk = 7;
  const woodBed = 8;
  final now = DateTime.fromMillisecondsSinceEpoch(1000000);
  final tables = GameTables(
    buildingLevels: {
      (mine, 6): BuildingLevel(
        cost: LevelCost(
          seconds: 60,
          food: 100,
          stone: 0,
          wood: 0,
          ore: 0,
          gold: 0,
        ),
        group: 0,
        power: 1,
      ),
    },
    // slot -> (furniture, building level that opens it)
    furnitureSlots: const {
      mine: {
        0: (stoneDesk, 1),
        1: (stoneDesk, 3),
        5: (woodBed, 1),
        6: (woodBed, 6),
      },
    },
    // Rows 1..12 as in the game
    furnitureCosts: {
      for (var k = 1; k <= 12; k++) ...{
        (stoneDesk, k): (1, k < 12 ? k * 10 : 0),
        (woodBed, k): (2, k < 12 ? k * 100 : 0),
      },
    },
  );
  final asked = const AccountSettings().withFlag(BoolSetting.autoUpgrade, true);
  const building = Building(x: 2, y: 3, buildId: mine, level: 5);
  AccountState town({int stone = 1000, int wood = 1000}) => const AccountState()
      .apply(
        ResourcesLoaded({
          ResourceKind.food: Resource(stock: 1000, perHour: 0),
          ResourceKind.stone: Resource(stock: stone, perHour: 0),
          ResourceKind.wood: Resource(stock: wood, perHour: 0),
        }),
      )
      .apply(const BuildingsLoaded([building]))
      .apply(
        const FurnitureLoaded({
          (2, 3): [4, 4, 0, 0, 0, 4, 0],
        }),
      );

  List<Intent> plan(AccountState state) =>
      AutoPlanner.decide(
            state: state,
            settings: asked,
            tables: tables,
            now: now,
          )
          .where(
            (i) =>
                i.action is UpgradeFurnitureAction ||
                i.action is UpgradeBuildingAction,
          )
          .toList();

  test('open slots must reach the building level, 12 at most', () {
    expect(Furniture.progress(tables, town(), building), (0, 3));
    expect(Furniture.needed(tables, town(), building), 5);
    final five = town().apply(
      const FurnitureLoaded({
        (2, 3): [5, 5, 0, 0, 0, 5, 0],
      }),
    );
    expect(Furniture.needed(tables, five, building), isNull);
    expect(
      Furniture.cost(tables, five, building),
      isNull,
      reason: 'none to lift',
    );
    const tall = Building(x: 2, y: 3, buildId: mine, level: 20);
    final twelve = const AccountState().apply(
      const FurnitureLoaded({
        (2, 3): [12, 12, 0, 0, 0, 12, 12],
      }),
    );
    expect(Furniture.needed(tables, twelve, tall), isNull);
    final eleven = const AccountState().apply(
      const FurnitureLoaded({
        (2, 3): [11, 12, 0, 0, 0, 12, 12],
      }),
    );
    expect(Furniture.needed(tables, eleven, tall), 12);
    expect(Furniture.cost(tables, eleven, tall), {ResourceKind.stone: 110});
  });

  test('the bill: every slot that can go up, building a slot is free', () {
    expect(Furniture.cost(tables, town(), building), {
      ResourceKind.stone: 80,
      ResourceKind.wood: 400,
    });
    const fresh = Building(x: 2, y: 3, buildId: mine, level: 1);
    final empty = const AccountState().apply(const BuildingsLoaded([fresh]));
    expect(Furniture.cost(tables, empty, fresh), isEmpty);
    expect(Furniture.needed(tables, empty, fresh), 1);
  });

  test('sent only when the warehouse pays all of it', () {
    expect(plan(town(stone: 80, wood: 399)), isEmpty, reason: 'wood short');
    final first = plan(town(stone: 80, wood: 400)).single;
    expect(
      first.action,
      const UpgradeFurnitureAction(x: 2, y: 3, buildId: mine, level: 5),
    );
    expect(
      first.why,
      const FurnitureShort(0, 3, {
        ResourceKind.stone: 80,
        ResourceKind.wood: 400,
      }),
    );
    expect(first.oncePerSession, isTrue);
  });

  test('a refusal changes nothing; the same key is not sent again', () {
    final refused = town().apply(const FurnitureRefused(x: 2, y: 3, code: 1));
    expect(refused, town());
    expect(plan(refused).single.key, plan(town()).single.key);
  });
}
