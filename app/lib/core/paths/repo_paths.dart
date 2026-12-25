import 'dart:io';

class RepoPaths {
  static const _marker = 'record_game.cmd';

  final Directory root;

  const RepoPaths(this.root);

  Directory get accounts => Directory(_join(['local', 'accounts']));
  Directory get logs => Directory(_join(['local', 'logs']));
  Directory get ledger => Directory(_join(['local', 'ledger']));
  Directory get ladder => Directory(_join(['local', 'ladder']));
  Directory get link => Directory(_join(['local', 'link']));
  Directory get settings => Directory(_join(['local', 'settings']));
  Directory get data => Directory(_join(['data']));
  Directory get icons => Directory(_join(['local', 'icons']));

  static RepoPaths? locate(Directory start) {
    for (Directory dir = start.absolute; ; dir = dir.parent) {
      final marker = File([dir.path, _marker].join(Platform.pathSeparator));
      if (marker.existsSync()) return RepoPaths(dir);
      if (dir.parent.path == dir.path) return null;
    }
  }

  String _join(List<String> parts) =>
      [root.path, ...parts].join(Platform.pathSeparator);
}
