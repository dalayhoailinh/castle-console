import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/autopilot/domain/auto_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const mine = 2;
  final now = DateTime.fromMillisecondsSinceEpoch(1000000 * 1000);
  LevelCost cost(int seconds) => LevelCost(
    seconds: seconds,
    food: 100,
    stone: 0,
    wood: 0,
    ore: 0,
    gold: 0,
  );
  final tables = GameTables(
    buildingLevels: {
      (mine, 6): BuildingLevel(cost: cost(3600), group: 0, power: 1),
      (mine, 7): BuildingLevel(cost: cost(49 * 3600), group: 0, power: 1),
    },
  );
  final asked = const AccountSettings()
      .withFlag(BoolSetting.autoUpgrade, true)
      .withFlag(BoolSetting.spendGems, true)
      .withFlag(BoolSetting.rentBuildQueue, true)
      .withNumber(IntSetting.gemReserve, 1000);
  final castle = BuildQueue(
    kind: BuildQueueKind.construct,
    x: 0,
    y: 0,
    buildId: 8,
    level: 12,
    endsAt: now.add(const Duration(hours: 5)),
  );
  AccountState town({
    int gems = 1300,
    int level = 5,
    DateTime? rentedUntil,
  }) => const AccountState()
      .apply(
        ResourcesLoaded({ResourceKind.food: Resource(stock: 1000, perHour: 0)}),
      )
      .apply(
        BuildingsLoaded([Building(x: 2, y: 3, buildId: mine, level: level)]),
      )
      .apply(BuildQueuesLoaded([castle, BuildQueue.idle.withRent(rentedUntil)]))
      .apply(GemsChanged(gems));

  List<Intent> plan(AccountState state, AccountSettings s) =>
      AutoPlanner.decide(state: state, settings: s, tables: tables, now: now)
          .where(
            (i) =>
                i.action is RentQueueAction ||
                i.action is UpgradeBuildingAction,
          )
          .toList();

  test('queue 1 busy, queue 2 ran out, a ready job: rent once', () {
    final rent = plan(town(), asked).single;
    expect(rent.action, const RentQueueAction(times: 1, gems: 300));
    expect(rent.why, const QueueRentNeeded(3600));
    expect(rent.oncePerSession, isTrue);
  });

  test('not when off, short of the reserve, or no job fits 48 hours', () {
    expect(
      plan(town(), asked.withFlag(BoolSetting.rentBuildQueue, false)),
      isEmpty,
    );
    expect(plan(town(), asked.withFlag(BoolSetting.spendGems, false)), isEmpty);
    expect(
      plan(town(gems: 1299), asked),
      isEmpty,
      reason: '1 299 - 300 < 1 000',
    );
    expect(plan(town(level: 6), asked), isEmpty, reason: 'only a 49 h job');
  });

  test('rented: queue 2 takes only a job that ends before the rent', () {
    final rented = plan(
      town(rentedUntil: now.add(const Duration(hours: 2))),
      asked,
    ).single;
    expect(
      rented.action,
      const UpgradeBuildingAction(x: 2, y: 3, buildId: mine, toLevel: 6),
    );
    expect(
      plan(town(rentedUntil: now.add(const Duration(minutes: 59))), asked),
      isEmpty,
      reason: 'a 1 h job would make the game ask for gems',
    );
  });
}
