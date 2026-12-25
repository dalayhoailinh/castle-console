import '../entities/log_page.dart';

abstract interface class LogSource {
  Future<LogPage> older(String ref, LogCursor? before);

  Future<LogPage> newer(String ref, LogCursor after);
}
