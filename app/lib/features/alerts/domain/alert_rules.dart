import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/entities/lord_fate.dart';
import 'entities/alert.dart';

abstract final class AlertRules {
  static const scoutLine = 8;
  static const attackLine = 5;
  static const rallyLines = {4, 11};
  static const attackedShown = Duration(minutes: 10);
  static const shieldGoneShown = Duration(minutes: 30);

  static AlertKind? lineKind(int kind) => switch (kind) {
    scoutLine => AlertKind.scoutComing,
    attackLine => AlertKind.attackComing,
    _ when rallyLines.contains(kind) => AlertKind.rallyComing,
    _ => null,
  };

  static String lineKey(int lineId) => 'line:$lineId';

  static Map<String, DateTime> shields(AccountState state, DateTime now) => {
    for (final buff in state.buffs)
      if (buff.kind == BuffKind.shield && buff.endsAt.isAfter(now))
        '${buff.buffId}:${buff.endsAt.millisecondsSinceEpoch}': buff.endsAt,
  };

  static List<Alert> onChange(
    AccountState before,
    AccountState after,
    DateTime now,
  ) {
    final unshielded = shields(after, now).isEmpty;
    final known = {for (final l in before.map.watchLines) l.lineId};
    return [
      for (final line in after.map.watchLines)
        if (!known.contains(line.lineId))
          if (lineKind(line.kind) case final kind?)
            Alert(
              key: lineKey(line.lineId),
              kind: kind,
              raisedAt: now,
              until: line.arrivesAt,
              unshielded: unshielded && line.slot == null,
              aimedAtMarch: line.slot != null,
            ),
      if (after.map.lord case final LordCaptive held
          when before.map.lord is! LordCaptive)
        Alert(
          key: 'captured:${held.endsAt.millisecondsSinceEpoch}',
          kind: AlertKind.lordCaptured,
          raisedAt: now,
          until: held.endsAt,
          executableFrom: held.executableFrom,
        ),
      if (after.map.lord case final LordDead dead
          when before.map.lord is! LordDead && dead.isAway(now))
        Alert(
          key: 'executed:${dead.until.millisecondsSinceEpoch}',
          kind: AlertKind.lordExecuted,
          raisedAt: now,
          until: dead.until,
        ),
      if (after.map.attacks > before.map.attacks &&
          !after.adventure.isRaidHitting(now))
        Alert(
          key: 'attacked:${now.millisecondsSinceEpoch}',
          kind: AlertKind.attacked,
          raisedAt: now,
          until: now.add(attackedShown),
          unshielded: unshielded,
        ),
    ];
  }

  static List<Alert> onClock({
    required Map<String, DateTime> tracked,
    required Map<String, DateTime> running,
    required Set<String> warned,
    required DateTime now,
    required Duration warnBefore,
  }) => [
    for (final MapEntry(key: key, value: end) in running.entries)
      if (!warned.contains(key) && end.difference(now) <= warnBefore)
        Alert(
          key: 'shield-ending:$key',
          kind: AlertKind.shieldEnding,
          raisedAt: now,
          until: end,
        ),
    if (running.isEmpty)
      for (final MapEntry(key: key, value: end) in tracked.entries)
        if (!end.isAfter(now))
          Alert(
            key: 'shield-gone:$key',
            kind: AlertKind.shieldGone,
            raisedAt: now,
            until: now.add(shieldGoneShown),
            unshielded: true,
          ),
  ];
}
