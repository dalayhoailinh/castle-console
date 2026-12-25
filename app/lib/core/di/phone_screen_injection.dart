import 'dart:async';

import '../../features/account_state/presentation/cubit/account_state_cubit.dart';
import '../../features/alerts/presentation/cubit/alert_cubit.dart';
import '../../features/link/data/guard_file_store.dart';
import '../../features/link/domain/ask_game.dart';
import '../../features/link/domain/phone_line.dart';
import '../../features/link/domain/repositories/account_line.dart';
import '../../features/link/domain/repositories/windows_link.dart';
import '../../features/link/presentation/cubit/mirror_cubit.dart';
import '../../features/link/presentation/on_screen.dart';
import '../../features/link/presentation/phone_account.dart';
import '../../features/settings/presentation/cubit/settings_cubit.dart';
import '../paths/repo_paths.dart';
import '../tables/game_tables.dart';

class PhoneScreens {
  static const _look = Duration(seconds: 3);

  final RepoPaths paths;
  final AccountLine service;
  String? _hash;
  GameTables? _tables;

  PhoneScreens(this.paths, {required this.service});

  Future<GameTables> _load(WindowsLink windows) async {
    if (!await paths.data.exists()) await windows.installTables();
    final hash = (await GuardFileStore(paths).memo()).tablesHash ?? '';
    final read = _tables;
    if (read != null && hash == _hash) return read;
    final tables = await paths.data.exists()
        ? await GameTables.load(paths.data, icons: paths.icons)
        : const GameTables();
    _hash = hash;
    return _tables = tables;
  }

  Future<PhoneAccount> open(
    String ref,
    WindowsLink windows, {
    Stream<Object?>? clock,
  }) async {
    final store = GuardFileStore(paths);
    final tables = await _load(windows);
    late final SettingsCubit settings;
    late final MirrorCubit mirror;
    mirror = MirrorCubit(
      ref: ref,
      line: PhoneLine(
        windows: windows,
        service: service,
        onDuty: (ref) async => (await store.memo()).duty.containsKey(ref),
      ),
      onSettings: (now) => settings.follow(now),
      onUnsaved: (held) => settings.unsaved(held),
      clock: clock ?? ticksOnScreen(_look),
    );
    settings = SettingsCubit(userId: 0, store: mirror);
    final numbers = AccountStateCubit(
      statuses: mirror.statuses,
      changes: mirror.news.expand((news) => [?news.read(tables)]),
    );
    final alerts = AlertCubit(
      numbers: numbers.stream,
      current: numbers.state,
      clock: Stream<void>.periodic(const Duration(seconds: 15)),
      warnBefore: () => settings.saved.shieldWarning,
      onRaised: (_) {},
    );
    unawaited(mirror.refresh());
    return PhoneAccount(
      mirror: mirror,
      numbers: numbers,
      alerts: alerts,
      settings: settings,
      requests: RemoteRequests(mirror.ask),
      tables: tables,
    );
  }
}
