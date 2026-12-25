import 'dart:convert';

import 'entities/account_settings.dart';

abstract final class SettingsChanges {
  static Map<String, Object?> between(
    AccountSettings from,
    AccountSettings to,
  ) {
    final old = from.toJson();
    return {
      for (final MapEntry(:key, :value) in to.toJson().entries)
        if (jsonEncode(old[key]) != jsonEncode(value)) key: value,
    };
  }

  static AccountSettings apply(
    AccountSettings on,
    Map<String, Object?> changes,
  ) => AccountSettings.fromJson({...on.toJson(), ...changes});
}
