import 'dart:async';

import '../../session/domain/entities/session_status.dart';
import '../../session/presentation/cubit/session_cubit.dart';
import '../domain/entities/link_report.dart';

class WindowsStates {
  final DateTime Function() _now;
  late final StreamSubscription<SessionStatus> _statuses;
  var _state = WindowsState.idle;
  late DateTime _since;
  DateTime? _restartAt;

  WindowsStates({
    required Stream<SessionStatus> statuses,
    required SessionStatus current,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    _since = _now();
    _onStatus(current);
    _statuses = statuses.listen(_onStatus);
  }

  static const _network = {
    SessionEndReason.reloginAsked,
    SessionEndReason.serverClosed,
    SessionEndReason.noHeartbeatReply,
    SessionEndReason.cannotConnect,
    SessionEndReason.noNetwork,
    SessionEndReason.loginSilent,
    SessionEndReason.unknown,
  };

  static WindowsState _ended(SessionEnded ended) => switch (ended.reason) {
    SessionEndReason.kickedElsewhere => WindowsState.elsewhere,
    final reason when _network.contains(reason) => WindowsState.away,
    _ => WindowsState.trouble,
  };

  void _onStatus(SessionStatus status) {
    final next = switch (status) {
      SessionInGame() => WindowsState.inGame,
      SessionStopped() when _state == WindowsState.idle => WindowsState.idle,
      SessionStopped() => WindowsState.stopped,
      SessionEnded() => _ended(status),
      SessionWaiting(:final ended) => _ended(ended),
      SessionAwaitingNetwork() => WindowsState.away,
      SessionAwaitingUpdate() || SessionOpeningGame() => WindowsState.trouble,
      SessionConnecting() => switch (_state) {
        WindowsState.elsewhere => WindowsState.elsewhere,
        WindowsState.trouble => WindowsState.trouble,
        _ => WindowsState.away,
      },
    };
    _restartAt = status is SessionStopped ? status.restartAt : null;
    if (next == _state) return;
    _state = next;
    _since = _now();
  }

  AccountReport report(String ref, String name, {required Duration yields}) =>
      AccountReport(
        ref: ref,
        name: name,
        state: _state,
        since: _since,
        restartAt: _restartAt,
        yields: yields,
      );

  Future<void> close() => _statuses.cancel();
}

class WindowsStatesBook {
  final _byAccount = <int, WindowsStates>{};

  WindowsStates of(int userId, SessionCubit session) => _byAccount.putIfAbsent(
    userId,
    () => WindowsStates(statuses: session.stream, current: session.state),
  );
}
