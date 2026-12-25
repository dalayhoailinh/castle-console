import '../entities/log_entry.dart';

abstract interface class LogStore {
  Future<void> append(int userId, LogEntry entry);

  // Files of days before `before` go; never throws
  Future<void> prune(int userId, DateTime before);

  Future<List<LogEntry>> read(int userId, DateTime day);

  // The latest day with lines before `day`, null = none
  Future<DateTime?> dayBefore(int userId, DateTime day);

  Future<void> merge(int userId, List<LogEntry> lines);
}
