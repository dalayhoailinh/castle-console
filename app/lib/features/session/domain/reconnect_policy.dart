import 'entities/session_status.dart';

class ReconnectSettings {
  final bool enabled;
  final bool openGame;
  final Duration reconnect;
  final Duration afterOtherLogin;
  final Duration restartAfterStop;
  final Duration relogin; // the game logs in again at once

  const ReconnectSettings({
    this.enabled = true,
    this.openGame = false,
    this.reconnect = const Duration(seconds: 5),
    this.afterOtherLogin = const Duration(seconds: 30),
    this.restartAfterStop = Duration.zero,
    this.relogin = const Duration(seconds: 1),
  });
}

abstract final class ReconnectPolicy {
  static const maxQuickRelogins = 2;
  static const maxBackoff = Duration(minutes: 10);
  static const updateCheck = Duration(minutes: 1);

  static const networkCheck = Duration(seconds: 10);
  static const stopCheck = Duration(minutes: 1);
  static const openedForThisAccountWithin = Duration(minutes: 5);

  static const openGameCooldown = Duration(minutes: 30);
  static const silentLoginsBeforeGame = 3;
  static const afterMaintenance = Duration(minutes: 1);

  static bool opensGame(
    SessionEnded ended, {
    required int failures,
    required DateTime? lastOpened,
    required DateTime now,
    required ReconnectSettings settings,
    DateTime? maintenanceEnd,
  }) {
    if (!settings.enabled || !settings.openGame) return false;
    if (maintenanceEnd != null && now.isBefore(maintenanceEnd)) return false;
    if (lastOpened != null && now.difference(lastOpened) < openGameCooldown) {
      return false;
    }
    return switch (ended.reason) {
      SessionEndReason.gameUpdated || SessionEndReason.loginRejected => true,
      SessionEndReason.loginSilent => failures >= silentLoginsBeforeGame,
      _ => false,
    };
  }

  static bool awaitsUpdate(SessionEnded ended, ReconnectSettings settings) =>
      settings.enabled && ended.reason == SessionEndReason.gameUpdated;

  static bool awaitsNetwork(SessionEnded ended, ReconnectSettings settings) =>
      settings.enabled && ended.reason == SessionEndReason.noNetwork;

  // failures, relogins in a row incl. this; null = stop
  static Duration? waitBefore(
    SessionEnded ended, {
    required int failures,
    required int relogins,
    required ReconnectSettings settings,
    required DateTime now,
    DateTime? maintenanceEnd,
  }) {
    if (!settings.enabled) return null;
    final blocked = ended.reason == SessionEndReason.accountBlocked;
    if (!blocked && maintenanceEnd != null && now.isBefore(maintenanceEnd)) {
      return maintenanceEnd.difference(now) + afterMaintenance;
    }
    switch (ended.reason) {
      case SessionEndReason.reloginAsked when relogins <= maxQuickRelogins:
        return settings.relogin;
      case SessionEndReason.reloginAsked || SessionEndReason.kickedElsewhere:
        return settings.afterOtherLogin;
      case SessionEndReason.maintenance ||
          SessionEndReason.serverBusy ||
          SessionEndReason.serverClosed ||
          SessionEndReason.noHeartbeatReply ||
          SessionEndReason.cannotConnect ||
          SessionEndReason.noNetwork ||
          SessionEndReason.loginSilent ||
          SessionEndReason.unknown:
        return _backoff(settings.reconnect, failures);
      case SessionEndReason.gameUpdated ||
          SessionEndReason.loginRefused ||
          SessionEndReason.loginRejected ||
          SessionEndReason.accountBlocked ||
          SessionEndReason.badSetup ||
          SessionEndReason.protocol ||
          SessionEndReason.clientChanged ||
          SessionEndReason.gameOpenFailed:
        return null;
    }
  }

  static Duration _backoff(Duration first, int failures) {
    final doubled = first * (1 << (failures - 1).clamp(0, 16));
    return doubled > maxBackoff ? maxBackoff : doubled;
  }
}
