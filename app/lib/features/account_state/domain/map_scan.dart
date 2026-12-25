import 'dart:math';

abstract final class MapScan {
  static const zoneColumns = 16;
  static const zoneRows = 64;
  static const _zoneSide = 16;
  static const _zoneWidth = 32; // X per zone column
  static const _zoneHeight = 16; // Y per zone row

  static List<int> zonesAround(int zone, int point) {
    final row = zone >> 4;
    final column = zone % zoneColumns;
    var stepColumn = point % _zoneSide >= _zoneSide ~/ 2 ? 1 : -1;
    var stepRow = (point >> 4) >= _zoneSide ~/ 2 ? 1 : -1;
    if (column + stepColumn < 0 || column + stepColumn >= zoneColumns) {
      stepColumn = -stepColumn;
    }
    if (row + stepRow < 0 || row + stepRow >= zoneRows) stepRow = -stepRow;
    return _block(min(row, row + stepRow), min(column, column + stepColumn));
  }

  // Home block first and last; radius null = all
  static List<List<int>> requests(int zone, int point, int? radius) {
    final row = zone >> 4;
    final column = zone % zoneColumns;
    double distance(int r, int c) {
      final dx = (c + 0.5 - column) * _zoneWidth;
      final dy = (r + 0.5 - row) * _zoneHeight;
      return sqrt(dx * dx + dy * dy);
    }

    final starts = [
      for (var r = 0; r < zoneRows; r += 2)
        for (var c = 0; c < zoneColumns; c += 2)
          if (radius == null || distance(r, c) <= radius) (r, c),
    ]..sort((a, b) => distance(a.$1, a.$2).compareTo(distance(b.$1, b.$2)));
    final home = zonesAround(zone, point);
    return [home, for (final (r, c) in starts) _block(r, c), home];
  }

  static List<List<int>> square(int zone, int point, int factor) {
    final row = zone >> 4;
    final column = zone % zoneColumns;
    final side = 2 * factor + 3;
    final top = (row - factor - 1).clamp(0, zoneRows - side);
    final left = (column - factor - 1).clamp(0, zoneColumns - side);
    final bottom = min(top + side, zoneRows) - 1;
    final right = min(left + side, zoneColumns) - 1;
    double distance(int r, int c) {
      final dx = (c + 0.5 - column) * _zoneWidth;
      final dy = (r + 0.5 - row) * _zoneHeight;
      return sqrt(dx * dx + dy * dy);
    }

    final starts = [
      for (var r = top; r <= bottom; r += 2)
        for (var c = left; c <= right; c += 2) (r, c),
    ]..sort((a, b) => distance(a.$1, a.$2).compareTo(distance(b.$1, b.$2)));
    final home = zonesAround(zone, point);
    return [
      home,
      for (final (r, c) in starts)
        [
          for (final rr in [r, r + 1])
            if (rr <= bottom)
              for (final cc in [c, c + 1])
                if (cc <= right) rr << 4 | cc,
        ],
      home,
    ];
  }

  static List<int> _block(int row, int column) => [
    row << 4 | column,
    row << 4 | column + 1,
    (row + 1) << 4 | column,
    (row + 1) << 4 | column + 1,
  ];
}
