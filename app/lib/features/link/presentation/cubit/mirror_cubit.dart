import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../session/domain/entities/session_status.dart';
import '../../../settings/domain/entities/account_settings.dart';
import '../../../settings/domain/repositories/settings_store.dart';
import '../../../settings/domain/settings_changes.dart';
import '../../domain/entities/account_order.dart';
import '../../domain/entities/account_view.dart';
import '../../domain/entities/seen_news.dart';
import '../../domain/phone_line.dart';
import '../../domain/repositories/windows_link.dart';

class MirrorState extends Equatable {
  final bool ready;
  final SessionStatus status;
  final bool fromPhone;
  final String? note;
  final LinkFailure? failure;
  final LinkFailure? refused;

  const MirrorState({
    this.ready = false,
    this.status = const SessionStopped(),
    this.fromPhone = false,
    this.note,
    this.failure,
    this.refused,
  });

  bool get inGame => failure == null && status is SessionInGame;

  @override
  List<Object?> get props => [ready, status, fromPhone, note, failure, refused];
}

class MirrorCubit extends Cubit<MirrorState> implements SettingsStore {
  final String ref;
  final PhoneLine line;
  final void Function(AccountSettings settings) onSettings;
  final void Function(AccountSettings held) onUnsaved;
  final _statuses = StreamController<SessionStatus>.broadcast(sync: true);
  final _news = StreamController<SeenNews>.broadcast(sync: true);
  final _firstSettings = Completer<AccountSettings>();
  late final StreamSubscription<Object?> _clock;
  AccountSettings _held = const AccountSettings();
  var _cursor = const ViewCursor();
  Future<void> _turn = Future.value();
  var _looking = false;
  var _saving = 0;

  MirrorCubit({
    required this.ref,
    required this.line,
    required this.onSettings,
    required this.onUnsaved,
    required Stream<Object?> clock,
  }) : super(const MirrorState()) {
    _clock = clock.listen((_) => refresh());
  }

  Stream<SessionStatus> get statuses => _statuses.stream;

  Stream<SeenNews> get news => _news.stream;

  Future<void> _inTurn(Future<void> Function() job) {
    final done = _turn.then((_) => job());
    _turn = done.catchError((Object _) {});
    return done;
  }

  Future<void> refresh() async {
    if (_looking || isClosed) return;
    _looking = true;
    try {
      await _inTurn(_look);
    } on LinkException catch (e) {
      _emit(failure: e.failure);
    } finally {
      _looking = false;
    }
  }

  Future<void> _look() async {
    for (var more = true; more && !isClosed;) {
      final view = await line.watch(ref, _cursor);
      if (isClosed) return;
      _take(view);
      more = view.askAgainNow;
    }
  }

  void _take(AccountView view) {
    if (view.next.login != _cursor.login) {
      _statuses.add(const SessionConnecting(LoginStep.loginServer));
    }
    view.news.forEach(_news.add);
    _cursor = view.next;
    if (view.settings case final settings?) _holdSettings(settings);
    final before = state.status;
    emit(
      MirrorState(
        ready: state.ready || !view.askAgainNow,
        status: view.status,
        fromPhone: view.fromPhone,
        note: view.note,
        refused: state.refused,
      ),
    );
    if (view.status != before) _statuses.add(view.status);
  }

  void _holdSettings(AccountSettings settings) {
    if (_saving > 0) return;
    _held = settings;
    if (!_firstSettings.isCompleted) _firstSettings.complete(settings);
    onSettings(settings);
  }

  void _emit({LinkFailure? failure, LinkFailure? refused}) {
    if (isClosed) return;
    emit(
      MirrorState(
        ready: state.ready,
        status: state.status,
        fromPhone: state.fromPhone,
        note: state.note,
        failure: failure,
        refused: refused,
      ),
    );
  }

  void wantMap() {
    if (_cursor.map != null) return;
    unawaited(
      _inTurn(() async => _cursor = _cursor.withMap()).then((_) => refresh()),
    );
  }

  Future<bool> order(AccountOrder order) =>
      _order(() => line.order(ref, order));

  Future<bool> _order(Future<void> Function() send) async {
    LinkFailure? refused;
    try {
      await _inTurn(send);
    } on LinkException catch (e) {
      refused = e.failure;
    }
    _emit(failure: state.failure, refused: refused);
    if (refused == null) unawaited(refresh());
    return refused == null;
  }

  Future<bool> shield(int item) => _order(
    () => state.inGame
        ? line.order(ref, ShieldOrder(item))
        : line.orderPhone(ref, ShieldOrder(item)),
  );

  bool ask(AskOrder order) {
    if (!state.inGame) return false;
    unawaited(this.order(order));
    return true;
  }

  @override
  Future<AccountSettings> load(int userId) => _firstSettings.future;

  @override
  Future<void> save(int userId, AccountSettings settings) async {
    final changes = SettingsChanges.between(_held, settings);
    if (changes.isEmpty) return;
    _saving++;
    final saved = await order(SettingsOrder(changes));
    _saving--;
    if (saved) {
      _held = settings;
    } else if (!isClosed) {
      onUnsaved(_held);
    }
  }

  @override
  Future<void> close() async {
    await _clock.cancel();
    await _statuses.close();
    await _news.close();
    return super.close();
  }
}
