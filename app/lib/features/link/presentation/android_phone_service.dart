import 'package:flutter/services.dart';

import 'phone_service.dart';

class AndroidPhoneService implements PhoneService {
  static const _channel = MethodChannel('guard/screen');
  static const _look = Duration(milliseconds: 300);
  static const _looks = 70;

  const AndroidPhoneService();

  Future<String> folder() async =>
      (await _channel.invokeMethod<String>('folder'))!;

  Future<bool> _flag(String name) async =>
      await _channel.invokeMethod<bool>(name) ?? false;

  @override
  Future<void> start() => _channel.invokeMethod<void>('start');

  @override
  Future<void> stop() async {
    await _channel.invokeMethod<void>('stop');
    for (var i = 0; i < _looks && await running(); i++) {
      await Future<void>.delayed(_look);
    }
  }

  @override
  Future<bool> running() => _flag('running');

  @override
  Future<bool> exempt() => _flag('exempt');

  @override
  Future<void> askExempt() => _channel.invokeMethod<void>('askExempt');

  @override
  Future<String> maker() async =>
      await _channel.invokeMethod<String>('maker') ?? '';

  @override
  Future<void> openAppSettings() => _channel.invokeMethod<void>('appSettings');
}
