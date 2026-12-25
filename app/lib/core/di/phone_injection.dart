import 'dart:async';

import '../../features/account_state/domain/entities/account_change.dart';
import '../../features/account_state/domain/repositories/game_requests.dart';
import '../../features/account_state/presentation/cubit/account_state_cubit.dart';
import '../../features/alerts/presentation/alert_texts.dart';
import '../../features/alerts/presentation/cubit/alert_cubit.dart';
import '../../features/autopilot/domain/maintenance_notice.dart';
import '../../features/autopilot/presentation/autopilot.dart';
import '../../features/ledger/data/ledger_file_store.dart';
import '../../features/ledger/presentation/cubit/ledger_cubit.dart';
import '../../features/link/data/guard_file_store.dart';
import '../../features/link/domain/ask_game.dart';
import '../../features/link/domain/entities/account_order.dart';
import '../../features/link/presentation/guard_shift.dart';
import '../../features/logs/data/datasources/log_file_store.dart';
import '../../features/logs/domain/entities/log_entry.dart';
import '../../features/logs/presentation/cubit/log_cubit.dart';
import '../../features/session/domain/entities/session_status.dart';
import '../../features/session/presentation/cubit/session_cubit.dart';
import '../../features/settings/data/settings_file_store.dart';
import '../../features/settings/domain/entities/account_settings.dart';
import '../paths/repo_paths.dart';
import '../tables/game_tables.dart';
import 'game_line.dart';
import 'phone_settings.dart';

class PhonePost implements GuardPost {
  final SessionCubit _session;
  final LogCubit _log;
  final AccountStateCubit _numbers;
  final AlertCubit _alerts;
  final Autopilot _autopilot;
  final GameLine _line;
  final LedgerCubit _ledger;
  final GameRequests _requests;
  final PhoneSettings _settings;

  PhonePost._(
    this._session,
    this._log,
    this._numbers,
    this._alerts,
    this._autopilot,
    this._line,
    this._ledger,
    this._requests,
    this._settings,
  );

  static Future<PhonePost> open(
    int userId, {
    required RepoPaths paths,
    required void Function(String text) alarm,
    required GameLine Function(GameTables tables) line,
    Stream<Object?>? seconds,
  }) async {
    final tables = await GameTables.load(paths.data);
    final config = await GuardFileStore(paths).config();
    final settings = PhoneSettings(
      userId,
      SettingsFileStore(paths.settings),
      await SettingsFileStore(paths.settings).load(userId),
      send: config.send,
    );
    late final AccountStateCubit numbers;
    final game = line(tables);
    final session = SessionCubit(
      userId,
      game.sessions,
      settings: () => settings.now.reconnect,
      maintenanceEnd: (now) =>
          MaintenanceNotice.ongoingEnd(numbers.state.social, now),
    );
    numbers = AccountStateCubit(
      statuses: session.stream,
      changes: game.changes,
    );
    game.follow(session);
    final log = LogCubit(
      userId: userId,
      sessions: session.stream.where((s) => s is! SessionWaiting),
      current: session.state,
      store: LogFileStore(paths.logs),
      changes: numbers.changes,
      tables: tables,
      settings: () => settings.now,
    );
    final alerts = AlertCubit(
      numbers: numbers.stream,
      current: numbers.state,
      clock: Stream<void>.periodic(const Duration(seconds: 15)),
      warnBefore: () => settings.now.shieldWarning,
      onRaised: (alert) {
        final text = AlertTexts.message(alert);
        log.note(LogLevel.warning, text);
        alarm(text);
      },
    );
    final requests = game.requests();
    final autopilot = Autopilot(
      settings: () => settings.now,
      numbers: () => numbers.state,
      status: () => session.state,
      statuses: session.stream,
      sender: game.sender(),
      requests: requests,
      log: log.note,
      tables: tables,
      clock: seconds ?? Stream<void>.periodic(const Duration(seconds: 1)),
      mapReplies: numbers.changes.where(
        (c) => c is MapTilesReceived && c.endsReply,
      ),
    );
    final ledger = LedgerCubit(
      userId: userId,
      store: LedgerFileStore(paths.ledger),
      changes: numbers.changes,
      ship: () => numbers.state.quests.cargo,
    );
    return PhonePost._(
      session,
      log,
      numbers,
      alerts,
      autopilot,
      game,
      ledger,
      requests,
      settings,
    );
  }

  @override
  SessionStatus get status => _session.state;

  @override
  void start() => unawaited(_restart());

  Future<void> _restart() async {
    await _session.stop();
    if (!_session.isClosed) _session.start();
  }

  @override
  bool get busy => _autopilot.hasOrder;

  @override
  void setMode({required bool send, required bool work}) {
    _settings.send = send;
    if (_settings.work == work) return;
    _settings.work = work;
    note(
      LogLevel.info,
      work
          ? 'Laptop vắng lâu: điện thoại làm luôn việc hằng ngày.'
          : 'Thôi làm việc hằng ngày, chỉ canh khiên và rút quân.',
    );
  }

  @override
  AccountSettings get settings => _settings.windows;

  @override
  String? get orderNote => _autopilot.orderNote;

  @override
  Future<void> obey(AccountOrder order) async {
    switch (order) {
      case SettingsOrder(:final changes):
        await _settings.edit(changes);
      case ShieldOrder(:final item):
        _autopilot.orderShield(item);
      case AskOrder():
        AskGame.run(_requests, order);
      case StartOrder():
        start();
      case StopOrder() || StayStoppedOrder():
        await _session.stop();
    }
  }

  @override
  void note(LogLevel level, String text) => _log.note(level, text);

  @override
  Future<void> close() async {
    await _line.close();
    await _autopilot.close();
    await _alerts.close();
    await _session.close();
    await _ledger.close();
    await _numbers.close();
    await _log.close();
  }
}
