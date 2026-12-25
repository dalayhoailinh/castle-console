import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../account_state/domain/entities/account_state.dart';
import '../../../account_state/domain/entities/lord_fate.dart';
import '../../domain/alert_rules.dart';
import '../../domain/entities/alert.dart';

class AlertsState extends Equatable {
  final List<Alert> active;
  final List<Alert> history;

  const AlertsState({this.active = const [], this.history = const []});

  @override
  List<Object?> get props => [active, history];
}

class AlertCubit extends Cubit<AlertsState> {
  static const _historyKept = 100;

  final void Function(Alert alert) onRaised;
  final Duration Function() warnBefore;
  final DateTime Function() _now;
  late final StreamSubscription<AccountState> _numbers;
  late final StreamSubscription<Object?> _clock;
  AccountState _last;
  var _tracked = <String, DateTime>{};
  final _warned = <String>{};
  final _raisedKeys = <String>{};

  AlertCubit({
    required Stream<AccountState> numbers,
    required AccountState current,
    required this.onRaised,
    Duration Function()? warnBefore,
    required Stream<Object?> clock,
    DateTime Function()? now,
  }) : warnBefore = warnBefore ?? (() => const Duration(minutes: 10)),
       _now = now ?? DateTime.now,
       _last = current,
       super(const AlertsState()) {
    _numbers = numbers.listen(_onNumbers);
    _clock = clock.listen((_) => check());
  }

  void _onNumbers(AccountState next) {
    final now = _now();
    _raise(AlertRules.onChange(_last, next, now));
    _last = next;
    check();
  }

  void check() {
    if (isClosed) return;
    final now = _now();
    final running = AlertRules.shields(_last, now);
    final raised = AlertRules.onClock(
      tracked: _tracked,
      running: running,
      warned: _warned,
      now: now,
      warnBefore: warnBefore(),
    );
    for (final alert in raised) {
      if (alert.kind == AlertKind.shieldEnding) {
        _warned.add(alert.key.substring('shield-ending:'.length));
      }
    }
    _tracked = running;
    _raise(raised);
    _refresh(now);
  }

  void _raise(List<Alert> alerts) {
    final fresh = [
      for (final alert in alerts)
        if (_raisedKeys.add(alert.key)) alert,
    ];
    if (fresh.isEmpty) return;
    final history = [...fresh.reversed, ...state.history];
    emit(
      AlertsState(
        active: state.active,
        history: history.length > _historyKept
            ? history.sublist(0, _historyKept)
            : history,
      ),
    );
    fresh.forEach(onRaised);
  }

  void _refresh(DateTime now) {
    final lines = {
      for (final l in _last.map.watchLines) AlertRules.lineKey(l.lineId),
    };
    final shielded = AlertRules.shields(_last, now).isNotEmpty;
    final lord = _last.map.lord;
    final active = [
      for (final alert in state.history)
        if (_isCurrent(alert, now, lines, shielded, lord)) alert,
    ];
    if (active.length != state.active.length ||
        !active.every(state.active.contains)) {
      emit(AlertsState(active: active, history: state.history));
    }
  }

  static bool _isCurrent(
    Alert alert,
    DateTime now,
    Set<String> lines,
    bool shielded,
    LordFate lord,
  ) {
    final until = alert.until;
    if (until != null && !until.isAfter(now)) return false;
    return switch (alert.kind) {
      AlertKind.scoutComing ||
      AlertKind.attackComing ||
      AlertKind.rallyComing => lines.contains(alert.key),
      AlertKind.shieldGone => !shielded,
      AlertKind.lordCaptured => lord is LordCaptive,
      AlertKind.lordExecuted => lord is LordDead,
      AlertKind.attacked || AlertKind.shieldEnding => true,
    };
  }

  @override
  Future<void> close() async {
    await _clock.cancel();
    await _numbers.cancel();
    return super.close();
  }
}
