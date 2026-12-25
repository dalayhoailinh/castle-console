import 'package:equatable/equatable.dart';

class ArenaHero extends Equatable {
  final int id;
  final int level;
  final int rank;
  final int star;

  const ArenaHero({
    required this.id,
    required this.level,
    required this.rank,
    required this.star,
  });

  @override
  List<Object?> get props => [id, level, rank, star];
}

class ArenaTarget extends Equatable {
  final String name;
  final int place;
  final List<ArenaHero> heroes;

  const ArenaTarget({
    required this.name,
    required this.place,
    required this.heroes,
  });

  @override
  List<Object?> get props => [name, place, heroes];
}

class ArenaState extends Equatable {
  static const fightsPerDay = 5;

  final int place;
  final List<int> defense; // 5 hero ids, 0 = empty
  final int foughtToday;
  final DateTime? lastFight;
  final int prizeGems;
  final List<ArenaTarget> targets;
  final bool lostLastFight;
  final bool refreshed;
  final bool opened; // the opponents came this login
  final List<int> topics; // this week's, 0 = none

  const ArenaState({
    required this.place,
    required this.defense,
    required this.foughtToday,
    this.lastFight,
    this.prizeGems = 0,
    this.targets = const [],
    this.lostLastFight = false,
    this.refreshed = false,
    this.opened = false,
    this.topics = const [],
  });

  ArenaState copyWith({
    int? place,
    List<int>? defense,
    int? foughtToday,
    DateTime? lastFight,
    int? gems,
    List<ArenaTarget>? targets,
    bool? lost,
    bool? refreshed,
    bool? opened,
  }) => ArenaState(
    place: place ?? this.place,
    defense: defense ?? this.defense,
    foughtToday: foughtToday ?? this.foughtToday,
    lastFight: lastFight ?? this.lastFight,
    prizeGems: gems ?? prizeGems,
    targets: targets ?? this.targets,
    lostLastFight: lost ?? lostLastFight,
    refreshed: refreshed ?? this.refreshed,
    opened: opened ?? this.opened,
    topics: topics,
  );

  @override
  List<Object?> get props => [
    place,
    defense,
    foughtToday,
    lastFight,
    prizeGems,
    targets,
    lostLastFight,
    refreshed,
    opened,
    topics,
  ];
}
