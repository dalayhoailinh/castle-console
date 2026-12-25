import 'dart:math';

import '../../settings/domain/entities/account_settings.dart';

abstract final class SchedulePolicy {
  static const minutesPerDay = 24 * 60;

  static bool offline(AccountSettings s, DateTime now, DateTime since) {
    if (!s.flag(BoolSetting.scheduleOn)) return false;
    final random = s.flag(BoolSetting.scheduleRandom)
        ? s.number(IntSetting.scheduleRandomMinutes)
        : 0;
    if (s.number(IntSetting.scheduleKind) == 1) {
      final on = s.number(IntSetting.scheduleOnlineMinutes);
      final off = s.number(IntSetting.scheduleOfflineMinutes);
      if (on + off <= 0) return false;
      final at = now.difference(since).inMinutes % (on + off);
      return at >= min(on + _jitter(since.day, 0, random), on + off - 1);
    }
    final day = DateTime(now.year, now.month, now.day);
    final minute = now.hour * 60 + now.minute;
    final from =
        (s.number(IntSetting.scheduleOfflineFrom) +
            _jitter(day.day, 1, random)) %
        minutesPerDay;
    final to =
        (s.number(IntSetting.scheduleOfflineTo) + _jitter(day.day, 2, random)) %
        minutesPerDay;
    if (from == to) return false;
    return from < to
        ? minute >= from && minute < to
        : minute >= from || minute < to;
  }

  // Fixed for the day: 0..random minutes
  static int _jitter(int day, int edge, int random) =>
      random <= 0 ? 0 : (day * 7919 + edge * 104729) % (random + 1);
}
