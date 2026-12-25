import 'package:app/features/account_state/domain/entities/social.dart';
import 'package:app/features/autopilot/domain/maintenance_notice.dart';
import 'package:flutter_test/flutter_test.dart';

MailSummary _mail(String title, String content, {String sender = ''}) =>
    MailSummary(
      id: 1,
      at: DateTime.utc(2026, 12, 15),
      sender: sender,
      title: title,
      content: content,
    );

void main() {
  const restartVi =
      'Chào các Chúa Tể! Chúng tôi sẽ khởi động lại máy chủ Castle Console vào '
      '[12/15/2026 04:30 (GMT-5)]. Dự kiến thời gian 5 phút. 200 Ngọc Liên '
      'Kết sẽ được chuyển vào tài khoản của bạn khi chúng tôi hoàn tất!';
  const restartEn =
      "Hey, Lords and Ladies! We'll be restarting the Castle Console server on "
      '[12/15/2026 04:30 (GMT-5)]. This will take approximately 5 minutes.';
  const range =
      'Họ sẽ bắt đầu công việc vào [07/30/2026 01:00 - 07/30/2026 02:40(GMT-5)] '
      '(có thể sẽ có trì hoãn). Tăng Tốc (60 phút) x6';

  group('parse', () {
    test('a restart: start in GMT-5, length from the text', () {
      final m = MaintenanceNotice.parse(restartVi)!;
      expect(m.start, DateTime.utc(2026, 12, 15, 9, 30));
      expect(m.end, DateTime.utc(2026, 12, 15, 9, 35));
      expect(MaintenanceNotice.parse(restartEn)!.end, m.end);
    });

    test('a range: both ends, the item minutes ignored', () {
      final m = MaintenanceNotice.parse(range)!;
      expect(m.start, DateTime.utc(2026, 7, 30, 6));
      expect(m.end, DateTime.utc(2026, 7, 30, 7, 40));
    });

    test('an end time without its date: the same day', () {
      final m = MaintenanceNotice.parse(
        'Bảo trì lúc [07/02/2026 08:00-09:10 (GMT-5)] đã bị hủy.',
      )!;
      expect(m.end, DateTime.utc(2026, 7, 2, 14, 10));
    });

    test('a date with no time is not a window', () {
      expect(
        MaintenanceNotice.parse('bảo trì khẩn cấp vào ngày [8/3/2026]'),
        isNull,
      );
    });
  });

  group('next', () {
    final before = DateTime.utc(2026, 12, 15, 9, 16);

    test('a system mail announcing a restart', () {
      final m = MaintenanceNotice.next([
        _mail('Thông báo bảo trì', restartVi),
      ], before);
      expect(m?.start, DateTime.utc(2026, 12, 15, 9, 30));
    });

    test('over, from a player, or an event title: none', () {
      expect(
        MaintenanceNotice.next([
          _mail('Thông báo bảo trì', restartVi),
        ], DateTime.utc(2026, 12, 15, 9, 40)),
        isNull,
      );
      expect(
        MaintenanceNotice.next([
          _mail('Thông báo bảo trì', restartVi, sender: 'Rival'),
        ], before),
        isNull,
      );
      expect(
        MaintenanceNotice.next([_mail('Diamond Shop Pass', restartEn)], before),
        isNull,
      );
    });

    test('a cancel mail for the same start removes it', () {
      final at = DateTime.utc(2026, 7, 2, 12);
      expect(
        MaintenanceNotice.next([
          _mail(
            'Lịch Bảo Trì Đã Hủy',
            'Bảo trì lúc [07/02/2026 08:00-09:10 (GMT-5)] đã bị hủy.',
          ),
          _mail(
            'Thông báo bảo trì',
            'vào [07/02/2026 08:00 - 07/02/2026 09:10(GMT-5)]',
          ),
        ], at),
        isNull,
      );
    });
  });
}
