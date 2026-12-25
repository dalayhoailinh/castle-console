import '../../features/link/domain/entities/pairing.dart';
import '../../features/link/domain/entities/phone_self.dart';
import '../../features/link/domain/repositories/link_door.dart';

class ClosedDoor implements LinkDoor {
  static const _absent = LinkDoorException(
    'bản này không có phần nối với điện thoại',
  );

  const ClosedDoor();

  @override
  Future<bool> wasOpen() async => false;

  @override
  Future<void> open() => Future.error(_absent);

  @override
  Future<void> close() async {}

  @override
  Future<Pairing> pairing() => Future.error(_absent);

  @override
  Future<void> newKey() async {}

  @override
  DateTime? get lastVisit => null;

  @override
  PhoneSelf? get phone => null;

  @override
  Future<String?> publicUrl() async => null;
}
