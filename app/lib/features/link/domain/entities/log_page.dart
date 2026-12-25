import 'package:equatable/equatable.dart';

import '../../../logs/domain/entities/log_entry.dart';

class LogCursor extends Equatable {
  final DateTime day;
  final int index;

  const LogCursor(this.day, this.index);

  @override
  List<Object?> get props => [day, index];
}

class LogPage extends Equatable {
  final List<LogEntry> lines;
  final LogCursor? older; // null = nothing before
  final LogCursor newer;

  const LogPage({
    required this.lines,
    required this.older,
    required this.newer,
  });

  @override
  List<Object?> get props => [lines, older, newer];
}
