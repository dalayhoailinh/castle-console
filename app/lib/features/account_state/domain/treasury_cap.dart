import '../../../core/tables/game_tables.dart';
import 'entities/account_state.dart';

abstract final class TreasuryCap {
  static const effect = 278;

  static int? of(AccountState state, GameTables tables) {
    final buildings = state.buildings;
    final research = state.research;
    if (buildings == null || research == null) return null;
    final effects = tables.levelEffectsOf(state.buildTable);
    var cap = 0;
    for (final b in buildings) {
      cap += effects[(b.buildId, b.level)]?[effect] ?? 0;
    }
    for (final MapEntry(key: id, value: level) in research.levels.entries) {
      final row = tables.researchLevels[(id, level)];
      if (row != null && row.effect == effect) cap += row.value;
    }
    return cap;
  }
}
