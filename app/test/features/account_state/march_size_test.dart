import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/research.dart';
import 'package:app/features/account_state/domain/march_size.dart';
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
  final tables = GameTables(
    buildingLevelEffects: const {
      (8, 12): {MarchSize.sizeEffect: 44000},
      (1, 12): {258: 900},
    },
    researchLevels: {
      (123, 1): const ResearchLevel(
        cost: free,
        academyLevel: 23,
        requires: [],
        power: 0,
        effect: MarchSize.gatherEffect,
        value: 500,
        anima: 0,
        item: 0,
        itemCount: 0,
        technolabesNeeded: 0,
        mana: 0,
      ),
    },
  );

  AccountState account(Map<int, int> research) => const AccountState()
      .apply(
        const BuildingsLoaded([
          Building(x: 0, y: 0, buildId: 8, level: 12),
          Building(x: 1, y: 0, buildId: 1, level: 12),
        ]),
      )
      .apply(
        ResearchLoaded(
          ResearchState(levels: research, runningId: 0, targetLevel: 0),
        ),
      );

  test('castle 12: 44 000, as the game showed (Quy mô 7 749 / 44 000)', () {
    expect(MarchSize.gathering(account(const {}), tables), 44000);
  });

  test('gathering research adds its size', () {
    expect(MarchSize.gathering(account(const {123: 1}), tables), 44500);
  });

  test('an attack march has no gathering research in it', () {
    expect(MarchSize.attack(account(const {123: 1}), tables), 44000);
    expect(MarchSize.attack(const AccountState(), tables), isNull);
  });

  test('unknown before buildings and research', () {
    expect(MarchSize.gathering(const AccountState(), tables), isNull);
  });
}
