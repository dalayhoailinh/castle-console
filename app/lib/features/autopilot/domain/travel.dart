import 'dart:math';

import '../../account_state/domain/entities/army.dart';
import '../../account_state/domain/entities/world.dart';

// ceil(distance x slowest speed x pace); heroes alone: speed 1
abstract final class Travel {
  static const unmeasuredArmyPace = 0.391;
  static const heroPace = 1.14;

  // Mean over trips seen; ceil taken off by 0.5 s
  static double pace(
    List<TripSample> trips,
    Map<(int, int), int> speeds, {
    required bool heroes,
  }) {
    var sum = 0.0;
    var count = 0;
    for (final trip in trips) {
      if (trip.soldiers.isEmpty != heroes || trip.distance <= 0) continue;
      final speed = heroes ? 1 : slowest(trip.soldiers, speeds);
      if (speed == 0) continue;
      sum += (trip.seconds - 0.5) / (trip.distance * speed);
      count++;
    }
    return count == 0 ? (heroes ? heroPace : unmeasuredArmyPace) : sum / count;
  }

  static int slowest(SoldierGrid troops, Map<(int, int), int> speeds) => [
    for (final MapEntry(key: cell, value: count) in troops.entries)
      if (count > 0) speeds[cell] ?? 0,
  ].fold(0, max);

  static int fastest(SoldierGrid troops, Map<(int, int), int> speeds) {
    final all = [
      for (final MapEntry(key: cell, value: count) in troops.entries)
        if (count > 0 && (speeds[cell] ?? 0) > 0) speeds[cell]!,
    ];
    return all.isEmpty ? 0 : all.reduce(min);
  }

  static int seconds(double distance, double pace, [int speed = 1]) =>
      (distance * pace * speed).ceil();
}
