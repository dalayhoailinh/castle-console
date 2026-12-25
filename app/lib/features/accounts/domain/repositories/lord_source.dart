import '../../../role/domain/entities/lord.dart';

class RecordedLord {
  final Lord lord;
  final DateTime recordedAt;

  const RecordedLord(this.lord, this.recordedAt);
}

abstract interface class LordSource {
  // user id -> lord as last seen
  Future<Map<int, RecordedLord>> latest(Set<int> userIds);
}
