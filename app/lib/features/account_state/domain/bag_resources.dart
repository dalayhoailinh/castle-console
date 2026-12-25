import 'dart:math';

import '../../../core/tables/game_tables.dart';
import 'entities/account_state.dart';
import 'table_resources.dart';

abstract final class BagResources {
  // (item, count), food and small boxes first; null = short
  static List<(int, int)>? cover(
    Map<ResourceKind, int> short,
    Map<int, int> bag,
    GameTables tables,
  ) {
    final picked = <(int, int)>[];
    for (final kind in ResourceKind.values) {
      final need = short[kind] ?? 0;
      if (need <= 0) continue;
      final boxes = [
        for (final MapEntry(key: item, value: count) in bag.entries)
          if (count > 0)
            if (tables.resourceItems[item] case (final resource, final amount)
                when TableResources.of(resource) == kind && amount > 0)
              (item, amount, count),
      ]..sort((a, b) => a.$2 != b.$2 ? b.$2 - a.$2 : a.$1 - b.$1);
      final counts = _pick(need, boxes);
      if (counts == null) return null;
      for (final (item, _, _) in boxes.reversed) {
        final count = counts[item];
        if (count != null) picked.add((item, count));
      }
    }
    return picked;
  }

  static Map<int, int>? _pick(int need, List<(int, int, int)> boxes) {
    final counts = <int, int>{};
    var left = need;
    for (final (item, amount, owned) in boxes) {
      final take = min(owned, left ~/ amount);
      if (take <= 0) continue;
      counts[item] = take;
      left -= take * amount;
    }
    if (left <= 0) return counts;
    (int, int)? topUp;
    for (final (item, amount, owned) in boxes) {
      final spare = owned > (counts[item] ?? 0);
      if (spare && amount >= left && (topUp == null || amount < topUp.$2)) {
        topUp = (item, amount);
      }
    }
    if (topUp == null) return null;
    counts[topUp.$1] = (counts[topUp.$1] ?? 0) + 1;
    return counts;
  }

  static int total(Map<int, int> bag, GameTables tables, ResourceKind kind) {
    var sum = 0;
    for (final MapEntry(key: item, value: count) in bag.entries) {
      if (tables.resourceItems[item] case (final resource, final amount)
          when TableResources.of(resource) == kind && count > 0) {
        sum += amount * count;
      }
    }
    return sum;
  }

  static int leftInTenMinutes(Resource? r) {
    if (r == null) return 0;
    if (r.perHour >= 0) return r.stock;
    return max(0, r.stock + r.perHour ~/ 6);
  }

  static bool pays(
    Map<ResourceKind, Resource> stock,
    Map<ResourceKind, int> cost,
  ) => cost.entries.every((e) => _leftAfterScreenWait(stock[e.key]) >= e.value);

  static int _leftAfterScreenWait(Resource? r) {
    if (r == null) return 0;
    return r.perHour >= 0 ? r.stock : max(0, r.stock + r.perHour ~/ 360);
  }

  static Map<ResourceKind, int> shortfall(
    Map<ResourceKind, int> cost,
    Map<ResourceKind, Resource> stock,
  ) => {
    for (final MapEntry(key: kind, value: amount) in cost.entries)
      if (amount > 0)
        if (amount - leftInTenMinutes(stock[kind]) case final short
            when short > 0)
          kind: short,
  };
}
