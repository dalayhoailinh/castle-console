import '../../../core/tables/game_tables.dart';
import 'entities/lord_gear.dart';

abstract final class GearSets {
  static const gathering = [254, 219, 220];
  static const hunting = [321, 318, 322, 324, 323, 241];
  static const building = [248];
  static const research = [249];
  static const training = [251];
  static const familiar = [360, 361, 371];
  // The bot's idle sets in list order; 0 = none
  static const idle = [
    <int>[],
    familiar,
    gathering,
    research,
    building,
    training,
    hunting,
    [242],
    [243],
    [244],
    [245],
    [246],
  ];
  static const accessory = 26; // kind of slots 5..7
  static const firstKind = 21;

  // slot -> serial to wear; empty slots left alone
  static Map<int, int> swaps(
    GearState gear,
    GameTables tables,
    int? level,
    List<int> effects,
  ) {
    final worn = gear.worn;
    if (worn == null) return const {};
    List<int> of(LordGear piece) => score(piece, tables, effects);
    final used = {for (final piece in worn) ?piece?.serial};
    final spare =
        [
          for (final piece in gear.owned.values)
            if (!used.contains(piece.serial) &&
                (level == null ||
                    (tables.gearKinds[piece.item]?.$2 ?? 0) <= level))
              piece,
        ]..sort((a, b) {
          final order = compare(of(b), of(a));
          return order != 0 ? order : a.serial.compareTo(b.serial);
        });
    final slots =
        [
          for (var s = 0; s < worn.length; s++)
            if (worn[s] != null) s,
        ]..sort((a, b) {
          final order = compare(of(worn[a]!), of(worn[b]!));
          return order != 0 ? order : a.compareTo(b);
        });
    final swaps = <int, int>{};
    for (final slot in slots) {
      final kind = slot < 5 ? firstKind + slot : accessory;
      final now = of(worn[slot]!);
      for (final piece in spare) {
        if (tables.gearKinds[piece.item]?.$1 != kind) continue;
        if (compare(of(piece), now) <= 0) break;
        swaps[slot] = piece.serial;
        spare.remove(piece);
        break;
      }
    }
    return swaps;
  }

  static List<int> score(LordGear piece, GameTables tables, List<int> effects) {
    final total = List<int>.filled(effects.length, 0);
    for (final cell in [(piece.item, piece.colour), ...piece.gems]) {
      final values = tables.gearEffects[cell];
      if (values == null) continue;
      for (var i = 0; i < effects.length; i++) {
        total[i] += values[effects[i]] ?? 0;
      }
    }
    return total;
  }

  static int compare(List<int> a, List<int> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return a[i].compareTo(b[i]);
    }
    return 0;
  }
}
