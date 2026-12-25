import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/building_upgrade.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/presentation/account_state_texts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const castle = 8;
  const mine = 2;
  const hammer = 1092;
  const tables = GameTables(
    buildingNames: {castle: 'Lâu Đài', mine: 'Mỏ đá'},
    itemNames: {hammer: 'Búa vàng'},
    buildingLevels: {
      (mine, 25): BuildingLevel(
        cost: LevelCost(
          seconds: 90061,
          food: 1000,
          stone: 0,
          wood: 500,
          ore: 0,
          gold: 0,
        ),
        group: 7,
        power: 10,
      ),
    },
    buildingNeeds: {
      7: [
        BuildingNeed(1, castle, 25),
        BuildingNeed(2, hammer, 1),
        BuildingNeed(3, 288, 1),
      ],
    },
  );

  AccountState stateWith({
    required int castleLevel,
    required int food,
    int hammers = 1,
  }) => const AccountState()
      .apply(
        ResourcesLoaded({
          ResourceKind.food: Resource(stock: food, perHour: 0),
          ResourceKind.wood: const Resource(stock: 900, perHour: 0),
        }),
      )
      .apply(
        BuildingsLoaded([
          Building(x: 0, y: 0, buildId: castle, level: castleLevel),
          const Building(x: 1, y: 1, buildId: mine, level: 24),
        ]),
      )
      .apply(BagPartLoaded(first: true, items: {hammer: hammers}));

  const target = Building(x: 1, y: 1, buildId: mine, level: 24);

  test(
    'everything there: ready, with the requirement of an unknown kind noted',
    () {
      final up = BuildingUpgrade.next(
        tables,
        stateWith(castleLevel: 25, food: 1000),
        target,
      )!;
      expect(up.toLevel, 25);
      expect(up.isReady, isTrue);
      expect(up.missingItems, isEmpty);
      expect(up.otherNeeds, 1);
      expect(AccountStateTexts.upgradeMissing(tables, up), 'điều kiện khác');
      expect(AccountStateTexts.levelCost(up.cost), 'Lương thực 1,000 · Gỗ 500');
      expect(
        AccountStateTexts.levelTime(up.toLevel, up.cost),
        '25 · 1 ngày 01:01:01',
      );
    },
  );

  test('short of food, of the castle level and of the gold hammer', () {
    final up = BuildingUpgrade.next(
      tables,
      stateWith(castleLevel: 24, food: 400, hammers: 0),
      target,
    )!;
    expect(up.isReady, isFalse);
    expect(up.missingResources, {ResourceKind.food: 600});
    expect(up.missingBuildings, [(castle, 25)]);
    expect(up.missingItems, {hammer: 1});
    expect(
      AccountStateTexts.upgradeMissing(tables, up),
      'Lâu Đài cấp 25 · Lương thực 600 · Búa vàng 1 · điều kiện khác',
    );
  });

  test('the item alone missing: not ready', () {
    final up = BuildingUpgrade.next(
      tables,
      stateWith(castleLevel: 25, food: 1000, hammers: 0),
      target,
    )!;
    expect(up.isReady, isFalse);
    expect(up.missingItems, {hammer: 1});
  });

  test('no next level in the table, or nothing read yet: no answer', () {
    final state = stateWith(castleLevel: 25, food: 1000);
    expect(
      BuildingUpgrade.next(
        tables,
        state,
        const Building(x: 1, y: 1, buildId: mine, level: 25),
      ),
      isNull,
    );
    expect(BuildingUpgrade.next(tables, const AccountState(), target), isNull);
  });
}
