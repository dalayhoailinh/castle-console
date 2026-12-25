import 'entities/account_state.dart';
import 'entities/army.dart';
import 'entities/lord_fate.dart';

class AwayReport {
  static const ignoredLosses = 100;

  final Duration away;
  final int troopsBefore;
  final int troopsAfter;
  final int newInjured;
  final LordFate? lord;

  const AwayReport({
    required this.away,
    required this.troopsBefore,
    required this.troopsAfter,
    required this.newInjured,
    this.lord,
  });

  int get lost => troopsBefore - troopsAfter < ignoredLosses
      ? 0
      : troopsBefore - troopsAfter;

  bool get isBad => lost > 0 || lord != null;

  static AwayReport? compare(
    AccountState before,
    AccountState after,
    Duration away,
  ) {
    bool allHome(AccountState s) => s.map.marches?.isEmpty ?? false;
    final tier5 = allHome(before) && allHome(after);
    final had = _troops(before, tier5: tier5);
    final has = _troops(after, tier5: tier5);
    if (had == null || has == null) return null;
    final fate = after.map.lord;
    final fell = fate is LordCaptive || fate is LordDead;
    return AwayReport(
      away: away,
      troopsBefore: had,
      troopsAfter: has,
      newInjured: (_injured(after) - _injured(before)).clamp(0, 1 << 40),
      lord: fell && before.map.lord.runtimeType != fate.runtimeType
          ? fate
          : null,
    );
  }

  static int? _troops(AccountState state, {required bool tier5}) {
    final home = state.army.soldiers;
    final marches = state.map.marches;
    if (home == null || marches == null) return null;
    int sum(SoldierGrid grid) => _sum({
      for (final MapEntry(key: cell, :value) in grid.entries)
        if (tier5 || cell.$2 < 5) cell: value,
    });
    return marches.fold<int>(
      sum(home),
      (all, m) => all + (m.soldiers.isEmpty ? m.troops : sum(m.soldiers)),
    );
  }

  static int _injured(AccountState state) {
    final hospital = state.army.hospital;
    if (hospital == null) return 0;
    return _sum(hospital.injured) + _sum(hospital.healing);
  }

  static int _sum(SoldierGrid grid) => grid.values.fold(0, (a, b) => a + b);
}
