import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/entities/hero_stages.dart';

abstract final class FightSetup {
  static const miniKind = 1;
  static const bigKind = 2;
  static const eliteKind = 3;
  static const _bigEvery = 3;

  // Stage point -> table and key of the simulator
  static (int, int) simStage(int mode, int point) {
    if (mode == HeroStages.eliteMode) return (eliteKind, point);
    if (point % _bigEvery == 0) return (bigKind, point ~/ _bigEvery);
    return (miniKind, (point - 1) ~/ _bigEvery * 2 + point % _bigEvery);
  }

  // Front to back, the only order the server takes
  static List<int> frontToBack(Iterable<int> heroes, GameTables tables) =>
      [...heroes]..sort(
        (a, b) => (tables.heroPositions[a] ?? 0).compareTo(
          tables.heroPositions[b] ?? 0,
        ),
      );
}
