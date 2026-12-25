import '../../account_state/domain/repositories/game_requests.dart';
import '../../account_state/presentation/cubit/account_state_cubit.dart';
import '../../alerts/presentation/cubit/alert_cubit.dart';
import '../../../core/tables/game_tables.dart';
import '../../settings/presentation/cubit/settings_cubit.dart';
import 'cubit/mirror_cubit.dart';

class PhoneAccount {
  final MirrorCubit mirror;
  final AccountStateCubit numbers;
  final AlertCubit alerts;
  final SettingsCubit settings;
  final GameRequests requests;
  final GameTables tables;

  const PhoneAccount({
    required this.mirror,
    required this.numbers,
    required this.alerts,
    required this.settings,
    required this.requests,
    required this.tables,
  });

  Future<void> close() async {
    await alerts.close();
    await numbers.close();
    await mirror.close();
    await settings.close();
  }
}
