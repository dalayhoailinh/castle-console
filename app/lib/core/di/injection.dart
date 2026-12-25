import 'dart:async';

import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';

import '../../features/account_state/domain/entities/account_change.dart';
import '../../features/account_state/presentation/away_watch.dart';
import '../../features/account_state/presentation/cubit/account_state_cubit.dart';
import '../../features/accounts/data/datasources/account_file_source.dart';
import '../../features/alerts/presentation/alert_texts.dart';
import '../../features/alerts/presentation/cubit/alert_cubit.dart';
import '../../features/autopilot/domain/maintenance_notice.dart';
import '../../features/autopilot/domain/protection_planner.dart';
import '../../features/autopilot/domain/repositories/action_sender.dart';
import '../../features/autopilot/presentation/autopilot.dart';
import '../../features/autopilot/presentation/schedule_runner.dart';
import '../../features/ledger/data/ledger_file_store.dart';
import '../../features/link/domain/repositories/link_door.dart';
import '../../features/link/presentation/cubit/link_door_cubit.dart';
import '../../features/link/presentation/windows_states.dart';
import '../../features/ledger/domain/repositories/ledger_store.dart';
import '../../features/ledger/presentation/cubit/ledger_cubit.dart';
import '../../features/settings/data/settings_file_store.dart';
import '../../features/settings/domain/repositories/settings_store.dart';
import '../../features/settings/presentation/cubit/settings_cubit.dart';
import '../../features/logs/domain/entities/log_entry.dart';
import '../../features/accounts/data/repositories/account_repository_impl.dart';
import '../../features/accounts/domain/repositories/account_repository.dart';
import '../../features/accounts/presentation/account_runtimes.dart';
import '../../features/accounts/presentation/cubit/accounts_cubit.dart';
import '../../features/logs/data/datasources/log_file_store.dart';
import '../../features/logs/domain/repositories/log_store.dart';
import '../../features/logs/presentation/cubit/log_cubit.dart';
import '../../features/session/presentation/cubit/session_cubit.dart';
import '../../features/settings/domain/entities/account_settings.dart';
import '../../features/stage_fight/data/ladder_file_journal.dart';
import '../../features/stage_fight/domain/campaign.dart';
import '../../features/stage_fight/domain/repositories/ladder_journal.dart';
import '../../features/stage_fight/presentation/stage_fighter.dart';
import '../paths/repo_paths.dart';
import '../tables/game_tables.dart';
import 'windows_game.dart';

final getIt = GetIt.instance;

