import 'dart:math';

import 'package:equatable/equatable.dart';

class HeroStages extends Equatable {
  static const normalMode = 1;
  static const eliteMode = 2;
  static const secondsPerStamina = 360;

  final List<int> normalStars; // of every third point, the starred ones
  final List<int> eliteStars; // point 1 first
  final List<int> eliteRuns; // done today, point 1 first
  final int normalReached;
  final int eliteReached;
  final int stamina;
  final DateTime staminaAt;
  final (int, int)? lastSwept;

  const HeroStages({
    required this.normalStars,
    required this.eliteStars,
    this.eliteRuns = const [],
    required this.normalReached,
    required this.eliteReached,
    required this.stamina,
    required this.staminaAt,
    this.lastSwept,
  });

  int stars(int mode, int point) {
    if (point <= 0) return 0;
    if (mode == eliteMode) return eliteStars.elementAtOrNull(point - 1) ?? 0;
    if (point % 3 != 0) return 0;
    return normalStars.elementAtOrNull(point ~/ 3 - 1) ?? 0;
  }

  int runs(int point) =>
      point > 0 ? eliteRuns.elementAtOrNull(point - 1) ?? 0 : 0;

  bool passed(int mode, int point) =>
      point <= (mode == eliteMode ? eliteReached : normalReached);

  int staminaNow(DateTime now) {
    final seconds = now.difference(staminaAt).inSeconds;
    return seconds <= 0 ? stamina : stamina + seconds ~/ secondsPerStamina;
  }

  int staminaConfirmed(DateTime now) =>
      staminaNow(now.subtract(const Duration(seconds: secondsPerStamina)));

  HeroStages swept({
    required int mode,
    required int point,
    required int runs,
    required int stamina,
    required DateTime staminaAt,
  }) => HeroStages(
    normalStars: normalStars,
    eliteStars: eliteStars,
    eliteRuns: mode == eliteMode
        ? [
            for (var p = 1; p <= eliteStars.length; p++)
              p == point ? runs : this.runs(p),
          ]
        : eliteRuns,
    normalReached: normalReached,
    eliteReached: eliteReached,
    stamina: stamina,
    staminaAt: staminaAt,
    lastSwept: (mode, point),
  );

  HeroStages fought({
    required int stars,
    required int mode,
    required int record,
    required int stamina,
    required DateTime staminaAt,
  }) {
    final elite = mode == eliteMode;
    final reached = elite ? eliteReached : normalReached;
    final first = stars > 0 && record > reached;
    return HeroStages(
      normalStars: !elite && first && record % 3 == 0
          ? _put(normalStars, record ~/ 3 - 1, stars)
          : normalStars,
      eliteStars: elite && first
          ? _put(eliteStars, record - 1, stars)
          : eliteStars,
      eliteRuns: eliteRuns,
      normalReached: elite ? normalReached : max(normalReached, record),
      eliteReached: elite ? max(eliteReached, record) : eliteReached,
      stamina: stamina,
      staminaAt: staminaAt,
      lastSwept: lastSwept,
    );
  }

  static List<int> _put(List<int> all, int at, int value) => [
    for (final (i, old) in all.indexed) i == at ? value : old,
  ];

  @override
  List<Object?> get props => [
    normalStars,
    eliteStars,
    eliteRuns,
    normalReached,
    eliteReached,
    stamina,
    staminaAt,
    lastSwept,
  ];
}
