import 'package:app/core/di/phone_settings.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:app/features/settings/domain/repositories/settings_store.dart';
import 'package:flutter_test/flutter_test.dart';

class _Files implements SettingsStore {
  AccountSettings? saved;

  @override
  Future<AccountSettings> load(int userId) async => const AccountSettings();

  @override
  Future<void> save(int userId, AccountSettings settings) async =>
      saved = settings;
}

void main() {
  const daily = [BoolSetting.autoGather, BoolSetting.autoHunt];
  final windows = const AccountSettings()
      .withFlag(BoolSetting.sendActions, true)
      .withFlag(BoolSetting.alwaysShield, true)
      .withFlag(BoolSetting.autoGather, true)
      .withFlag(BoolSetting.autoHunt, true)
      .withFlag(BoolSetting.stageFight, true)
      .withFlag(BoolSetting.heroStarUp, true)
      .withFlag(BoolSetting.openGameForLogin, true);
  var now = DateTime(2030, 1, 2, 12);
  late _Files files;

  PhoneSettings open(AccountSettings windows, {bool send = true}) =>
      PhoneSettings(1, files = _Files(), windows, send: send, clock: () => now);

  test('guard only, until the daily work is on', () {
    final phone = open(windows);
    expect(phone.now.flag(BoolSetting.alwaysShield), isTrue);
    expect(daily.any(phone.now.flag), isFalse);
    phone.work = true;
    expect(daily.every(phone.now.flag), isTrue);
  });

  test('what only the laptop can do stays off', () {
    final phone = open(windows)..work = true;
    expect(phone.now.flag(BoolSetting.stageFight), isFalse);
    expect(phone.now.flag(BoolSetting.openGameForLogin), isFalse);
    expect(phone.now.flag(BoolSetting.heroStarUp), isFalse);
    final byHand = open(windows.withFlag(BoolSetting.stageFight, false))
      ..work = true;
    expect(byHand.now.flag(BoolSetting.heroStarUp), isTrue);
  });

  test('"Gửi thật" of the phone holds at once, both ways', () {
    final phone = open(windows, send: false)..work = true;
    expect(phone.now.flag(BoolSetting.sendActions), isFalse);
    phone.send = true;
    expect(phone.now.flag(BoolSetting.sendActions), isTrue);
    phone.send = false;
    expect(phone.now.flag(BoolSetting.sendActions), isFalse);
  });

  test('offline hours of the schedule: shield only', () {
    final phone = open(windows.withFlag(BoolSetting.scheduleOn, true))
      ..work = true;
    expect(phone.now.flag(BoolSetting.autoGather), isTrue);
    now = DateTime(2030, 1, 2, 23);
    expect(phone.now.flag(BoolSetting.autoGather), isFalse);
    expect(phone.now.flag(BoolSetting.alwaysShield), isTrue);
  });

  test('an edit is used at once and saved whole', () async {
    final phone = open(windows)..work = true;
    await phone.edit(const {'autoHunt': false});
    expect(phone.now.flag(BoolSetting.autoHunt), isFalse);
    expect(files.saved?.flag(BoolSetting.autoHunt), isFalse);
    expect(files.saved?.flag(BoolSetting.stageFight), isTrue);
  });
}
