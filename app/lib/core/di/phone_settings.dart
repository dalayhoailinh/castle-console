import '../../features/autopilot/domain/schedule_policy.dart';
import '../../features/link/domain/guard_settings.dart';
import '../../features/settings/domain/entities/account_settings.dart';
import '../../features/settings/domain/repositories/settings_store.dart';
import '../../features/settings/domain/settings_changes.dart';

class PhoneSettings {
  final int userId;
  final SettingsStore store;
  bool _send;
  final DateTime Function() _clock;
  late final DateTime _since = _clock();
  AccountSettings windows;
  bool work = false;
  late AccountSettings _guard;
  late AccountSettings _working;

  set send(bool on) {
    if (on == _send) return;
    _send = on;
    _cut();
  }

  PhoneSettings(
    this.userId,
    this.store,
    this.windows, {
    required this._send,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    _cut();
  }

  void _cut() {
    _guard = GuardSettings.of(windows, send: _send);
    _working = GuardSettings.working(windows, send: _send);
  }

  AccountSettings get now =>
      work && !SchedulePolicy.offline(windows, _clock(), _since)
      ? _working
      : _guard;

  Future<void> edit(Map<String, Object?> changes) {
    windows = SettingsChanges.apply(windows, changes);
    _cut();
    return store.save(userId, windows);
  }
}
