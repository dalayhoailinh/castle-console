import 'package:app/features/link/domain/duty_rules.dart';
import 'package:app/features/link/domain/entities/link_report.dart';
import 'package:app/features/link/domain/guard_settings.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

final now = DateTime(2030, 1, 2, 12);

AccountReport windows(
  WindowsState state, {
  int minutes = 10,
  DateTime? restart,
}) => AccountReport(
  ref: '0001',
  name: 'Lord',
  state: state,
  since: now.subtract(Duration(minutes: minutes)),
  restartAt: restart,
);

bool wanted(
  AccountReport? last, {
  Knock knock = Knock.silent,
  int silent = 3,
  bool onDuty = false,
  DateTime? rest,
}) => DutyRules.wanted(
  knock: knock,
  silent: silent,
  last: last,
  onDuty: onDuty,
  restUntil: rest,
  now: now,
);

void main() {
  final playing = windows(WindowsState.inGame);

  test('the laptop gone: the third silent minute brings the phone in', () {
    expect(wanted(playing, silent: 1), isFalse);
    expect(wanted(playing, silent: 2), isFalse);
    expect(wanted(playing), isTrue);
    expect(wanted(null), isFalse, reason: 'never met');
  });

  test('a phone without network neither comes nor goes', () {
    expect(wanted(playing, knock: Knock.phoneOffline, silent: 0), isFalse);
    expect(
      wanted(playing, knock: Knock.phoneOffline, silent: 0, onDuty: true),
      isTrue,
    );
  });

  test('the laptop answers: back in game ends the shift', () {
    expect(wanted(playing, knock: Knock.answered, onDuty: true), isFalse);
    final away = windows(WindowsState.away, minutes: 4);
    expect(wanted(away, knock: Knock.answered), isTrue);
    final justNow = windows(WindowsState.away, minutes: 2);
    expect(wanted(justNow, knock: Knock.answered), isFalse);
    final idle = windows(WindowsState.idle);
    expect(wanted(idle, knock: Knock.answered, onDuty: true), isTrue);
    expect(wanted(idle, knock: Knock.answered), isFalse);
  });

  test('Stop is respected until its own restart time has passed', () {
    expect(wanted(windows(WindowsState.stopped)), isFalse);
    final later = windows(
      WindowsState.stopped,
      restart: now.add(const Duration(minutes: 5)),
    );
    expect(wanted(later), isFalse);
    final overdue = windows(
      WindowsState.stopped,
      restart: now.subtract(const Duration(minutes: 5)),
    );
    expect(wanted(overdue), isTrue);
    expect(wanted(overdue, knock: Knock.answered), isFalse);
  });

  test('someone plays on another device: half an hour of peace', () {
    expect(wanted(windows(WindowsState.elsewhere, minutes: 20)), isFalse);
    expect(wanted(windows(WindowsState.elsewhere, minutes: 31)), isTrue);
    expect(wanted(playing, rest: now.add(const Duration(minutes: 1))), isFalse);
  });

  test('guard settings: shield and recall as chosen, nothing else', () {
    var user = const AccountSettings();
    for (final s in BoolSetting.values) {
      user = user.withFlag(s, true);
    }
    user = user.withFlag(BoolSetting.shieldOnScout, false);
    final guard = GuardSettings.of(user, send: true);
    for (final s in BoolSetting.values) {
      final own =
          s == BoolSetting.autoReconnect ||
          GuardSettings.kept.contains(s) && s != BoolSetting.shieldOnScout;
      expect(guard.flag(s), own, reason: s.name);
    }
    final dry = GuardSettings.of(user, send: false);
    expect(dry.flag(BoolSetting.sendActions), isFalse);
    final off = user.withFlag(BoolSetting.sendActions, false);
    expect(
      GuardSettings.of(off, send: true).flag(BoolSetting.sendActions),
      isFalse,
      reason: 'the laptop only logs, so does the phone',
    );
    expect(guard.reconnect.afterOtherLogin, const Duration(days: 1));
  });
}
