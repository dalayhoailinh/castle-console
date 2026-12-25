import 'dart:math';

import '../../../core/utils/coordinates.dart';
import '../../account_state/domain/entities/hero.dart';
import '../../account_state/domain/entities/world.dart';
import '../../settings/domain/entities/account_settings.dart';

abstract final class HuntPlanner {
  static const monsterKind = 10;
  static const energyPerHit = 2100; // about 2 045 per hit seen
  static const teamSize = 5;
  static const pdefHigh = 1;
  static const mdefHigh = 2;
  static const agi = 2;
  static const intel = 3;

  // INT vs high PDEF, AGI vs MDEF; else last team
  static List<int> team({
    required int counter,
    required bool chosen,
    required List<int> agiHeroes,
    required List<int> intHeroes,
    required List<int>? lastTeam,
    required List<OwnedHero>? owned,
    required Map<int, int> heroKinds,
    Set<int> away = const {},
  }) {
    List<int> present(Iterable<int> ids) => [
      for (final id in ids)
        if (!away.contains(id)) id,
    ];
    if (chosen) {
      final list = switch (counter) {
        pdefHigh => intHeroes,
        mdefHigh => agiHeroes,
        _ => agiHeroes.any((id) => id != 0) ? agiHeroes : intHeroes,
      };
      return _padded(present(list));
    }
    final kind = switch (counter) {
      pdefHigh => intel,
      mdefHigh => agi,
      _ => null,
    };
    final strongest = [
      for (final h in _strongest(owned))
        if (!away.contains(h.heroId)) h,
    ];
    if (kind == null) {
      if (lastTeam != null && present(lastTeam).any((id) => id != 0)) {
        return _padded(present(lastTeam));
      }
      return _padded([for (final h in strongest.take(teamSize)) h.heroId]);
    }
    final ofKind = [
      for (final h in strongest)
        if (heroKinds[h.heroId] == kind) h.heroId,
    ];
    final rest = [
      for (final h in strongest)
        if (heroKinds[h.heroId] != kind) h.heroId,
    ];
    return _padded([...ofKind, ...rest]);
  }

  static List<OwnedHero> _strongest(List<OwnedHero>? owned) =>
      [...?owned]..sort((a, b) {
        final order = [
          b.star.compareTo(a.star),
          b.enhance.compareTo(a.enhance),
          b.level.compareTo(a.level),
          a.heroId.compareTo(b.heroId),
        ];
        return order.firstWhere((c) => c != 0, orElse: () => 0);
      });

  static List<int> _padded(List<int> ids) => [
    for (var i = 0; i < teamSize; i++) i < ids.length ? ids[i] : 0,
  ];

  static List<MapTile> monsters({
    required Iterable<MapTile> tiles,
    required (int, int) castle,
    required Set<int> levels,
    required Set<int> counters,
    required Map<int, int> counterOf,
    required Set<int>? kinds, // null = every monster
    required double maxUnits,
    required HuntPriority priority,
    required int stealPercent,
    required Set<(int, int)> contested,
  }) {
    final found = [
      for (final t in tiles)
        if (t.kind == monsterKind &&
            t.monster != null &&
            levels.contains(t.level) &&
            counters.contains(counterOf[t.monster] ?? 0) &&
            (kinds == null || kinds.contains(t.monster)) &&
            (t.health ?? 100) > 0 &&
            (priority != HuntPriority.steal ||
                (t.health ?? 100) < stealPercent) &&
            !contested.contains((t.zone, t.point)) &&
            marchDistance(castle, (t.zone, t.point)) <= maxUnits)
          t,
    ];
    int rank(MapTile a, MapTile b) {
      final ha = a.health ?? 100;
      final hb = b.health ?? 100;
      final order = [
        if (priority == HuntPriority.fullHealth) hb.compareTo(ha),
        if (priority == HuntPriority.lowHealth ||
            priority == HuntPriority.steal)
          ha.compareTo(hb),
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

  // Combo bonus of the n-th hit, 1/10000
  static const comboSeen = 10;
  static const maxHits = 40;
  static const _samples = 5;

  static int comboScale(int hits) {
    var scale = hits <= 0 ? 0 : 1400;
    for (var k = 2; k <= min(hits, comboSeen); k++) {
      scale += 950 + 50 * k;
    }
    return scale;
  }

  static double? hitShare(List<ReportSummary> reports, int monster, int level) {
    final shares = [
      for (final r in reports)
        if (r.kind == ReportKind.monster &&
            r.monsterId == monster &&
            r.monsterLevel == level)
          if ((r.healthBefore, r.healthAfter, r.healthMax, r.actions)
              case (final before?, final after?, final max?, final actions?)
              when after > 0 && max > 0 && actions > 0)
            (before - after) /
                max /
                actions /
                (1 + (r.comboScale ?? 0) / 10000),
    ].take(_samples).toList();
    if (shares.isEmpty) return null;
    return shares.reduce((a, b) => a + b) / shares.length;
  }

  static int? hitsToKill(double share, double healthPercent) {
    var left = healthPercent / 100;
    var hits = 0;
    while (left > 1e-9) {
      if (hits >= maxHits) return null;
      left -= share * (1 + comboScale(hits) / 10000);
      hits++;
    }
    return hits;
  }

  static (int, int)? energyItem(
    Map<int, int>? bag,
    Map<int, int> items,
    int gap,
  ) {
    (int, int)? best;
    var bestOver = 0;
    var largest = (0, 0, 0);
    for (final MapEntry(key: id, value: energy) in items.entries) {
      final have = bag?[id] ?? 0;
      if (have <= 0 || energy <= 0) continue;
      if (energy > largest.$1) largest = (energy, id, have);
      final count = (gap / energy).ceil();
      if (count > have) continue;
      final over = count * energy - gap;
      if (best == null || over < bestOver) {
        best = (id, count);
        bestOver = over;
      }
    }
    return best ?? (largest.$1 == 0 ? null : (largest.$2, largest.$3));
  }

  static int bagEnergy(Map<int, int>? bag, Map<int, int> items) => [
    for (final MapEntry(key: id, value: energy) in items.entries)
      (bag?[id] ?? 0) * energy,
  ].fold(0, (a, b) => a + b);

  static int killsToday(List<ReportSummary> reports, DateTime now) => reports
      .where(
        (r) =>
            r.kind == ReportKind.monster &&
            r.healthAfter == 0 &&
            r.at.year == now.year &&
            r.at.month == now.month &&
            r.at.day == now.day,
      )
      .length;
}
