import 'package:app/features/autopilot/domain/schedule_policy.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final on = const AccountSettings().withFlag(BoolSetting.scheduleOn, true);
  final since = DateTime(2026, 12, 3, 12);

  group('policy', () {
    test('Lịch Trình 1: 22:00 to 08:00 across midnight', () {
      bool off(int h, int m) =>
          SchedulePolicy.offline(on, DateTime(2026, 12, 3, h, m), since);
      expect(off(21, 59), isFalse);
      expect(off(22, 0), isTrue);
      expect(off(3, 0), isTrue);
      expect(off(8, 0), isFalse);
      expect(
        SchedulePolicy.offline(
          const AccountSettings(),
          DateTime(2026, 12, 3, 23),
          since,
        ),
        isFalse,
        reason: 'off unless asked',
      );
      final day = on
          .withNumber(IntSetting.scheduleOfflineFrom, 9 * 60)
          .withNumber(IntSetting.scheduleOfflineTo, 17 * 60);
      expect(
        SchedulePolicy.offline(day, DateTime(2026, 12, 3, 12), since),
        isTrue,
      );
      expect(
        SchedulePolicy.offline(day, DateTime(2026, 12, 3, 18), since),
        isFalse,
      );
    });

    test('random: the edges move by at most the minutes set', () {
      final random = on
          .withFlag(BoolSetting.scheduleRandom, true)
          .withNumber(IntSetting.scheduleRandomMinutes, 30);
      expect(
        SchedulePolicy.offline(random, DateTime(2026, 12, 3, 21, 59), since),
        isFalse,
      );
      expect(
        SchedulePolicy.offline(random, DateTime(2026, 12, 3, 22, 31), since),
        isTrue,
      );
    });

    test('Lịch Trình 2: 8 hours on, then 4 off', () {
      final cycle = on.withNumber(IntSetting.scheduleKind, 1);
      expect(
        SchedulePolicy.offline(
          cycle,
          since.add(const Duration(hours: 7)),
          since,
        ),
        isFalse,
      );
      expect(
        SchedulePolicy.offline(
          cycle,
          since.add(const Duration(hours: 9)),
          since,
        ),
        isTrue,
      );
      expect(
        SchedulePolicy.offline(
          cycle,
          since.add(const Duration(hours: 12)),
          since,
        ),
        isFalse,
      );
    });
  });
}
