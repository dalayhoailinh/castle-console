import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/session_status.dart';
import '../../domain/reconnect_policy.dart';
import '../../domain/repositories/game_opener.dart';
import '../../domain/repositories/session_repository.dart';
import '../session_texts.dart';

class SessionCubit extends Cubit<SessionStatus> {
  final int userId;
  final SessionRepository _repository;
  final GameOpener? opener;
  final ReconnectSettings Function() _settings;
  final DateTime Function() _now;
  final DateTime? Function(DateTime now) _maintenanceEnd;
  final bool Function() _mayRestart;
  final Duration updateCheck;
  final Duration networkCheck;
  final Duration stopCheck;
  StreamSubscription<SessionStatus>? _subscription;
  Timer? _retry;
  var _checking = false;
  var _gameSeenSinceStop = false;
  var _relogging = false;
  var _reachedGame = false;
  var _failures = 0;
  var _relogins = 0;
  var _attempt = 0;
  DateTime? _gameOpenedAt;
  DateTime? _knownMaintenanceEnd;

  SessionCubit(
    this.userId,
    this._repository, {
    this.opener,
    ReconnectSettings Function()? settings,
    DateTime Function()? now,
    DateTime? Function(DateTime now)? maintenanceEnd,
    bool Function()? mayRestart,
    this.updateCheck = ReconnectPolicy.updateCheck,
    this.networkCheck = ReconnectPolicy.networkCheck,
    this.stopCheck = ReconnectPolicy.stopCheck,
  }) : _settings = settings ?? (() => const ReconnectSettings()),
       _now = now ?? DateTime.now,
       _maintenanceEnd = maintenanceEnd ?? ((_) => null),
       _mayRestart = mayRestart ?? (() => true),
       super(const SessionStopped());

  SessionInGame? _lastInGame;

  SessionInGame? get lastInGame => _lastInGame;

  void start() {
    if (state.isRunning) return;
    _failures = 0;
    _relogins = 0;
    _attempt = 0;
    _connect();
  }

  void _connect() {
    _retry?.cancel();
    _retry = null;
    _reachedGame = false;
    _subscription = _repository
        .connect(userId)
        .listen(_onStatus, onDone: () => _subscription = null);
  }

  void _onStatus(SessionStatus status) {
    if (status is SessionInGame) _lastInGame = status;
    if (status is SessionInGame && !_reachedGame) {
      _reachedGame = true;
      _failures = 0;
      _attempt = 0;
    }
    emit(status);
    if (status is SessionEnded) _afterEnd(status);
  }

  void _afterEnd(SessionEnded ended) {
    final opener = this.opener;
    final failures = _reachedGame ? 1 : _failures + 1;
    final now = _now();
    final opens = ReconnectPolicy.opensGame(
      ended,
      failures: failures,
      lastOpened: _gameOpenedAt,
      now: now,
      settings: _settings(),
      maintenanceEnd: _maintenanceUntil(now),
    );
    if (opener != null && opens) {
      unawaited(_openGame(opener, ended));
    } else {
      _retryWithoutGame(ended);
    }
  }

  DateTime? _maintenanceUntil(DateTime now) {
    final end = _maintenanceEnd(now) ?? _knownMaintenanceEnd;
    _knownMaintenanceEnd = end != null && now.isBefore(end) ? end : null;
    return _knownMaintenanceEnd;
  }

  Future<void> _openGame(GameOpener opener, SessionEnded ended) async {
    _gameOpenedAt = _now();
    emit(SessionOpeningGame(ended));
    final result = await opener.openFor(userId);
    if (isClosed || state is! SessionOpeningGame) return;
    switch (result) {
      case GameOpenResult.done:
        _failures = 0;
        _connect();
      case GameOpenResult.bigUpdate:
        emit(const SessionEnded(SessionEndReason.clientChanged));
      case _:
        emit(
          SessionEnded(
            SessionEndReason.gameOpenFailed,
            detail: SessionTexts.gameOpen(result),
          ),
        );
        _retryWithoutGame(ended);
    }
  }

