import '../../../core/tables/game_tables.dart';
import 'entities/account_state.dart';
import 'entities/hero.dart';
import 'entities/lord_gear.dart';

abstract final class EnergyCap {
  static const base = 15000;
  static const effect = 319;
  static const starSteps = [0, 1, 2, 4, 8, 20]; // by star, times the skill
  static const maxRank = 8;

  static ({int value, bool exact})? of(AccountState state, GameTables tables) {
    final levels = state.research?.levels;
    final heroes = state.heroes;
    final worn = state.gear.worn;
    if (levels != null && heroes != null && worn != null) {
      return (
        value:
            base +
            research(levels, tables) +
            gear(state, tables) +
            _heroes(state, tables),
        exact: true,
      );
    }
    if (levels == null) return null;
    return (value: base + research(levels, tables), exact: false);
  }

  static int? steady(AccountState state, GameTables tables) {
    final cap = of(state, tables);
    if (cap == null) return null;
    return cap.exact ? cap.value - gear(state, tables) : cap.value;
  }

  static int research(Map<int, int> levels, GameTables tables) {
    var sum = 0;
    for (final MapEntry(key: id, value: level) in levels.entries) {
      final row = tables.researchLevels[(id, level)];
      if (row != null && row.effect == effect) sum += row.value;
    }
    return sum;
  }

  static int gear(AccountState state, GameTables tables) {
    var sum = 0;
    for (final piece in state.gear.worn ?? const <LordGear?>[]) {
      if (piece == null) continue;
      sum += tables.gearEnergyCaps[(piece.item, piece.colour)] ?? 0;
      for (final (gem, colour) in piece.gems) {
        if (colour <= 5) sum += tables.gearEnergyCaps[(gem, colour)] ?? 0;
      }
    }
    return sum;
  }

  static int _heroes(AccountState state, GameTables tables) {
    final owned = {
      for (final h in state.heroes ?? const <OwnedHero>[]) h.heroId: h,
    };
    var sum = 0;
    for (final skill in tables.heroEnergy) {
      final hero = owned[skill.hero];
      if (hero == null) continue;
      final rank = hero.enhance < maxRank ? hero.enhance : maxRank;
      if (rank < skill.minRank) continue;
      final step = hero.star < starSteps.length ? starSteps[hero.star] : 0;
      sum += skill.kind == 1
          ? step * skill.perStarStep + skill.base
          : (step * skill.perStarStep + skill.base * 1000) ~/ 10;
    }
    return sum;
  }
}
