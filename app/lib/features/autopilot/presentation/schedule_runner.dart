import 'dart:async';

import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/entities/world.dart';
import '../../logs/domain/entities/log_entry.dart';
import '../../session/domain/entities/session_status.dart';
import '../../settings/domain/entities/account_settings.dart';
import '../domain/auto_planner.dart';
import '../domain/entities/intent.dart';
import '../domain/repositories/action_sender.dart';
import '../domain/schedule_policy.dart';

class ScheduleRunner {
  static const recallWait = Duration(seconds: 15);

  final AccountSettings Function() settings;
  final AccountState Function() numbers;
  final SessionStatus Function() status;
  final void Function() start;
  final Future<void> Function() stop;
  final bool Function() busy;
  final ActionSender sender;
  final void Function(LogLevel level, String text) log;
  final DateTime Function() _now;
  late final StreamSubscription<Object?> _clock;

  DateTime? _since;
  DateTime? _recalledAt;
  var _stoppedBySchedule = false;

  ScheduleRunner({
    required this.settings,
    required this.numbers,
    required this.status,
    required this.start,
    required this.stop,
    required this.sender,
    required this.log,
    required Stream<Object?> clock,
    this.busy = _idle,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    _clock = clock.listen((_) => tick());
  }

  static bool _idle() => false;

  bool get isOffline {
    final now = _now();
    return SchedulePolicy.offline(settings(), now, _since ?? now);
  }

  void tick() {
    final s = settings();
    final now = _now();
    if (!s.flag(BoolSetting.scheduleOn)) {
      _since = null;
      _stoppedBySchedule = false;
      return;
    }
    final since = _since ??= now;
    final offline = SchedulePolicy.offline(s, now, since);
    final current = status();
    if (offline && current is SessionInGame) {
      if (busy()) return;
      final recalled = _recalledAt;
      if (s.flag(BoolSetting.scheduleRecall) && recalled == null) {
        _recall(s.flag(BoolSetting.sendActions));
        _recalledAt = now;
        return;
      }
      if (recalled != null && now.difference(recalled) < recallWait) return;
      log(LogLevel.info, 'Hẹn giờ: tới giờ ngoại tuyến, dừng phiên');
      _recalledAt = null;
      _stoppedBySchedule = true;
      unawaited(stop());
    } else if (!offline && _stoppedBySchedule && current is SessionStopped) {
      log(LogLevel.info, 'Hẹn giờ: hết giờ ngoại tuyến, khởi động lại');
      _stoppedBySchedule = false;
      start();
    }
  }

  void _recall(bool sending) {
    final state = numbers();
    var items = state.bag?[AutoPlanner.withdrawItem] ?? 0;
    for (final march in state.map.marches ?? const <March>[]) {
      final withItem = march.kind == March.gatherMarching;
      if (!march.recallable && !withItem) continue;
      if (withItem && items <= 0) {
        log(
          LogLevel.warning,
          'Hẹn giờ: đạo quân ô ${march.slot} đang đi, túi hết Rút quân: không rút được',
        );
        continue;
      }
      final text = withItem
          ? 'Hẹn giờ: dùng Rút quân cho đạo quân ô ${march.slot} (đang đi) trước khi ngoại tuyến'
          : 'Hẹn giờ: rút đạo quân ô ${march.slot} trước khi ngoại tuyến';
      if (!sending) {
        log(LogLevel.info, '[Thử, chưa gửi] $text');
        continue;
      }
      final sent = sender.send(
        withItem
            ? WithdrawAction(march.slot)
            : RecallAction(march.slot, camping: march.kind == March.camping),
      );
      if (sent && withItem) items--;
      log(
        sent ? LogLevel.info : LogLevel.warning,
        sent ? 'Đã gửi: $text' : text,
      );
    }
  }

  Future<void> close() => _clock.cancel();
}
