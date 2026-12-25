import '../../../../core/tables/game_tables.dart';
import '../../../account_state/domain/entities/account_change.dart';

abstract interface class SeenNews {
  DateTime get at;

  // null: nothing the app shows
  AccountChange? read(GameTables tables);
}
