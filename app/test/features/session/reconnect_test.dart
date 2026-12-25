import 'package:app/features/session/domain/entities/session_status.dart';
import 'package:app/features/session/domain/reconnect_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const settings = ReconnectSettings();
  final kickedAt = DateTime(2026, 12, 17, 13, 0, 25);
  final announcedEnd = DateTime(2026, 12, 17, 14, 40);

  Duration? wait(
    SessionEndReason reason, {
    int failures = 1,
    int relogins = 0,
    ReconnectSettings s = settings,
    DateTime? maintenanceEnd,
  }) => ReconnectPolicy.waitBefore(
    SessionEnded(reason),
    failures: failures,
    relogins: relogins,
    settings: s,
    now: kickedAt,
    maintenanceEnd: maintenanceEnd,
  );

  group('policy', () {
    test('kicked by another device: the other-login wait', () {
      expect(wait(SessionEndReason.kickedElsewhere), settings.afterOtherLogin);
    });

    test('code 8: at once twice, then like code 9', () {
      expect(
        wait(SessionEndReason.reloginAsked, relogins: 1),
        settings.relogin,
      );
      expect(
        wait(SessionEndReason.reloginAsked, relogins: 2),
        settings.relogin,
      );
      expect(
        wait(SessionEndReason.reloginAsked, relogins: 3),
        settings.afterOtherLogin,
      );
    });

    test('lost connection: doubles per failure, capped at 10 minutes', () {
      expect(wait(SessionEndReason.serverClosed), const Duration(seconds: 5));
      expect(
        wait(SessionEndReason.noHeartbeatReply, failures: 3),
        const Duration(seconds: 20),
      );
      expect(
        wait(SessionEndReason.cannotConnect, failures: 9),
        ReconnectPolicy.maxBackoff,
      );
    });

    test('a long maintenance: every 10 minutes, never gives up', () {
      expect(ReconnectPolicy.maxBackoff, const Duration(minutes: 10));
      expect(
        wait(SessionEndReason.cannotConnect, failures: 1000),
        ReconnectPolicy.maxBackoff,
      );
    });

    test('maintenance code, end unknown: like a lost connection', () {
      expect(wait(SessionEndReason.maintenance), settings.reconnect);
      expect(wait(SessionEndReason.serverBusy), settings.reconnect);
    });

    test('an announced maintenance: waits until a minute after it', () {
      const toEnd = Duration(hours: 1, minutes: 39, seconds: 35);
      for (final reason in [
        SessionEndReason.maintenance,
        SessionEndReason.loginRejected,
        SessionEndReason.cannotConnect,
      ]) {
        expect(
          wait(reason, maintenanceEnd: announcedEnd),
          toEnd + ReconnectPolicy.afterMaintenance,
          reason: '$reason',
        );
      }
    });

    test('a locked account: no retry, even in a maintenance', () {
      expect(
        wait(SessionEndReason.accountBlocked, maintenanceEnd: announcedEnd),
        isNull,
      );
    });

    test('a bad token, missing files: no retry', () {
      for (final reason in [
        SessionEndReason.loginRejected,
        SessionEndReason.loginRefused,
        SessionEndReason.badSetup,
        SessionEndReason.protocol,
      ]) {
        expect(wait(reason), isNull, reason: '$reason');
      }
    });

    group('opening the game', () {
      const on = ReconnectSettings(openGame: true);
      final now = DateTime(2026, 12, 15, 18);

      bool opens(
        SessionEndReason reason, {
        int failures = 1,
        DateTime? last,
        ReconnectSettings s = on,
        DateTime? maintenanceEnd,
      }) => ReconnectPolicy.opensGame(
        SessionEnded(reason),
        failures: failures,
        lastOpened: last,
        now: now,
        settings: s,
        maintenanceEnd: maintenanceEnd,
      );

      test('a new version or a refused token: yes', () {
        expect(opens(SessionEndReason.gameUpdated), isTrue);
        expect(opens(SessionEndReason.loginRejected), isTrue);
        expect(opens(SessionEndReason.serverClosed), isFalse);
      });

      test('never while a maintenance runs', () {
        final end = now.add(const Duration(hours: 1));
        expect(
          opens(SessionEndReason.loginRejected, maintenanceEnd: end),
          isFalse,
        );
        expect(opens(SessionEndReason.maintenance), isFalse);
      });

      test('silent logins: only the third in a row', () {
        expect(opens(SessionEndReason.loginSilent, failures: 2), isFalse);
        expect(opens(SessionEndReason.loginSilent, failures: 3), isTrue);
      });

      test('off by default, and not twice in 30 minutes', () {
        expect(
          opens(SessionEndReason.gameUpdated, s: const ReconnectSettings()),
          isFalse,
        );
        final recently = now.subtract(const Duration(minutes: 10));
        expect(opens(SessionEndReason.gameUpdated, last: recently), isFalse);
      });
    });

    test('switched off: never', () {
      expect(
        wait(
          SessionEndReason.serverClosed,
          s: const ReconnectSettings(enabled: false),
        ),
        isNull,
      );
    });
  });
}
