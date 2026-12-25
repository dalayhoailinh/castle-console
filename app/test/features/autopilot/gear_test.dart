import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/lord_gear.dart';
import 'package:app/features/account_state/domain/gear_sets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'gather_test.dart' show loads, speeds;

// Made-up gear: item -> (kind, level); (item, colour) -> effects
const tables = GameTables(
  soldierBaseLoads: loads,
  soldierSlowness: speeds,
  gearKinds: {
    100: (21, 1),
    101: (21, 1),
    102: (21, 60),
    200: (25, 1),
    201: (25, 1),
    300: (26, 1),
    301: (26, 1),
  },
  gearEffects: {
    (101, 3): {254: 700, 219: 100},
    (102, 3): {254: 900},
    (201, 4): {219: 1600},
    (301, 2): {254: 300},
    (200, 3): {321: 850},
  },
);

LordGear piece(int serial, int item, [int colour = 3]) =>
    LordGear(serial: serial, item: item, colour: colour);

final owned = [
  piece(1, 100),
  piece(2, 101),
  piece(3, 102),
  piece(4, 200),
  piece(5, 201, 4),
  piece(6, 300),
  piece(7, 300),
  piece(8, 301, 2),
  piece(9, 301, 2),
];

final worn = [
  piece(1, 100),
  null,
  null,
  null,
  piece(4, 200),
  piece(6, 300),
  piece(7, 300),
  null,
];

AccountState geared() => const AccountState()
    .apply(GearOwnedLoaded(first: true, pieces: owned))
    .apply(GearWornLoaded(worn));

void main() {
  test('best gathering piece per worn slot; accessories may repeat', () {
    Map<int, int> swaps(GearState gear, int level) =>
        GearSets.swaps(gear, tables, level, GearSets.gathering);
    expect(swaps(geared().gear, 56), {
      0: 2,
      4: 5,
      5: 8,
      6: 9, // a second 301, as the game allows
    });
    expect(swaps(geared().gear, 60)[0], 3);
    expect(swaps(const GearState(), 56), isEmpty);
    expect(
      GearSets.swaps(geared().gear, tables, 56, GearSets.hunting),
      isEmpty,
    );
  });
}
