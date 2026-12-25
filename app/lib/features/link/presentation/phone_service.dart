abstract interface class PhoneService {
  Future<void> start();

  Future<void> stop();

  Future<bool> running();

  Future<bool> exempt();

  Future<void> askExempt();

  Future<String> maker();

  Future<void> openAppSettings();
}
