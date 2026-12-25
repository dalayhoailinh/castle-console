import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../account_state/domain/entities/account_change.dart';
import '../../../settings/domain/entities/account_settings.dart';
import '../../../session/domain/entities/session_status.dart';
import '../../domain/entities/log_entry.dart';
import '../../domain/repositories/log_store.dart';
import '../game_event_lines.dart';
import '../session_log_lines.dart';

class LogCubit extends Cubit<List<LogEntry>> {
  static const maxShown = 1000;
  static const _freshReport = Duration(minutes: 5);

  final int userId;
  final LogStore store;
  final GameTables tables;
  final AccountSettings Function() settings;
  final DateTime Function() _now;
  late final StreamSubscription<SessionStatus> _subscription;
  StreamSubscription<AccountChange>? _changes;
  SessionStatus _last;
  final _reportsSeen = <int>{};
  Future<void> _writing = Future.value();
  DateTime? _oldestDay;
  var _olderShown = 0;
  var _loading = false;
  var _hasOlder = true;

  LogCubit({
    required this.userId,
    required Stream<SessionStatus> sessions,
    required SessionStatus current,
    required this.store,
    Stream<AccountChange>? changes,
    this.tables = const GameTables(),
    AccountSettings Function()? settings,
    DateTime Function()? now,
  }) : settings = settings ?? (() => const AccountSettings()),
       _now = now ?? DateTime.now,
       _last = current,
       super(const []) {
    _subscription = sessions.listen(_onStatus);
    _changes = changes?.listen(_onChange);
    _prune();
    _writing = _writing.then((_) => _readDay(_today()));
  }

  bool get hasOlder => _hasOlder;

  bool get loading => _loading;

  DateTime _today() {
    final now = _now();
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> loadOlder() async {
    if (_loading || !_hasOlder || isClosed) return;
    _loading = true;
    final day = await store.dayBefore(userId, _oldestDay ?? _today());
    if (day == null) {
      _hasOlder = false;
      _loading = false;
      if (!isClosed) emit([...state]);
      return;
    }
    await _readDay(day);
    _loading = false;
  }

  Future<void> _readDay(DateTime day) async {
    final lines = await store.read(userId, day);
    _oldestDay = day;
    if (isClosed) return;
    _olderShown += lines.length;
    emit([...lines, ...state]);
  }

  void _prune() {
    final days = settings().number(IntSetting.logKeepDays);
    if (days == 0) return;
    final today = _now();
    final before = DateTime(today.year, today.month, today.day - days);
    _writing = _writing.then((_) => store.prune(userId, before));
  }

  void note(LogLevel level, String text) => _add(LogEntry(_now(), level, text));

  Future<void> adopt(List<LogEntry> lines) async {
    final saved = _writing.then((_) => store.merge(userId, lines));
    _writing = saved.then((_) {}, onError: (Object _) {});
    await saved;
    final from = _oldestDay;
    if (isClosed || from == null) return;
    String key(LogEntry e) =>
        '${e.time.millisecondsSinceEpoch ~/ 1000} ${e.text}';
    final known = {for (final e in state) key(e)};
    final fresh = [
      for (final e in lines)
        if (!e.time.isBefore(from) && known.add(key(e))) e,
    ];
    if (fresh.isEmpty) return;
    _olderShown += fresh.length;
    final shown = [...state, ...fresh];
    mergeSort(shown, compare: (a, b) => a.time.compareTo(b.time));
    emit(shown);
  }

  void _onStatus(SessionStatus status) {
    final entry = describeChange(_last, status, _now());
    _last = status;
    if (entry != null) _add(entry);
  }

  void _onChange(AccountChange change) {
    final now = _now();
    if (change case ReportReceived(:final report)) {
      if (!_reportsSeen.add(report.id)) return;
      if (now.difference(report.at) > _freshReport) return;
    }
    if (describeGameEvent(change, tables) case final text?) {
      _add(LogEntry(now, LogLevel.info, text));
    }
  }

  void _add(LogEntry entry) {
    if (isClosed) return;
    final s = settings();
    if (s.flag(BoolSetting.saveLogFile)) {
      if (state.isNotEmpty && state.last.time.day != entry.time.day) _prune();
      _writing = _writing.then((_) => store.append(userId, entry));
    }
    final lines = [...state, entry];
    final keepAll = s.flag(BoolSetting.keepLogLines);
    final keep = maxShown + _olderShown;
    emit(
      !keepAll && lines.length > keep
          ? lines.sublist(lines.length - keep)
          : lines,
    );
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await _changes?.cancel();
    await _writing;
    return super.close();
  }
}