void configureDependencies(
  RepoPaths paths,
  GameTables tables,
  WindowsGame game,
) {
  getIt
    ..registerLazySingleton<WindowsStatesBook>(WindowsStatesBook.new)
    ..registerLazySingleton<LinkDoor>(() => game.door)
    ..registerLazySingleton<LinkDoorCubit>(
      () => LinkDoorCubit(getIt<LinkDoor>()),
    )
    ..registerSingleton<RepoPaths>(paths)
    ..registerSingleton<GameTables>(tables)
    ..registerLazySingleton<AccountRepository>(
      () =>
          AccountRepositoryImpl(AccountFileSource(paths.accounts), game.lords),
    )
    ..registerFactory<AccountsCubit>(
      () => AccountsCubit(getIt<AccountRepository>()),
    )
    ..registerLazySingleton<LogStore>(() => LogFileStore(paths.logs))
    ..registerLazySingleton<LedgerStore>(() => LedgerFileStore(paths.ledger))
    ..registerLazySingleton<LadderJournal>(
      () => LadderFileJournal(paths.ladder),
    )
    ..registerLazySingleton<SettingsStore>(
      () => SettingsFileStore(paths.settings),
    )
    ..registerLazySingleton<AccountRuntimes>(
      () => AccountRuntimes((userId) {
        final settings = SettingsCubit(
          userId: userId,
          store: getIt<SettingsStore>(),
        );
        late final AccountStateCubit numbers;
        late final ScheduleRunner schedule;
        late final ActionSender sender;
        late final Autopilot autopilot;
        final line = game.line(userId);
        final session = SessionCubit(
          userId,
          line.sessions,
          opener: game.opener,
          settings: () => settings.saved.reconnect,
          maintenanceEnd: (now) =>
              MaintenanceNotice.ongoingEnd(numbers.state.social, now),
          mayRestart: () => !schedule.isOffline,
        );
        getIt<WindowsStatesBook>().of(userId, session);
        line.follow(session);
        numbers = AccountStateCubit(
          statuses: session.stream,
          changes: line.changes,
        );
        final log = LogCubit(
          userId: userId,
          sessions: session.stream,
          current: session.state,
          store: getIt<LogStore>(),
          changes: numbers.changes,
          tables: tables,
          settings: () => settings.saved,
        );
        final fighter = StageFighter(
          settings: () => settings.saved,
          numbers: () => numbers.state,
          status: () => session.state,
          gateway: line.fights,
          log: log.note,
          record: (r) => unawaited(getIt<LadderJournal>().add(userId, r)),
          tables: tables,
          holdsNewFight: () =>
              sender.hasWaiting ||
              autopilot.hasOrder ||
              ProtectionPlanner.exposed(
                numbers.state,
                settings.saved,
                tables,
                DateTime.now(),
              ),
          replies: line.fightReplies,
          statuses: session.stream,
          clock: Stream<void>.periodic(const Duration(seconds: 5)),
        );
        AccountSettings planned() {
          final user = settings.saved;
          final base = user.flag(BoolSetting.stageFight)
              ? Campaign.appOnly(user, fighter.goals)
              : user;
          return base.withNumber(
            IntSetting.stageKeepStamina,
            user.number(IntSetting.stageKeepStamina) + fighter.staminaHeld,
          );
        }

        final requests = line.requests(held: () => fighter.inBattle);
        sender = line.sender(held: () => fighter.inBattle);
        schedule = ScheduleRunner(
          settings: () => settings.saved,
          numbers: () => numbers.state,
          status: () => session.state,
          start: session.start,
          stop: session.stop,
          busy: () => fighter.inBattle,
          sender: sender,
          log: log.note,
          clock: Stream<void>.periodic(const Duration(seconds: 30)),
        );
        autopilot = Autopilot(
          settings: planned,
          numbers: () => numbers.state,
          status: () => session.state,
          statuses: session.stream,
          sender: sender,
          requests: requests,
          log: log.note,
          tables: tables,
          busy: () => fighter.inBattle,
          leaveFight: () => unawaited(session.relogin()),
          clock: Stream<void>.periodic(const Duration(seconds: 1)),
          mapReplies: numbers.changes.where(
            (c) => c is MapTilesReceived && c.endsReply,
          ),
        );
        return AccountRuntime(
          session: session,
          requests: requests,
          log: log,
          numbers: numbers,
          alerts: AlertCubit(
            numbers: numbers.stream,
            current: numbers.state,
            clock: Stream<void>.periodic(const Duration(seconds: 15)),
            warnBefore: () => settings.saved.shieldWarning,
            onRaised: (alert) {
              log.note(LogLevel.warning, AlertTexts.message(alert));
              unawaited(SystemSound.play(SystemSoundType.alert));
            },
          ),
          settings: settings,
          ledger: LedgerCubit(
            userId: userId,
            store: getIt<LedgerStore>(),
            changes: numbers.changes,
            ship: () => numbers.state.quests.cargo,
          ),
          fighter: fighter,
          away: AwayWatch(
            numbers: () => numbers.state,
            log: log.note,
            statuses: session.stream,
            clock: Stream<void>.periodic(const Duration(seconds: 5)),
          ),
          autopilot: autopilot,
          schedule: schedule,
        );
      }),
    );
}
