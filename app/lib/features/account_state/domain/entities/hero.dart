import 'package:equatable/equatable.dart';

class OwnedHero extends Equatable {
  final int heroId;
  final int level;
  final int exp;
  final int enhance;
  final int star;
  final int equipMask; // bit i = gear slot i worn
  final List<int> skills;

  const OwnedHero({
    required this.heroId,
    required this.level,
    required this.exp,
    required this.enhance,
    required this.star,
    required this.equipMask,
    required this.skills,
  });

  OwnedHero copyWith({
    int? level,
    int? exp,
    int? enhance,
    int? star,
    int? equipMask,
  }) => OwnedHero(
    heroId: heroId,
    level: level ?? this.level,
    exp: exp ?? this.exp,
    enhance: enhance ?? this.enhance,
    star: star ?? this.star,
    equipMask: equipMask ?? this.equipMask,
    skills: skills,
  );

  int get equipped {
    var count = 0;
    for (var m = equipMask; m != 0; m &= m - 1) {
      count++;
    }
    return count;
  }

  @override
  List<Object?> get props => [
    heroId,
    level,
    exp,
    enhance,
    star,
    equipMask,
    skills,
  ];
}

class HeroQueue extends Equatable {
  final int hero;
  final DateTime begin;
  final int seconds;

  const HeroQueue({
    required this.hero,
    required this.begin,
    required this.seconds,
  });

  DateTime get endsAt => begin.add(Duration(seconds: seconds));

  @override
  List<Object?> get props => [hero, begin, seconds];
}

class HeroQueues extends Equatable {
  final HeroQueue? rank;
  final HeroQueue? star;

  const HeroQueues({this.rank, this.star});

  HeroQueues withRank(HeroQueue? queue) => HeroQueues(rank: queue, star: star);

  HeroQueues withStar(HeroQueue? queue) => HeroQueues(rank: rank, star: queue);

  @override
  List<Object?> get props => [rank, star];
}

class HeroGacha extends Equatable {
  static const freePerDay = 5;

  final int freeUsed;
  final DateTime resetAt;
  final DateTime nextFreeAt;

  const HeroGacha({
    required this.freeUsed,
    required this.resetAt,
    required this.nextFreeAt,
  });

  bool freeReady(DateTime now) =>
      !now.isBefore(resetAt) ||
      (freeUsed < freePerDay && !now.isBefore(nextFreeAt));

  @override
  List<Object?> get props => [freeUsed, resetAt, nextFreeAt];
}
