import 'dart:math';

import '../../../core/tables/game_tables.dart';
import 'entities/account_state.dart';
import 'table_resources.dart';

enum FurnitureState { locked, buildable, top, done, upgradeable }

abstract final class Furniture {
  static const top = 12;

  static FurnitureState slotState(
    GameTables tables, {
    required int furniture,
    required int level,
    required int buildingLevel,
    required int unlock,
  }) {
    if (level == 0) {
      return unlock <= buildingLevel
          ? FurnitureState.buildable
          : FurnitureState.locked;
    }
    if (!tables.furnitureCosts.containsKey((furniture, level + 1))) {
      return FurnitureState.top;
    }
    return level < buildingLevel
        ? FurnitureState.upgradeable
        : FurnitureState.done;
  }

  // Level every open slot needs; null = nothing to do
  static int? needed(GameTables tables, AccountState state, Building b) {
    final (done, open) = progress(tables, state, b);
    return done < open ? min(b.level, top) : null;
  }

  static (int, int) progress(
    GameTables tables,
    AccountState state,
    Building b,
  ) {
    final want = min(b.level, top);
    final levels = state.furniture[(b.x, b.y)] ?? const FurnitureLevels([]);
    var done = 0;
    var open = 0;
    for (final MapEntry(key: slot, value: (_, unlock)) in _slots(tables, b)) {
      if (unlock > b.level) continue;
      open++;
      if (levels.level(slot, unlock) >= want) done++;
    }
    return (done, open);
  }

  // "Tự nâng cấp" bill; null = nothing to lift
  static Map<ResourceKind, int>? cost(
    GameTables tables,
    AccountState state,
    Building b,
  ) {
    final levels = state.furniture[(b.x, b.y)] ?? const FurnitureLevels([]);
    final bill = <ResourceKind, int>{};
    var any = false;
    for (final MapEntry(key: slot, value: (furniture, unlock)) in _slots(
      tables,
      b,
    )) {
      final level = levels.level(slot, unlock);
      final state = slotState(
        tables,
        furniture: furniture,
        level: level,
        buildingLevel: b.level,
        unlock: unlock,
      );
      if (state != FurnitureState.buildable &&
          state != FurnitureState.upgradeable) {
        continue;
      }
      any = true;
      for (var k = max(level, 1); k < b.level; k++) {
        final step = tables.furnitureCosts[(furniture, k)];
        if (step == null) break;
        final kind = TableResources.of(step.$1);
        if (kind != null && kind != ResourceKind.anima) {
          bill[kind] = (bill[kind] ?? 0) + step.$2;
        }
      }
    }
    return any ? bill : null;
  }

  static Iterable<MapEntry<int, (int, int)>> _slots(
    GameTables tables,
    Building b,
  ) => (tables.furnitureSlots[b.buildId] ?? const <int, (int, int)>{}).entries;
}
