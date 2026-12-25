import 'package:equatable/equatable.dart';

import '../../../account_state/domain/entities/hero.dart';

class HeroForm extends Equatable {
  static const fullGear = 63; // all six pieces

  final int level;
  final int rank;
  final int star;
  final int mask;

  const HeroForm(this.level, this.rank, this.star, this.mask);

  HeroForm.of(OwnedHero hero)
    : this(hero.level, hero.enhance, hero.star, hero.equipMask);

  bool get geared => mask & fullGear == fullGear;

  @override
  List<Object?> get props => [level, rank, star, mask];
}

class FightResult {
  static const won = 1;

  final List<int> ends;
  final int waves;
  final int heroesDead;
  final int enemiesLeft;
  final int ticks;

  const FightResult({
    required this.ends,
    required this.waves,
    required this.heroesDead,
    this.enemiesLeft = 0,
    required this.ticks,
  });

  // Bot Score: win, waves, kills, alive, fast
  int get score =>
      (isWin ? 10000000000 : 0) +
      ends.where((end) => end == won).length * 100000000 -
      enemiesLeft * 1000000 +
      (5 - heroesDead) * 100000 -
      ticks;

  bool get isWin =>
      ends.length == waves && ends.every((end) => end == FightResult.won);

  // 0 dead: 3 stars, up to 2: 2, else 1
  int get stars => !isWin
      ? 0
      : heroesDead == 0
      ? 3
      : heroesDead <= 2
      ? 2
      : 1;
}

class FightStart {
  final int result;
  final int battleId;

  const FightStart({required this.result, required this.battleId});
}
