import 'package:app/core/tables/game_tables.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const free = LevelCost(
    seconds: 0,
    food: 0,
    stone: 0,
    wood: 0,
    ore: 0,
    gold: 0,
  );

  test('a table the data lacks falls back to buildUP_NEW', () {
    final base = {(1, 2): BuildingLevel(cost: free, group: 0, power: 1)};
    final mb = {(29, 2): BuildingLevel(cost: free, group: 0, power: 3)};
    final tables = GameTables(
      buildingLevels: base,
      buildingLevelTables: {2: mb},
    );
    expect(tables.levelsOf(0), base);
    expect(tables.levelsOf(1), base);
    expect(tables.levelsOf(2), mb);
  });
}
