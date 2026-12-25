import 'package:equatable/equatable.dart';

import '../../../role/domain/entities/lord.dart';

sealed class SessionStatus extends Equatable {
  const SessionStatus();

  bool get isRunning =>
      this is SessionConnecting ||
      this is SessionInGame ||
      this is SessionWaiting ||
      this is SessionAwaitingUpdate ||
      this is SessionAwaitingNetwork ||
      this is SessionOpeningGame;

  @override
  List<Object?> get props => [];
}

final class SessionStopped extends SessionStatus {
  final DateTime? restartAt;
  final bool gameOpen;

  const SessionStopped({this.restartAt, this.gameOpen = false});

  @override
  List<Object?> get props => [restartAt, gameOpen];
}

enum LoginStep { loginServer, gameServer }

final class SessionConnecting extends SessionStatus {
  final LoginStep step;

  const SessionConnecting(this.step);

  @override
  List<Object?> get props => [step];
}

final class SessionInGame extends SessionStatus {
  final DateTime since;
  final Lord? lord;
  final DateTime? lastHeartbeat;

  const SessionInGame({required this.since, this.lord, this.lastHeartbeat});

  SessionInGame withHeartbeat(DateTime at) =>
      SessionInGame(since: since, lord: lord, lastHeartbeat: at);

  @override
  List<Object?> get props => [since, lord, lastHeartbeat];
}

enum SessionEndReason {
  kickedElsewhere,
  reloginAsked,
  gameUpdated,
  maintenance,
  serverBusy, // full, unavailable or migrating
  accountBlocked, // locked or banned
  loginRefused,
  loginSilent,
  loginRejected, // number in SessionEnded.code
  serverClosed,
  noHeartbeatReply,
  cannotConnect,
  noNetwork,
  badSetup,
  protocol,
  unknown,
  clientChanged,
  gameOpenFailed,
}

final class SessionEnded extends SessionStatus {
  final SessionEndReason reason;
  final int? code;
  final String? detail;

  const SessionEnded(this.reason, {this.code, this.detail});

  @override
  List<Object?> get props => [reason, code, detail];
}

final class SessionWaiting extends SessionStatus {
  final SessionEnded ended;
  final DateTime retryAt;
  final int attempt;

  const SessionWaiting(
    this.ended, {
    required this.retryAt,
    required this.attempt,
  });

  @override
  List<Object?> get props => [ended, retryAt, attempt];
}

final class SessionAwaitingUpdate extends SessionStatus {
  final SessionEnded ended;

  const SessionAwaitingUpdate(this.ended);

  @override
  List<Object?> get props => [ended];
}

final class SessionAwaitingNetwork extends SessionStatus {
  final SessionEnded ended;

  const SessionAwaitingNetwork(this.ended);

  @override
  List<Object?> get props => [ended];
}

final class SessionOpeningGame extends SessionStatus {
  final SessionEnded ended;

  const SessionOpeningGame(this.ended);

  @override
  List<Object?> get props => [ended];
}
