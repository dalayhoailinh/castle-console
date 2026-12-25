part of 'intent.dart';

final class FamiliarIdle extends Why {
  const FamiliarIdle();

  @override
  List<Object?> get props => [];
}

final class FamiliarTrainingOver extends Why {
  const FamiliarTrainingOver();

  @override
  List<Object?> get props => [];
}

final class PactWorkshopIdle extends Why {
  const PactWorkshopIdle();

  @override
  List<Object?> get props => [];
}

final class HeroGearReady extends Why {
  final int hero;
  final int rank;

  const HeroGearReady(this.hero, this.rank);

  @override
  List<Object?> get props => [hero, rank];
}

final class FamiliarPromoteReady extends Why {
  final int souls;
  final int need;

  const FamiliarPromoteReady(this.souls, this.need);

  @override
  List<Object?> get props => [souls, need];
}

final class SkillReady extends Why {
  const SkillReady();

  @override
  List<Object?> get props => [];
}

final class FreeDrawReady extends Why {
  final int used;

  const FreeDrawReady(this.used);

  @override
  List<Object?> get props => [used];
}

final class GearInBag extends Why {
  final int hero;
  final int item;

  const GearInBag(this.hero, this.item);

  @override
  List<Object?> get props => [hero, item];
}

final class HeroQueueAlmostDone extends Why {
  final int freeMinutes;

  const HeroQueueAlmostDone(this.freeMinutes);

  @override
  List<Object?> get props => [freeMinutes];
}

final class HeroLevelWanted extends Why {
  final int hero;
  final int level;
  final int target;
  final int pool;
  final int need;

  const HeroLevelWanted(
    this.hero,
    this.level,
    this.target,
    this.pool,
    this.need,
  );

  @override
  List<Object?> get props => [hero, level, target, pool, need];
}

final class StageChosen extends Why {
  const StageChosen();

  @override
  List<Object?> get props => [];
}

final class MedalsWanted extends Why {
  final int hero;
  final int have;
  final int need;

  const MedalsWanted(this.hero, this.have, this.need);

  @override
  List<Object?> get props => [hero, have, need];
}

final class TrophyWanted extends Why {
  final int hero;
  final int gear;
  final int item;

  const TrophyWanted(this.hero, this.gear, this.item);

  @override
  List<Object?> get props => [hero, gear, item];
}

final class PactInBag extends Why {
  const PactInBag();

  @override
  List<Object?> get props => [];
}

final class FestBoardDue extends Why {
  final bool first;

  const FestBoardDue({required this.first});

  @override
  List<Object?> get props => [first];
}

final class FestTurnFree extends Why {
  final int turns;
  final int points;

  const FestTurnFree(this.turns, this.points);

  @override
  List<Object?> get props => [turns, points];
}

final class FestMissionDone extends Why {
  final int key;

  const FestMissionDone(this.key);

  @override
  List<Object?> get props => [key];
}

final class VipWanted extends Why {
  final int level;
  final int target;

  const VipWanted(this.level, this.target);

  @override
  List<Object?> get props => [level, target];
}

final class CoinsOver extends Why {
  final int coins;
  final int max;

  const CoinsOver(this.coins, this.max);

  @override
  List<Object?> get props => [coins, max];
}

final class QueueSlow extends Why {
  final int type;
  final Duration left;

  const QueueSlow(this.type, this.left);

  @override
  List<Object?> get props => [type, left];
}

final class MailsUnread extends Why {
  final int count;

  const MailsUnread(this.count);

  @override
  List<Object?> get props => [count];
}

final class DailyDone extends Why {
  final int count;
  final int points;

  const DailyDone(this.count, this.points);

  @override
  List<Object?> get props => [count, points];
}

final class BagItem extends Why {
  final bool vip;

  const BagItem({required this.vip});

  @override
  List<Object?> get props => [vip];
}
