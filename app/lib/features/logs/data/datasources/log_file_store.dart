import 'dart:developer' as developer;
import 'dart:io';

import 'package:intl/intl.dart';

import '../../domain/entities/log_entry.dart';
import '../../domain/repositories/log_store.dart';

class LogFileStore implements LogStore {
  static final _day = DateFormat('yyyy-MM-dd');
  static final _clock = DateFormat('HH:mm:ss');
  static const _levelNames = {
    LogLevel.info: 'Thông tin',
    LogLevel.warning: 'Cảnh báo',
    LogLevel.error: 'Lỗi',
  };

  final Directory folder;

  const LogFileStore(this.folder);

  File fileFor(int userId, DateTime day) => File(
    [
      folder.path,
      '$userId',
      '${_day.format(day)}.log',
    ].join(Platform.pathSeparator),
  );

  static final _levels = {
    for (final MapEntry(:key, :value) in _levelNames.entries) value: key,
  };
  static final _line = RegExp(r'^(\d\d):(\d\d):(\d\d) \[([^\]]+)\] (.*)$');

  static LogEntry? parse(DateTime day, String text) {
    final m = _line.firstMatch(text);
    if (m == null) return null;
    return LogEntry(
      DateTime(
        day.year,
        day.month,
        day.day,
        int.parse(m[1]!),
        int.parse(m[2]!),
        int.parse(m[3]!),
      ),
      _levels[m[4]] ?? LogLevel.info,
      m[5]!,
    );
  }

  static String line(LogEntry entry) =>
      '${_clock.format(entry.time)} [${_levelNames[entry.level]}] ${entry.text}';

  @override
  Future<void> append(int userId, LogEntry entry) async {
    try {
      final file = fileFor(userId, entry.time);
      await file.parent.create(recursive: true);
      await file.writeAsString(
        '${line(entry)}\n',
        mode: FileMode.append,
        flush: true,
      );
    } on FileSystemException catch (e) {
      developer.log('log not written', name: 'logs', error: e);
    }
  }

  @override
  Future<List<LogEntry>> read(int userId, DateTime day) async {
    try {
      final file = fileFor(userId, day);
      if (!file.existsSync()) return const [];
      return [for (final text in await file.readAsLines()) ?parse(day, text)];
    } on FileSystemException catch (e) {
      developer.log('log not read', name: 'logs', error: e);
      return const [];
    }
  }

  @override
  Future<DateTime?> dayBefore(int userId, DateTime day) async {
    try {
      final dir = fileFor(userId, day).parent;
      if (!dir.existsSync()) return null;
      final limit = '${_day.format(day)}.log';
      String? best;
      for (final file in dir.listSync().whereType<File>()) {
        final name = file.uri.pathSegments.last;
        if (!name.endsWith('.log') || name.compareTo(limit) >= 0) continue;
        if (best == null || name.compareTo(best) > 0) best = name;
      }
      return best == null ? null : _day.tryParse(best.replaceAll('.log', ''));
    } on FileSystemException catch (e) {
      developer.log('log days not listed', name: 'logs', error: e);
      return null;
    }
  }

  @override
  Future<void> merge(int userId, List<LogEntry> lines) async {
    final days = <String, List<LogEntry>>{};
    for (final entry in lines) {
      (days[_day.format(entry.time)] ??= []).add(entry);
    }
    for (final MapEntry(key: day, value: added) in days.entries) {
      final file = fileFor(userId, added.first.time);
      final old = file.existsSync()
          ? await file.readAsLines()
          : const <String>[];
      final known = old.toSet();
      final fresh = [
        for (final text in added.map(line))
          if (known.add(text)) text,
      ];
      if (fresh.isEmpty) continue;
      await file.parent.create(recursive: true);
      final draft = File('${file.path}.$day.new');
      await draft.writeAsString(
        '${_inOrder(old, fresh).join('\n')}\n',
        flush: true,
      );
      await draft.rename(file.path);
    }
  }

  // Both lists are in time order; "HH:mm:ss" sorts as text
  static List<String> _inOrder(List<String> old, List<String> fresh) {
    final out = <String>[];
    var next = 0;
    for (final text in old) {
      while (next < fresh.length && _before(fresh[next], text)) {
        out.add(fresh[next++]);
      }
      out.add(text);
    }
    return out..addAll(fresh.skip(next));
  }

  static bool _before(String a, String b) =>
      _line.hasMatch(b) && a.substring(0, 8).compareTo(b.substring(0, 8)) < 0;

  // yyyy-MM-dd.log names sort by date
  @override
  Future<void> prune(int userId, DateTime before) async {
    try {
      final dir = fileFor(userId, before).parent;
      if (!dir.existsSync()) return;
      final cutoff = '${_day.format(before)}.log';
      for (final file in dir.listSync().whereType<File>()) {
        final name = file.uri.pathSegments.last;
        if (name.endsWith('.log') && name.compareTo(cutoff) < 0) {
          await file.delete();
        }
      }
    } on FileSystemException catch (e) {
      developer.log('old logs not removed', name: 'logs', error: e);
    }
  }
}
