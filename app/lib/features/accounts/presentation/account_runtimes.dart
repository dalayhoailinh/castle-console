import '../../account_state/domain/repositories/game_requests.dart';
import '../../account_state/presentation/away_watch.dart';
import '../../account_state/presentation/cubit/account_state_cubit.dart';
import '../../alerts/presentation/cubit/alert_cubit.dart';
import '../../autopilot/presentation/autopilot.dart';
import '../../autopilot/presentation/schedule_runner.dart';
import '../../ledger/presentation/cubit/ledger_cubit.dart';
import '../../settings/presentation/cubit/settings_cubit.dart';
import '../../logs/presentation/cubit/log_cubit.dart';
import '../../session/presentation/cubit/session_cubit.dart';
import '../../stage_fight/presentation/stage_fighter.dart';

class AccountRuntime {
  final SessionCubit session;
  final LogCubit log;
  final AccountStateCubit numbers;
  final AlertCubit alerts;
  final SettingsCubit settings;
  final GameRequests requests;
  final Autopilot? autopilot;
  final ScheduleRunner? schedule;
  final LedgerCubit? ledger;
  final StageFighter? fighter;
  final AwayWatch? away;

  const AccountRuntime({
    required this.session,
    required this.log,
    required this.numbers,
    required this.alerts,
    required this.settings,
    required this.requests,
    this.autopilot,
    this.schedule,
    this.ledger,
    this.fighter,
    this.away,
  });
}

class AccountRuntimes {
  final AccountRuntime Function(int userId) _create;

  AccountRuntimes(this._create);

  final _byAccount = <int, AccountRuntime>{};

  AccountRuntime of(int userId) =>
      _byAccount.putIfAbsent(userId, () => _create(userId));
}
