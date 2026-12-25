import 'dart:io';

import 'app.dart';
import 'core/di/no_game.dart';
import 'core/paths/repo_paths.dart';
import 'core/tables/game_tables.dart';

Future<void> main() async {
  final start = Directory.current;
  final paths = RepoPaths.locate(start) ?? RepoPaths(start);
  final tables = await GameTables.load(paths.data, icons: paths.icons);
  runWindowsApp(paths, tables, const NoGame());
}
