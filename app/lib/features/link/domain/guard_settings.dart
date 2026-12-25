import '../../settings/domain/entities/account_settings.dart';

abstract final class GuardSettings {
  static const kept = {
    BoolSetting.saveLogFile,
    BoolSetting.sendActions,
    BoolSetting.alwaysShield,
    BoolSetting.longerShield,
    BoolSetting.shieldOnRally,
    BoolSetting.shieldOnScout,
    BoolSetting.shieldOnAttack,
    BoolSetting.noShieldWithPrisoner,
    BoolSetting.alwaysAnti,
    BoolSetting.antiOnScout,
    BoolSetting.longerAnti,
    BoolSetting.recallOnAttack,
    BoolSetting.recallOnScout,
    BoolSetting.recallOnConflict,
    BoolSetting.shelterRecall,
    BoolSetting.shelterNoSiege,
    BoolSetting.spendGems,
    BoolSetting.gemShield,
    BoolSetting.gemWithdraw,
    BoolSetting.spendCoins,
    BoolSetting.coinShield,
    BoolSetting.coinWithdraw,
  };

  static AccountSettings of(AccountSettings windows, {required bool send}) {
    var guard = windows;
    for (final setting in BoolSetting.values) {
      if (!kept.contains(setting)) guard = guard.withFlag(setting, false);
    }
    return _onPhone(guard, windows, send: send);
  }

  static AccountSettings working(
    AccountSettings windows, {
    required bool send,
  }) {
    final heroes = windows.flag(BoolSetting.stageFight)
        ? windows
              .withFlag(BoolSetting.heroStages, false)
              .withFlag(BoolSetting.heroRankUp, false)
              .withFlag(BoolSetting.heroStarUp, false)
              .withFlag(BoolSetting.heroLevelUp, false)
        : windows;
    return _onPhone(
      heroes
          .withFlag(BoolSetting.stageFight, false)
          .withFlag(BoolSetting.openGameForLogin, false)
          .withFlag(BoolSetting.scheduleOn, false),
      windows,
      send: send,
    );
  }

  static AccountSettings _onPhone(
    AccountSettings guard,
    AccountSettings windows, {
    required bool send,
  }) {
    return guard
        .withFlag(BoolSetting.saveLogFile, true)
        .withFlag(BoolSetting.autoReconnect, true)
        .withFlag(
          BoolSetting.sendActions,
          send && windows.flag(BoolSetting.sendActions),
        )
        .withNumber(IntSetting.logKeepDays, 0)
        .withNumber(
          IntSetting.otherLoginSeconds,
          IntSetting.otherLoginSeconds.max,
        )
        .withNumber(IntSetting.restartAfterStopMinutes, 0);
  }
}
