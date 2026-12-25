import '../entities/pairing.dart';
import '../entities/phone_self.dart';

abstract interface class LinkDoor {
  Future<bool> wasOpen();

  Future<void> open();

  Future<void> close();

  Future<Pairing> pairing();

  Future<void> newKey();

  DateTime? get lastVisit;

  PhoneSelf? get phone;

  Future<String?> publicUrl();
}

class LinkDoorException implements Exception {
  final String message;

  const LinkDoorException(this.message);

  @override
  String toString() => message;
}
