import 'package:equatable/equatable.dart';

// (troop kind 0..3, tier 1..5) -> quantity; zeros left out
typedef SoldierGrid = Map<(int, int), int>;

class Training extends Equatable {
  final int kind; // 0..3
  final int tier; // 1..5
  final int quantity;
  final DateTime? endsAt; // null = idle

  const Training({
    required this.kind,
    required this.tier,
    required this.quantity,
    this.endsAt,
  });

  bool get isBusy => endsAt != null && quantity != 0;

  @override
  List<Object?> get props => [kind, tier, quantity, endsAt];
}

class Hospital extends Equatable {
  final SoldierGrid injured;
  final SoldierGrid healing;
  final DateTime? healingEndsAt;

  const Hospital({
    required this.injured,
    required this.healing,
    this.healingEndsAt,
  });

  Hospital withInjured(SoldierGrid injured) => Hospital(
    injured: injured,
    healing: healing,
    healingEndsAt: healingEndsAt,
  );

  Hospital withHealing(SoldierGrid healing, DateTime? endsAt) =>
      Hospital(injured: injured, healing: healing, healingEndsAt: endsAt);

  Hospital healed() => Hospital(
    injured: {
      for (final MapEntry(key: cell, value: count) in injured.entries)
        if (count - (healing[cell] ?? 0) > 0)
          cell: count - (healing[cell] ?? 0),
    },
    healing: const {},
  );

  @override
  List<Object?> get props => [injured, healing, healingEndsAt];
}

class Wall extends Equatable {
  final int now;
  final int max;

  const Wall({required this.now, required this.max});

  @override
  List<Object?> get props => [now, max];
}

class SanctuaryPower extends Equatable {
  final int stock;
  final int perHour;
  final DateTime since;

  const SanctuaryPower(this.stock, this.perHour, this.since);

  int at(DateTime now) {
    final seconds = now.difference(since).inSeconds;
    return seconds <= 0 ? stock : stock + perHour * seconds ~/ 3600;
  }

  @override
  List<Object?> get props => [stock, perHour, since];
}

class Sanctuary extends Equatable {
  // Thần Lực a soldier costs, tier 1 first
  static const powerCost = [1, 2, 3, 5, 10];

  final SoldierGrid instant;
  final SoldierGrid divine;
  final SanctuaryPower? power;

  const Sanctuary({
    this.instant = const {},
    this.divine = const {},
    this.power,
  });

  Sanctuary copyWith({
    SoldierGrid? instant,
    SoldierGrid? divine,
    SanctuaryPower? power,
  }) => Sanctuary(
    instant: instant ?? this.instant,
    divine: divine ?? this.divine,
    power: power ?? this.power,
  );

  int powerNow(DateTime now) {
    final cap = divine.entries.fold(
      0,
      (sum, e) => sum + e.value * powerCost[e.key.$2 - 1],
    );
    return (power?.at(now) ?? 0).clamp(0, cap);
  }

  Sanctuary risen(SoldierGrid before, SoldierGrid after) => copyWith(
    divine: {
      for (final MapEntry(key: cell, value: count) in divine.entries)
        if (count - (after[cell] ?? 0) + (before[cell] ?? 0) case final left
            when left > 0)
          cell: left,
    },
  );

  @override
  List<Object?> get props => [instant, divine, power];
}

class ArmyState extends Equatable {
  final SoldierGrid? soldiers;
  final Training? training;
  final Hospital? hospital;
  final Wall? wall;
  final int? traps;
  final int? trapsDamaged;
  final int? trapsRepairing;
  final int? sheltered;
  final Sanctuary? sanctuary;
  final bool aidWaiting;

  const ArmyState({
    this.soldiers,
    this.training,
    this.hospital,
    this.wall,
    this.traps,
    this.trapsDamaged,
    this.trapsRepairing,
    this.sheltered,
    this.sanctuary,
    this.aidWaiting = false,
  });

  ArmyState copyWith({
    SoldierGrid? soldiers,
    Training? training,
    Hospital? hospital,
    Wall? wall,
    int? traps,
    int? trapsDamaged,
    int? trapsRepairing,
    int? sheltered,
    Sanctuary? sanctuary,
    bool? aidWaiting,
  }) => ArmyState(
    soldiers: soldiers ?? this.soldiers,
    training: training ?? this.training,
    hospital: hospital ?? this.hospital,
    wall: wall ?? this.wall,
    traps: traps ?? this.traps,
    trapsDamaged: trapsDamaged ?? this.trapsDamaged,
    trapsRepairing: trapsRepairing ?? this.trapsRepairing,
    sheltered: sheltered ?? this.sheltered,
    sanctuary: sanctuary ?? this.sanctuary,
    aidWaiting: aidWaiting ?? this.aidWaiting,
  );

  @override
  List<Object?> get props => [
    soldiers,
    training,
    hospital,
    wall,
    traps,
    trapsDamaged,
    trapsRepairing,
    sheltered,
    sanctuary,
    aidWaiting,
  ];
}
