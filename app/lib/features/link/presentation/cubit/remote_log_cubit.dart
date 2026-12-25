import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../logs/domain/entities/log_entry.dart';
import '../../domain/entities/log_page.dart';
import '../../domain/repositories/windows_link.dart';
import '../../domain/repositories/log_source.dart';

class RemoteLogState extends Equatable {
  final List<LogEntry> lines;
  final bool loading;
  final bool hasOlder;
  final LinkFailure? failure;

  const RemoteLogState({
    this.lines = const [],
    this.loading = false,
    this.hasOlder = false,
    this.failure,
  });

  @override
  List<Object?> get props => [lines, loading, hasOlder, failure];
}

class RemoteLogCubit extends Cubit<RemoteLogState> {
  final String ref;
  final LogSource source;
  late final StreamSubscription<Object?> _clock;
  LogCursor? _older;
  LogCursor? _newer;
  var _busy = false;

  RemoteLogCubit({
    required this.ref,
    required this.source,
    required Stream<Object?> clock,
  }) : super(const RemoteLogState(loading: true)) {
    _clock = clock.listen((_) => refresh());
    unawaited(refresh());
  }

  Future<void> refresh() => _load(() async {
    final from = _newer;
    if (from == null) {
      final page = await source.older(ref, null);
      _older = page.older;
      _newer = page.newer;
      return page.lines;
    }
    final page = await source.newer(ref, from);
    _newer = page.newer;
    return [...state.lines, ...page.lines];
  });

  Future<void> loadOlder() async {
    final from = _older;
    if (from == null) return;
    await _load(() async {
      final page = await source.older(ref, from);
      _older = page.older;
      return [...page.lines, ...state.lines];
    });
  }

  Future<void> _load(Future<List<LogEntry>> Function() read) async {
    if (_busy || isClosed) return;
    _busy = true;
    try {
      final lines = await read();
      if (isClosed) return;
      emit(RemoteLogState(lines: lines, hasOlder: _older != null));
    } on LinkException catch (e) {
      if (isClosed) return;
      emit(
        RemoteLogState(
          lines: state.lines,
          hasOlder: _older != null,
          failure: e.failure,
        ),
      );
    } finally {
      _busy = false;
    }
  }

  @override
  Future<void> close() async {
    await _clock.cancel();
    return super.close();
  }
}
