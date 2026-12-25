import 'dart:math';

import '../../../core/tables/game_tables.dart';

abstract final class ShopPlanner {
  // pack -> times; empty when not sold for gems
  static Map<StoreItem, int> cheapest(int need, Iterable<StoreItem> packs) {
    final sold = [
      for (final p in packs)
        if (p.gems > 0 && p.count > 0) p,
    ];
    if (need <= 0 || sold.isEmpty) return const {};
    final cost = List<int?>.filled(need + 1, null)..[0] = 0;
    final last = List<StoreItem?>.filled(need + 1, null);
    for (var n = 1; n <= need; n++) {
      for (final p in sold) {
        final before = cost[max(0, n - p.count)];
        if (before == null) continue;
        final total = before + p.gems;
        final best = cost[n];
        final bigger = best == total && p.count > last[n]!.count;
        if (best == null || total < best || bigger) {
          cost[n] = total;
          last[n] = p;
        }
      }
    }
    final picks = <StoreItem, int>{};
    for (var n = need; n > 0; n = max(0, n - last[n]!.count)) {
      picks[last[n]!] = (picks[last[n]!] ?? 0) + 1;
    }
    return picks;
  }

  static int price(Map<StoreItem, int> picks) =>
      picks.entries.fold(0, (sum, e) => sum + e.key.gems * e.value);
}
