import '../../features/accounts/domain/repositories/lord_source.dart';
import '../../features/link/domain/repositories/link_door.dart';
import '../../features/session/domain/repositories/game_opener.dart';
import 'game_line.dart';

// The desktop app gets its game side from here
abstract interface class WindowsGame {
  LordSource get lords;

  GameOpener get opener;

  LinkDoor get door;

  GameLine line(int userId);
}
