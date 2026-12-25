import 'package:equatable/equatable.dart';

class Familiar extends Equatable {
  final int id;
  final int level;
  final int exp;
  final int stage; // Enhance 0..2
  final List<int> skillLevels; // by skill slot

  const Familiar({
    required this.id,
    required this.level,
    required this.exp,
    required this.stage,
    this.skillLevels = const [0, 0, 0, 0],
  });

  @override
  List<Object?> get props => [id, level, exp, stage, skillLevels];
}

class FamiliarTraining extends Equatable {
  final int slot;
  final int familiar;
  final DateTime begin;
  final int seconds;
  final List<int> heroes;

  const FamiliarTraining({
    required this.slot,
    required this.familiar,
    required this.begin,
    required this.seconds,
    required this.heroes,
  });

  DateTime get endsAt => begin.add(Duration(seconds: seconds));

  @override
  List<Object?> get props => [slot, familiar, begin, seconds, heroes];
}

class PactCraft extends Equatable {
  final int recipe;
  final int count;
  final DateTime begin;
  final int seconds;

  const PactCraft({
    required this.recipe,
    required this.count,
    required this.begin,
    required this.seconds,
  });

  DateTime get endsAt => begin.add(Duration(seconds: seconds));

  @override
  List<Object?> get props => [recipe, count, begin, seconds];
}

class FamiliarPromotion extends Equatable {
  final int familiar;
  final DateTime begin;
  final int seconds;

  const FamiliarPromotion({
    required this.familiar,
    required this.begin,
    required this.seconds,
  });

  DateTime get endsAt => begin.add(Duration(seconds: seconds));

  @override
  List<Object?> get props => [familiar, begin, seconds];
}

class FamiliarState extends Equatable {
  final List<Familiar>? list;
  final FamiliarTraining? training;
  final PactCraft? craft;
  final bool craftKnown;
  final Map<int, DateTime>? cooldowns; // skill -> ready again at
  final FamiliarPromotion? promotion;
  final bool promotionKnown;

  const FamiliarState({
    this.list,
    this.training,
    this.craft,
    this.craftKnown = false,
    this.cooldowns,
    this.promotion,
    this.promotionKnown = false,
  });

  FamiliarState copyWith({
    List<Familiar>? list,
    FamiliarTraining? training,
    bool clearTraining = false,
    Map<int, DateTime>? cooldowns,
  }) => FamiliarState(
    list: list ?? this.list,
    training: clearTraining ? null : training ?? this.training,
    craft: craft,
    craftKnown: craftKnown,
    cooldowns: cooldowns ?? this.cooldowns,
    promotion: promotion,
    promotionKnown: promotionKnown,
  );

  FamiliarState withPromotion(FamiliarPromotion? promotion) => FamiliarState(
    list: list,
    training: training,
    craft: craft,
    craftKnown: craftKnown,
    cooldowns: cooldowns,
    promotion: promotion,
    promotionKnown: true,
  );

  FamiliarState withCraft(PactCraft? craft) => FamiliarState(
    list: list,
    training: training,
    craft: craft,
    craftKnown: true,
    cooldowns: cooldowns,
    promotion: promotion,
    promotionKnown: promotionKnown,
  );

  @override
  List<Object?> get props => [
    list,
    training,
    craft,
    craftKnown,
    cooldowns,
    promotion,
    promotionKnown,
  ];
}
