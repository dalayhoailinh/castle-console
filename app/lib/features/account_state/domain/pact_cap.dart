import '../../../core/tables/game_tables.dart';
import 'entities/account_state.dart';

abstract final class PactCap {
  static const effect = 357;
  static const skill = 39;

  static int? of(AccountState state, GameTables tables) {
    final buildings = state.buildings;
    final familiars = state.familiars.list;
    if (buildings == null || familiars == null) return null;
    final effects = tables.levelEffectsOf(state.buildTable);
    var cap = 0;
    for (final b in buildings) {
      cap += effects[(b.buildId, b.level)]?[effect] ?? 0;
    }
    for (final f in familiars) {
      final skills = tables.familiarSkills[f.id] ?? const <int>[];
      for (final (i, id) in skills.indexed) {
        if (id == skill && i < f.skillLevels.length) cap += f.skillLevels[i];
      }
    }
    return cap;
  }
}
