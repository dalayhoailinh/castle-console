import '../../logs/domain/entities/log_entry.dart';
import '../../logs/domain/repositories/log_store.dart';
import 'entities/log_page.dart';

class LogPager {
  static const pageSize = 100;

  final LogStore store;

  const LogPager(this.store);

  static DateTime dayOf(DateTime at) => DateTime(at.year, at.month, at.day);

  Future<LogPage> older(
    int userId,
    LogCursor? before, {
    required DateTime now,
    int size = pageSize,
  }) async {
    DateTime? day = before?.day ?? dayOf(now);
    var lines = await store.read(userId, day);
    final newer = before ?? LogCursor(day, lines.length);
    if (before != null && before.index < lines.length) {
      lines = lines.sublist(0, before.index);
    }
    final page = <LogEntry>[];
    LogCursor? older;
    while (day != null) {
      final missing = size - page.length;
      if (lines.length > missing) {
        final cut = lines.length - missing;
        page.insertAll(0, lines.sublist(cut));
        older = LogCursor(day, cut);
        break;
      }
      page.insertAll(0, lines);
      day = await store.dayBefore(userId, day);
      if (day == null) break;
      lines = await store.read(userId, day);
    }
    return LogPage(lines: page, older: older, newer: newer);
  }

  Future<LogPage> newer(
    int userId,
    LogCursor after, {
    required DateTime now,
  }) async {
    final today = dayOf(now);
    final lines = <LogEntry>[];
    var from = after.index;
    var last = after;
    for (
      var day = after.day;
      !day.isAfter(today);
      day = DateTime(day.year, day.month, day.day + 1)
    ) {
      final read = await store.read(userId, day);
      lines.addAll(read.skip(from));
      last = LogCursor(day, read.length);
      from = 0;
    }
    return LogPage(lines: lines, older: null, newer: last);
  }
}
