import 'dart:async';

import '../../../core/utils/format.dart';
import '../../logs/domain/entities/log_entry.dart';
import '../../session/domain/entities/session_status.dart';
import '../domain/away_report.dart';
import '../domain/entities/account_state.dart';
import '../domain/entities/lord_fate.dart';

class AwayWatch {
  static const worthTelling = Duration(minutes: 5);
  static const settle = Duration(seconds: 10);

  final AccountState Function() numbers;
  final void Function(LogLevel level, String text) log;
  final DateTime Function() _now;
  late final StreamSubscription<SessionStatus> _statuses;
  late final StreamSubscription<Object?> _clock;

  (AccountState, DateTime)? _left;
  AccountState? _lastInGame;
  DateTime? _enteredAt;

  AwayWatch({
    required this.numbers,
    required this.log,
    required Stream<SessionStatus> statuses,
    required Stream<Object?> clock,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    _statuses = statuses.listen(_onStatus);
    _clock = clock.listen((_) => tick());
  }

  void _onStatus(SessionStatus status) {
    if (status is SessionInGame) {
      _enteredAt ??= _now();
      return;
    }
    if (_enteredAt == null) return;
    _enteredAt = null;
    if (_lastInGame case final seen?) _left = (seen, _now());
    _lastInGame = null;
  }

  void tick() {
    final entered = _enteredAt;
    final now = _now();
    if (entered == null || now.difference(entered) < settle) return;
    final state = numbers();
    _lastInGame = state;
    final left = _left;
    _left = null;
    if (left == null) return;
    final (before, at) = left;
    final away = entered.difference(at);
    if (away < worthTelling) return;
    final report = AwayReport.compare(before, state, away);
    if (report == null) return;
    log(report.isBad ? LogLevel.warning : LogLevel.info, text(report));
  }

  static String text(AwayReport r) {
    final change = r.lost > 0
        ? 'mất ${thousands(r.lost)} lính '
              '(${thousands(r.troopsBefore)} → ${thousands(r.troopsAfter)})'
        : 'không mất lính (${thousands(r.troopsAfter)})';
    final lord = switch (r.lord) {
      LordCaptive() => 'lãnh chúa bị bắt',
      LordDead() => 'lãnh chúa đã chết',
      _ => null,
    };
    return [
      'Lúc vắng ${countdown(r.away)}: $change',
      if (r.lost > 0 && r.newInjured > 0)
        'trong đó ${thousands(r.newInjured)} vào bệnh xá',
      ?lord,
    ].join(', ');
  }

  Future<void> close() async {
    await _statuses.cancel();
    await _clock.cancel();
  }
}
