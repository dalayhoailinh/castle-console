import 'package:equatable/equatable.dart';

import '../../../core/tables/game_tables.dart';
import 'entities/account_state.dart';

class ResourceCapacity extends Equatable {
  static const base = 15000;
  static const percentScale = 10000; // 100 = 1 %
  // Attribute slots: flat capacity, then the percent
  static const _slots = {
    ResourceKind.food: (60, 152),
    ResourceKind.stone: (61, 153),
    ResourceKind.wood: (62, 154),
    ResourceKind.ore: (63, 155),
    ResourceKind.gold: (64, 137),
  };

  final int flat;
  final int? percent;

  const ResourceCapacity({required this.flat, required this.percent});

  int get total => flat + flat * (percent ?? 0) ~/ percentScale;

  static Map<ResourceKind, ResourceCapacity>? of(
    GameTables tables,
    AccountState state,
  ) {
    final buildings = state.buildings;
    if (buildings == null) return null;
    final slots = <int, int>{};
    for (final b in buildings) {
      final effects = tables.buildingEffects[(b.buildId, b.level)];
      for (final MapEntry(key: slot, value: v)
          in (effects ?? const {}).entries) {
        slots[slot] = (slots[slot] ?? 0) + v;
      }
    }
    final research = state.research;
    if (research != null) {
      for (final MapEntry(key: id, value: level) in research.levels.entries) {
        final row = tables.researchLevels[(id, level)];
        final slot = row == null ? null : effectSlot(row.effect);
        if (row != null && slot != null) {
          slots[slot] = (slots[slot] ?? 0) + row.value;
        }
      }
    }
    return {
      for (final MapEntry(key: kind, value: (flat, percent)) in _slots.entries)
        kind: ResourceCapacity(
          flat: base + (slots[flat] ?? 0),
          percent: research == null ? null : slots[percent] ?? 0,
        ),
    };
  }

  // effect id -> attribute; null = none
  static int? effectSlot(int effectId) {
    if (effectId < 201 || effectId > 550) return null;
    if ((effectId >= 518 && effectId <= 520) ||
        (effectId >= 533 && effectId <= 540)) {
      return null;
    }
    final slot = effectId < 521
        ? effectId - 201
        : effectId < 541
        ? effectId - 204
        : effectId - 212;
    return slot < 339 ? slot : null;
  }

  @override
  List<Object?> get props => [flat, percent];
}
