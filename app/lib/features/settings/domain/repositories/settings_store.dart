import '../entities/account_settings.dart';

abstract interface class SettingsStore {
  Future<AccountSettings> load(int userId);

  Future<void> save(int userId, AccountSettings settings);
}
