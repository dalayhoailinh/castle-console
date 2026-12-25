import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/stage_fight/domain/fight_setup.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('stage points: big = NormalStage[p / 3], mini, elite = point', () {
    expect(FightSetup.simStage(1, 105), (FightSetup.bigKind, 35));
    expect(FightSetup.simStage(1, 104), (FightSetup.miniKind, 70));
    expect(FightSetup.simStage(1, 1), (FightSetup.miniKind, 1));
    expect(FightSetup.simStage(2, 35), (FightSetup.eliteKind, 35));
  });

  test('a team goes front to back like the game sent it', () {
    const tables = GameTables(
      heroPositions: {10: 200, 29: 230, 13: 350, 5: 690, 15: 770},
    );
    expect(FightSetup.frontToBack([15, 5, 13, 29, 10], tables), [
      10,
      29,
      13,
      5,
      15,
    ]);
  });
}
