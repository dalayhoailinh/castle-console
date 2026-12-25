import '../../../core/tables/game_tables.dart';
import 'entities/account_state.dart';

abstract final class MarchSize {
  static const sizeEffect = 310; // Quy mô Quân đội Tối đa
  static const gatherEffect = 274; // Quy mô Quân đội Thu thập Tối đa

  static int? attack(AccountState state, GameTables tables) {
    final buildings = state.buildings;
    if (buildings == null) return null;
    final effects = tables.levelEffectsOf(state.buildTable);
    return buildings.fold<int>(
      0,
      (size, b) => size + (effects[(b.buildId, b.level)]?[sizeEffect] ?? 0),
    );
  }

  static int? gathering(AccountState state, GameTables tables) {
    final base = attack(state, tables);
    final research = state.research;
    if (base == null || research == null) return null;
    var size = base;
    for (final MapEntry(key: id, value: level) in research.levels.entries) {
      final row = tables.researchLevels[(id, level)];
      if (row != null && row.effect == gatherEffect) size += row.value;
    }
    return size;
  }
}
