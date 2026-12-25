import 'dart:math';

import '../../../core/utils/coordinates.dart';
import '../../account_state/domain/entities/army.dart';
import '../../account_state/domain/entities/world.dart';

typedef RealmMine = ({int kind, int zone, int point});

abstract final class GatherPlanner {
  static const firstMine = 1; // food
  static const lastMine = 5;
  static const unmeasuredFactor = 3.0;
  static const keptHome = 1; // the bot always left one soldier
  static const realmLevel = 5;

  // Largest bonus seen: a mine only lowers it
  static double? factor(
    List<LoadSample> loads,
    Map<(int, int), int> perSoldier, {
    bool listed = true,
  }) {
    double? best;
    for (final sample in loads) {
      if (sample.fromMarchList && !listed) continue;
      final base = baseLoad(sample.soldiers, perSoldier);
      if (base == 0) continue;
      // capacity = floor(base * (1 + bonus / 10000))
      final bonus = ((sample.capacity / base - 1) * 10000 - 1e-6).ceil();
      final f = (10000 + max(0, bonus)) / 10000;
      if (best == null || f > best) best = f;
    }
    return best;
  }

  // Mine kind -> (owned + carried) / weight
  static Map<int, double> holdings({
    required Map<int, int> owned,
    required Map<int, int> weights,
    required Iterable<March> marches,
    required Map<(int, int), int> perSoldier,
    required double factor,
  }) {
    final carried = <int, double>{};
    for (final m in marches) {
      if (m.pointKind < firstMine || m.pointKind > lastMine) continue;
      final load =
          m.loot?.toDouble() ??
          (m.maxLoad > 0
              ? m.maxLoad.toDouble()
              : baseLoad(m.soldiers, perSoldier) * factor);
      carried[m.pointKind] = (carried[m.pointKind] ?? 0) + load;
    }
    return {
      for (var kind = firstMine; kind <= lastMine; kind++)
        kind:
            ((owned[kind] ?? 0) + (carried[kind] ?? 0)) /
            max(1, weights[kind] ?? 1),
    };
  }

  static RealmMine? realmMine({
    required List<(int, int, int)> mines,
    required Set<int> kinds,
    required Map<int, double> holdings,
    required Iterable<March> marches,
  }) {
    final taken = {
      for (final m in marches)
        if (m.isInRealm) (m.zone, m.point),
    };
    final order = [...kinds]
      ..sort((a, b) => (holdings[a] ?? 0).compareTo(holdings[b] ?? 0));
    for (final kind in order) {
      for (final (mineKind, x, y) in mines) {
        if (mineKind != kind) continue;
        final (zone, point) = realmTileAt(x, y);
        if (taken.contains((zone, point))) continue;
        return (kind: kind, zone: zone, point: point);
      }
    }
    return null;
  }

  static int baseLoad(SoldierGrid troops, Map<(int, int), int> perSoldier) {
    var total = 0;
    for (final MapEntry(key: cell, value: count) in troops.entries) {
      total += count * (perSoldier[cell] ?? 0);
    }
    return total;
  }

  static SoldierGrid pick(
    SoldierGrid castle,
    int amount,
    Map<(int, int), int> perSoldier,
    double factor, {
    bool highFirst = false,
    int? maxTroops,
  }) {
    final picked = <(int, int), int>{};
    var left = amount.toDouble();
    var room = maxTroops ?? 1 << 31;
    var keep = keptHome;
    for (final tier
        in highFirst ? const [5, 4, 3, 2, 1] : const [1, 2, 3, 4, 5]) {
      for (var kind = 0; kind < 4 && left > 0 && room > 0; kind++) {
        final cell = (kind, tier);
        final load = perSoldier[cell] ?? 0;
        final have = (castle[cell] ?? 0) - keep;
        if ((castle[cell] ?? 0) > 0) keep = 0;
        if (have <= 0 || load == 0) continue;
        final each = load * factor;
        final take = min(min(have, room), (left / each).ceil());
        picked[cell] = take;
        left -= take * each;
        room -= take;
      }
    }
    return picked;
  }

  static List<MapTile> mines({
    required Iterable<MapTile> tiles,
    required (int, int) castle,
    required Set<int> kinds,
    required Set<int> levels,
    required int minimum,
    required double maxUnits,
    required bool higherFirst,
    required Set<(int, int)> taken,
    required DateTime now,
    Map<int, double>? stocks,
  }) {
    final found = [
      for (final t in tiles)
        if (kinds.contains(t.kind) &&
            levels.contains(t.level) &&
            t.gatherer.isEmpty &&
            !taken.contains((t.zone, t.point)) &&
            (t.leftAt(now) ?? 0) >= max(minimum, 1) &&
            marchDistance(castle, (t.zone, t.point)) <= maxUnits)
          t,
    ];
    int rank(MapTile a, MapTile b) {
      final order = [
        if (stocks != null)
          (stocks[a.kind] ?? 0).compareTo(stocks[b.kind] ?? 0),
        if (higherFirst) (b.level ?? 0).compareTo(a.level ?? 0),
        marchDistance(castle, (
          a.zone,
          a.point,
        )).compareTo(marchDistance(castle, (b.zone, b.point))),
        a.zone.compareTo(b.zone),
        a.point.compareTo(b.point),
      ];
      return order.firstWhere((c) => c != 0, orElse: () => 0);
    }

    return found..sort(rank);
  }
}
