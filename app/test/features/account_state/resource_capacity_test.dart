import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/research.dart';
import 'package:app/features/account_state/domain/resource_capacity.dart';
import 'package:app/features/account_state/presentation/account_state_texts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const farm = 4;
  const storage = 162;
  const tables = GameTables(
    buildingEffects: {
      (farm, 25): {60: 2875000},
      (farm, 10): {60: 15000},
    },
    researchLevels: {
      (storage, 10): ResearchLevel(
        cost: LevelCost(
          seconds: 1,
          food: 0,
          stone: 0,
          wood: 0,
          ore: 0,
          gold: 0,
        ),
        academyLevel: 1,
        requires: [],
        power: 0,
        effect: 353, // slot 152, food capacity percent
        value: 3000,
      ),
    },
  );

  test('effect ids map to attribute slots', () {
    expect(ResourceCapacity.effectSlot(261), 60);
    expect(ResourceCapacity.effectSlot(353), 152);
    expect(ResourceCapacity.effectSlot(338), 137);
    expect(ResourceCapacity.effectSlot(519), isNull);
    expect(ResourceCapacity.effectSlot(536), isNull);
    expect(ResourceCapacity.effectSlot(545), 333);
    expect(ResourceCapacity.effectSlot(200), isNull);
    expect(ResourceCapacity.effectSlot(551), isNull);
  });

  test('15 000 + every building, then the research percent of that', () {
    var state = const AccountState().apply(
      const BuildingsLoaded([
        Building(x: 0, y: 0, buildId: farm, level: 25),
        Building(x: 1, y: 0, buildId: farm, level: 10),
      ]),
    );
    final before = ResourceCapacity.of(tables, state)![ResourceKind.food]!;
    expect(before.flat, 15000 + 2875000 + 15000);
    expect(before.percent, isNull);
    expect(AccountStateTexts.percent(before.percent), '—');

    state = state.apply(
      const ResearchLoaded(
        ResearchState(levels: {storage: 10}, runningId: 0, targetLevel: 0),
      ),
    );
    final food = ResourceCapacity.of(tables, state)![ResourceKind.food]!;
    expect(food.percent, 3000);
    expect(food.total, 2905000 + 2905000 * 3000 ~/ 10000);
    expect(AccountStateTexts.percent(food.percent), '+30 %');
    expect(AccountStateTexts.percent(1220), '+12.20 %');
    expect(
      ResourceCapacity.of(tables, state)![ResourceKind.gold]!.total,
      15000,
    );
  });

  test('nothing before the buildings are read', () {
    expect(ResourceCapacity.of(tables, const AccountState()), isNull);
  });
}
