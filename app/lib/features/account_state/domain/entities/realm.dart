import 'package:equatable/equatable.dart';

class RealmState extends Equatable {
  final DateTime? openUntil; // null: no realm subscription seen
  final RealmMonster? monster; // null until the realm is loaded
  final List<int> team;
  final DateTime? lastHitAt;

  const RealmState({
    this.openUntil,
    this.monster,
    this.team = const [],
    this.lastHitAt,
  });

  bool isOpen(DateTime now) => openUntil?.isAfter(now) ?? false;

  RealmState copyWith({
    DateTime? openUntil,
    RealmMonster? monster,
    List<int>? team,
    DateTime? lastHitAt,
  }) => RealmState(
    openUntil: openUntil ?? this.openUntil,
    monster: monster ?? this.monster,
    team: team ?? this.team,
    lastHitAt: lastHitAt ?? this.lastHitAt,
  );

  @override
  List<Object?> get props => [openUntil, monster, team, lastHitAt];
}

class RealmMonster extends Equatable {
  static const fullHp = 100.0;

  final int id;
  final int level;
  final double hpPercent;
  final int serial;
  final int autoHits;

  const RealmMonster({
    required this.id,
    required this.level,
    required this.hpPercent,
    required this.serial,
    this.autoHits = 0,
  });

  bool get isSummoned => id != 0;
  bool get isDead => hpPercent <= 0;

  RealmMonster withHp(double hpPercent, int autoHits) => RealmMonster(
    id: id,
    level: level,
    hpPercent: hpPercent,
    serial: serial,
    autoHits: autoHits,
  );

  @override
  List<Object?> get props => [id, level, hpPercent, serial, autoHits];
}
