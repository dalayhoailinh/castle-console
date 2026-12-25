import 'entities/link_report.dart';

enum Knock { answered, silent, phoneOffline }

abstract final class DutyRules {
  static const grace = Duration(minutes: 3);
  static const silentKnocksInARow = 3;
  static const refusedLoginRest = Duration(minutes: 30);
  static const dailyWorkAfter = Duration(minutes: 30);

  static bool wanted({
    required Knock knock,
    required int silent,
    required AccountReport? last,
    required bool onDuty,
    required DateTime? restUntil,
    required DateTime now,
  }) {
    if (last == null) return false;
    if (restUntil != null && now.isBefore(restUntil)) return false;
    return switch (knock) {
      Knock.phoneOffline => onDuty,
      Knock.answered => _answered(last, onDuty, now),
      Knock.silent when silent < silentKnocksInARow => onDuty,
      Knock.silent => _gone(last, now),
    };
  }

  static bool works({
    required Knock knock,
    required AccountReport? last,
    required DateTime? answeredAt,
    required DateTime now,
  }) {
    final gone = switch (knock) {
      Knock.answered when last?.state == WindowsState.away => last?.since,
      Knock.answered => null,
      _ => answeredAt,
    };
    return gone != null && !now.isBefore(gone.add(dailyWorkAfter));
  }

  static bool _answered(AccountReport last, bool onDuty, DateTime now) =>
      switch (last.state) {
        WindowsState.inGame ||
        WindowsState.elsewhere ||
        WindowsState.trouble ||
        WindowsState.stopped => false,
        WindowsState.away => !now.isBefore(last.since.add(grace)),
        WindowsState.idle => onDuty,
      };

  static bool _gone(AccountReport last, DateTime now) => switch (last.state) {
    WindowsState.inGame || WindowsState.away || WindowsState.trouble => true,
    WindowsState.elsewhere => !now.isBefore(last.since.add(last.yields)),
    WindowsState.stopped => _overdue(last, now),
    WindowsState.idle => false,
  };

  static bool _overdue(AccountReport last, DateTime now) {
    final due = last.restartAt;
    return due != null && !now.isBefore(due.add(grace));
  }
}
