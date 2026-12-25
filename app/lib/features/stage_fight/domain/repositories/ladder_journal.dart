import '../entities/ladder_record.dart';

abstract interface class LadderJournal {
  Future<void> add(int userId, LadderRecord record);
}