  void _retryWithoutGame(SessionEnded ended) {
    if (ReconnectPolicy.awaitsUpdate(ended, _settings())) {
      unawaited(_awaitUpdate(ended));
    } else if (ReconnectPolicy.awaitsNetwork(ended, _settings())) {
      emit(SessionAwaitingNetwork(ended));
      _retry = Timer.periodic(networkCheck, (_) => unawaited(_checkNetwork()));
    } else {
      _scheduleRetry(ended);
    }
  }

  Future<void> _awaitUpdate(SessionEnded ended) async {
    final stale = await _repository.loginPatch(userId);
    if (isClosed || state is! SessionEnded) return;
    emit(SessionAwaitingUpdate(ended));
    _retry = Timer.periodic(updateCheck, (_) => unawaited(_checkUpdate(stale)));
  }

  Future<void> _checkUpdate(int? stale) async {
    final patch = await _repository.loginPatch(userId);
    final gameOpen = await _repository.isGameOpen();
    if (isClosed || state is! SessionAwaitingUpdate) return;
    if (gameOpen || patch == null) return;
    if (stale != null && patch <= stale) return;
    _retry?.cancel();
    _connect();
  }

  Future<void> _checkNetwork() async {
    final back = await _ask(() => _repository.hasNetwork(userId));
    if (back != true || state is! SessionAwaitingNetwork) return;
    _failures = 0;
    _connect();
  }

  Future<bool?> _ask(Future<bool> Function() question) async {
    if (_checking) return null;
    _checking = true;
    try {
      final answer = await question();
      return isClosed ? null : answer;
    } on Exception {
      return null;
    } finally {
      _checking = false;
    }
  }

  Future<void> pause() async {
    await stop();
    if (isClosed || state is! SessionStopped) return;
    _retry?.cancel();
    final after = _settings().restartAfterStop;
    if (after <= Duration.zero) return;
    final stoppedAt = _now();
    _gameSeenSinceStop = false;
    emit(SessionStopped(restartAt: stoppedAt.add(after)));
    _retry = Timer.periodic(
      stopCheck,
      (_) => unawaited(_checkStopped(stoppedAt)),
    );
  }

  Future<void> _checkStopped(DateTime stoppedAt) async {
    final open = await _ask(_repository.isGameOpen);
    if (open == null) return;
    if (state case SessionStopped(restartAt: _?)) {
      final after = _settings().restartAfterStop;
      if (after <= Duration.zero) return stop();
      final now = _now();
      final restartAt = stoppedAt.add(after);
      final soon =
          now.difference(stoppedAt) <=
          ReconnectPolicy.openedForThisAccountWithin;
      if (open && soon) _gameSeenSinceStop = true;
      final due = (_gameSeenSinceStop && !open) || !now.isBefore(restartAt);
      if (!open && due && _mayRestart()) return start();
      emit(SessionStopped(restartAt: restartAt, gameOpen: open));
    }
  }

  void _scheduleRetry(SessionEnded ended) {
    if (!_reachedGame) _failures++;
    _relogins = ended.reason == SessionEndReason.reloginAsked
        ? _relogins + 1
        : 0;
    final now = _now();
    final wait = ReconnectPolicy.waitBefore(
      ended,
      failures: _failures.clamp(1, 1 << 20),
      relogins: _relogins,
      settings: _settings(),
      now: now,
      maintenanceEnd: _maintenanceUntil(now),
    );
    if (wait == null || isClosed) return;
    _attempt++;
    emit(SessionWaiting(ended, retryAt: now.add(wait), attempt: _attempt));
    _retry = Timer(wait, () {
      if (!isClosed && state is SessionWaiting) _connect();
    });
  }

  Future<void> relogin() async {
    if (state is! SessionInGame) return;
    _relogging = true;
    final old = _subscription;
    _subscription = null;
    final closed = old?.cancel();
    emit(const SessionConnecting(LoginStep.loginServer));
    await closed;
    if (isClosed || !_relogging) return;
    _relogging = false;
    _connect();
  }

  Future<void> stop() async {
    _relogging = false;
    _retry?.cancel();
    _retry = null;
    final running = _subscription;
    _subscription = null;
    await running?.cancel();
    emit(const SessionStopped());
  }

  @override
  Future<void> close() async {
    _relogging = false;
    _retry?.cancel();
    await _subscription?.cancel();
    return super.close();
  }
}
