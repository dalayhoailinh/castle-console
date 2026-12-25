import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/bag_resources.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:flutter_test/flutter_test.dart';

const tables = GameTables(
  resourceItems: {
    1009: (0, 30000),
    1014: (0, 150000),
    1019: (0, 500000),
    1024: (0, 2000000),
    1168: (0, 20000),
    1185: (0, 12000),
    1010: (1, 10000),
    1015: (1, 50000),
    1020: (1, 150000),
    1025: (1, 500000),
    1194: (1, 6000),
    1012: (3, 10000),
    1017: (3, 50000),
    1022: (3, 150000),
    1027: (3, 500000),
    1096: (3, 1500000),
    1212: (3, 6000),
    1214: (3, 15000),
  },
);

void main() {
  test('not enough in the bag: null; nothing short: empty', () {
    expect(
      BagResources.cover(
        {ResourceKind.food: 50001},
        {1009: 1, 1168: 1},
        tables,
      ),
      isNull,
    );
    expect(
      BagResources.cover(
        {ResourceKind.food: 50000},
        {1009: 1, 1168: 1},
        tables,
      ),
      [(1168, 1), (1009, 1)],
    );
    expect(BagResources.cover(const {}, {1009: 1}, tables), isEmpty);
  });

  test('shortfall: only what is missing; falling food keeps 10 minutes', () {
    final stock = {
      ResourceKind.food: const Resource(stock: 1000, perHour: -600),
      ResourceKind.stone: const Resource(stock: 5000, perHour: 90),
    };
    expect(
      BagResources.shortfall({
        ResourceKind.food: 1000,
        ResourceKind.stone: 4000,
        ResourceKind.ore: 10,
      }, stock),
      {ResourceKind.food: 100, ResourceKind.ore: 10},
    );

    expect(
      BagResources.shortfall(
        {ResourceKind.food: 302},
        {ResourceKind.food: const Resource(stock: 0, perHour: -802108)},
      ),
      {ResourceKind.food: 302},
    );
  });

  test('food falls on after the last word of the server', () {
    final told = DateTime(2026, 12, 24, 1, 23, 28);
    final state = const AccountState().apply(
      const ResourcesLoaded({
        ResourceKind.food: Resource(stock: 4590, perHour: -782169),
        ResourceKind.stone: Resource(stock: 7, perHour: 90),
      }),
      at: told,
    );
    int food(int seconds) => state
        .drainedTo(told.add(Duration(seconds: seconds)))
        .resources[ResourceKind.food]!
        .stock;
    expect((food(0), food(10), food(37)), (4590, 2418, 0));
    final twice = state
        .drainedTo(told.add(const Duration(seconds: 5)))
        .drainedTo(told.add(const Duration(seconds: 10)));
    expect(twice.resources[ResourceKind.food]!.stock, closeTo(2418, 1));
    final later = state.drainedTo(told.add(const Duration(hours: 1)));
    expect(later.resources[ResourceKind.stone]!.stock, 7);

    final next = state.apply(
      const ResourceChanged(
        ResourceKind.stone,
        Resource(stock: 9, perHour: 90),
      ),
      at: told.add(const Duration(minutes: 1)),
    );
    expect(next.resources[ResourceKind.food]!.toldAt, told);
  });

  test('pays: food must outlast the wait for the screen', () {
    const falling = {
      ResourceKind.food: Resource(stock: 3000, perHour: -720000),
    };
    expect(BagResources.pays(falling, {ResourceKind.food: 1000}), isTrue);
    expect(BagResources.pays(falling, {ResourceKind.food: 1001}), isFalse);
    expect(BagResources.pays(const {}, {ResourceKind.food: 1}), isFalse);
  });
}
