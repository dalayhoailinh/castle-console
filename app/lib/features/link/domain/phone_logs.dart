import '../../logs/domain/repositories/log_store.dart';
import 'entities/log_page.dart';
import 'log_pager.dart';
import 'repositories/guard_store.dart';
import 'repositories/log_source.dart';

class PhoneLogs implements LogSource {
  final GuardStore store;
  final LogPager _pager;
  final DateTime Function() now;

  PhoneLogs({required this.store, required LogStore logs, required this.now})
    : _pager = LogPager(logs);

  @override
  Future<LogPage> older(String ref, LogCursor? before) async {
    final id = (await store.accounts())[ref];
    if (id == null) return _none;
    return _pager.older(id, before, now: now());
  }

  @override
  Future<LogPage> newer(String ref, LogCursor after) async {
    final id = (await store.accounts())[ref];
    if (id == null) return _none;
    return _pager.newer(id, after, now: now());
  }

  LogPage get _none => LogPage(
    lines: const [],
    older: null,
    newer: LogCursor(LogPager.dayOf(now()), 0),
  );
}
