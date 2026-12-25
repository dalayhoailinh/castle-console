import 'dart:math';

// A map tile as the game shows it
(int, int) tileXY(int zone, int point) {
  final row = (zone >> 4) * 16 + (point >> 4);
  final column = (zone % 16) * 16 + point % 16;
  return (column * 2 + (row & 1), row);
}

// Like game marches: straight line on X / Y
double marchDistance((int, int) from, (int, int) to) {
  final (x1, y1) = tileXY(from.$1, from.$2);
  final (x2, y2) = tileXY(to.$1, to.$2);
  final dx = (x1 - x2).toDouble();
  final dy = (y1 - y2).toDouble();
  return sqrt(dx * dx + dy * dy);
}

String tileText(int zone, int point) {
  final (x, y) = tileXY(zone, point);
  return 'X:$x Y:$y';
}

(int, int)? tileAt(int x, int y) {
  if (y < 0 || y > 1023 || x < 0 || x > 511 || (x - y).isOdd) return null;
  final column = (x - (y & 1)) ~/ 2;
  return ((y >> 4) << 4 | column >> 4, (y % 16) << 4 | column % 16);
}

(int, int) realmTileAt(int x, int y) {
  final column = (x - (y & 1)) ~/ 2;
  return (y >> 4, (y % 16) << 4 | column);
}

String realmTileText(int zone, int point) {
  final row = zone * 16 + (point >> 4);
  return 'X:${(point % 16) * 2 + (row & 1)} Y:$row';
}
