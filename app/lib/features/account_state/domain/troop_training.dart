import '../../../core/tables/game_tables.dart';
import 'entities/account_state.dart';
import 'entities/army.dart';
import 'entities/world.dart';
import 'level_costs.dart';

abstract final class TroopTraining {
  static const barracks = 6;
  static const capacityEffect = 266;
  static const capacityPercentEffect = 267; // research, 1/10 000
  static const firstCutEffect = 280;
  static const healShare = 4000; // healing costs 40 %, 1/10 000
  static const topTier = 4;

  static int? capacity(AccountState state, GameTables tables) {
    final buildings = state.buildings;
    final research = state.research;
    if (buildings == null || research == null) return null;
    var flat = 0;
    for (final b in buildings) {
      if (b.buildId != barracks) continue;
      flat +=
          tables.levelEffectsOf(state.buildTable)[(
            b.buildId,
            b.level,
          )]?[capacityEffect] ??
          0;
    }
    final percent = _research(research.levels, tables, capacityPercentEffect);
    return flat * (10000 + percent) ~/ 10000;
  }

  // Research cut of one troop's price, 1/10 000
  static int cut(AccountState state, GameTables tables, int kind, int tier) {
    if (tier > topTier) return 0;
    final effect = firstCutEffect + (tier - 1) * 4 + kind;
    return _research(state.research?.levels ?? const {}, tables, effect);
  }

  static Map<ResourceKind, int> cost(
    AccountState state,
    GameTables tables,
    int kind,
    int tier,
    int count,
  ) {
    final unit = tables.soldierCosts[(kind, tier)];
    if (unit == null) return const {};
    final keep = 10000 - cut(state, tables, kind, tier);
    return {
      for (final MapEntry(key: resource, value: price) in LevelCosts.amounts(
        unit,
      ).entries)
        if (price > 0) resource: (price * keep + 9999) ~/ 10000 * count,
    };
  }

  // Healing: 40 % of the full price
  static Map<ResourceKind, int> healCost(
    GameTables tables,
    SoldierGrid troops,
  ) {
    final full = <ResourceKind, int>{};
    for (final MapEntry(key: cell, value: count) in troops.entries) {
      final unit = tables.soldierCosts[cell];
      if (unit == null) continue;
      for (final MapEntry(key: resource, value: price) in LevelCosts.amounts(
        unit,
      ).entries) {
        full[resource] = (full[resource] ?? 0) + price * count;
      }
    }
    return {
      for (final MapEntry(key: resource, value: amount) in full.entries)
        if (amount > 0) resource: (amount * healShare + 9999) ~/ 10000,
    };
  }

  static bool unlocked(
    AccountState state,
    GameTables tables,
    int kind,
    int tier,
  ) {
    final need = tables.soldierResearch[(kind, tier)];
    if (need == null) return false;
    return need == 0 || (state.research?.levels[need] ?? 0) > 0;
  }

  static int owned(AccountState state, int kind, int tier) {
    final army = state.army;
    final cell = (kind, tier);
    var total = army.soldiers?[cell] ?? 0;
    for (final march in state.map.marches ?? const <March>[]) {
      total += march.soldiers[cell] ?? 0;
    }
    final training = army.training;
    if (training != null &&
        training.isBusy &&
        training.kind == kind &&
        training.tier == tier) {
      total += training.quantity;
    }
    total += army.hospital?.injured[cell] ?? 0;
    total += army.hospital?.healing[cell] ?? 0;
    return total;
  }

  static int _research(Map<int, int> levels, GameTables tables, int effect) {
    var sum = 0;
    for (final MapEntry(key: id, value: level) in levels.entries) {
      final row = tables.researchLevels[(id, level)];
      if (row != null && row.effect == effect) sum += row.value;
    }
    return sum;
  }
}
