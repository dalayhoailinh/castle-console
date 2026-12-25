import '../entities/session_status.dart';

abstract interface class SessionRepository {
  Stream<SessionStatus> connect(int userId);

  Future<int?> loginPatch(int userId);

  Future<bool> hasNetwork(int userId);

  Future<bool> isGameOpen();
}
