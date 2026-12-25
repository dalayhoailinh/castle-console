import 'package:app/core/utils/coordinates.dart';
import 'package:app/features/account_state/domain/map_scan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('X / Y and (zone, point) convert both ways over the whole kingdom', () {
    for (var zone = 0; zone < 1024; zone += 37) {
      for (var point = 0; point < 256; point += 11) {
        final (x, y) = tileXY(zone, point);
        expect(tileAt(x, y), (zone, point));
      }
    }
    expect(tileXY(0, 0), (0, 0));
    expect(tileAt(511, 1023), isNotNull);
    expect(tileAt(1, 0), isNull, reason: 'X and Y have the same parity');
    expect(tileAt(512, 0), isNull);
  });

  test('scan order: 2 x 2 blocks like the game, home block first and last', () {
    final all = MapScan.requests(12, 58, null);
    final zones = {for (final r in all) ...r};
    expect(zones.length, MapScan.zoneColumns * MapScan.zoneRows);
    expect(all.length, 256 + 2);
    expect(all.first, MapScan.zonesAround(12, 58));
    expect(all.last, all.first);
    for (final block in all) {
      final rows = {for (final z in block) z >> 4};
      final columns = {for (final z in block) z & 15};
      expect(block.length, 4);
      expect(rows.length, 2);
      expect(columns.length, 2);
      expect(rows.reduce((a, b) => (a - b).abs()), 1);
      expect(columns.reduce((a, b) => (a - b).abs()), 1);
    }
    expect(MapScan.requests(12, 58, 60).length, lessThan(all.length));
  });

  test('scan like the old bot: castle zone ± 3, kept inside the map', () {
    for (final (zone, point) in [(20 << 4 | 5, 55), (0 << 4 | 15, 158)]) {
      final requests = MapScan.square(zone, point, 2);
      final zones = {for (final r in requests) ...r};
      final rows = {for (final z in zones) z >> 4};
      final columns = {for (final z in zones) z & 15};
      expect(zones.length, 49);
      expect(rows.length, 7);
      expect(columns.length, 7);
      expect(requests.first, MapScan.zonesAround(zone, point));
      expect(requests.last, requests.first);
      expect(requests.length, 16 + 2);
    }
    final middle = {for (final r in MapScan.square(20 << 4 | 5, 55, 2)) ...r};
    expect(middle, contains(17 << 4 | 2));
    expect(middle, contains(23 << 4 | 8));
    expect({
      for (final r in MapScan.square(20 << 4 | 5, 55, 1)) ...r,
    }, hasLength(25));
  });
}
