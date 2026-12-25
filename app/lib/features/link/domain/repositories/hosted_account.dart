import '../../../session/domain/entities/session_status.dart';
import '../../../settings/domain/entities/account_settings.dart';
import '../entities/account_order.dart';

abstract interface class HostedAccount {
  SessionStatus get status;

  AccountSettings get settings;

  String? get orderNote;

  Future<void> obey(AccountOrder order);
}
