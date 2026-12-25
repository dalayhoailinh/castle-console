import '../../account_state/domain/entities/social.dart';

class Maintenance {
  final DateTime start;
  final DateTime end;

  const Maintenance(this.start, this.end);
}

abstract final class MaintenanceNotice {
  // Longest seen: 1 h 50
  static const unknownLength = Duration(hours: 2);

  static final _title = RegExp(
    'bảo trì|cập nhật|maintenance|restart|update',
    caseSensitive: false,
  );
  static final _cancelled = RegExp('hủy|cancel', caseSensitive: false);
  // [12/15/2026 04:30 (GMT-5)], end time optional
  static final _window = RegExp(
    r'\[(\d{1,2})/(\d{1,2})/(\d{4}) (\d{1,2}):(\d{2})'
    r'(?:\s*-\s*(?:(\d{1,2})/(\d{1,2})/(\d{4}) )?(\d{1,2}):(\d{2}))?'
    r'\s*\(GMT([+-]\d{1,2})\)\]',
  );
  static final _length = RegExp(
    r'(\d+)\s*(phút|minutes?|giờ|hours?)',
    caseSensitive: false,
  );

  static Maintenance? next(
    List<MailSummary> mails,
    DateTime now, {
    List<String> announcements = const [],
  }) {
    final planned = <Maintenance>[];
    final cancelled = <DateTime>{};
    void add(String heading, String text) {
      final window = parse(text);
      if (window == null) return;
      if (_cancelled.hasMatch(heading)) {
        cancelled.add(window.start);
      } else {
        planned.add(window);
      }
    }

    for (final mail in mails) {
      if (mail.sender.isNotEmpty || !_title.hasMatch(mail.title)) continue;
      add(mail.title, mail.content);
    }
    for (final text in announcements) {
      add(text, text);
    }
    final ahead = [
      for (final m in planned)
        if (m.end.isAfter(now) && !cancelled.contains(m.start)) m,
    ]..sort((a, b) => a.start.compareTo(b.start));
    return ahead.firstOrNull;
  }

  static DateTime? ongoingEnd(SocialState social, DateTime now) {
    final window = next(
      social.received,
      now,
      announcements: social.announcements,
    );
    if (window == null || now.isBefore(window.start)) return null;
    return window.end;
  }

  static Maintenance? parse(String text) {
    final match = _window.firstMatch(text);
    if (match == null) return null;
    int at(int group) => int.parse(match.group(group)!);
    final offset = Duration(hours: at(11));
    final start = DateTime.utc(
      at(3),
      at(1),
      at(2),
      at(4),
      at(5),
    ).subtract(offset);
    if (match.group(9) != null) {
      final sameDay = match.group(6) == null;
      final end = DateTime.utc(
        sameDay ? at(3) : at(8),
        sameDay ? at(1) : at(6),
        sameDay ? at(2) : at(7),
        at(9),
        at(10),
      ).subtract(offset);
      return Maintenance(start, end);
    }
    return Maintenance(start, start.add(_lengthAfter(text, match.end)));
  }

  static Duration _lengthAfter(String text, int from) {
    final match = _length.firstMatch(text.substring(from));
    if (match == null) return unknownLength;
    final amount = int.parse(match.group(1)!);
    final unit = match.group(2)!.toLowerCase();
    final inHours = unit.startsWith('giờ') || unit.startsWith('hour');
    return inHours ? Duration(hours: amount) : Duration(minutes: amount);
  }
}
