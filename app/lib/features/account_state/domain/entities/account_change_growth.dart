part of 'account_change.dart';

final class FamiliarsLoaded extends GrowthChange {
  final List<Familiar> list;

  const FamiliarsLoaded(this.list);
}

// null = the slot is idle
final class FamiliarTrainingLoaded extends GrowthChange {
  final FamiliarTraining? training;

  const FamiliarTrainingLoaded(this.training);
}

final class FamiliarPromotionLoaded extends GrowthChange {
  final FamiliarPromotion? promotion;
  final Map<int, int> items;

  const FamiliarPromotionLoaded(this.promotion, {this.items = const {}});
}

final class FamiliarPromoted extends GrowthChange {
  final int familiar;
  final int stage;
  final Map<int, int> items;

  const FamiliarPromoted({
    required this.familiar,
    required this.stage,
    required this.items,
  });
}

final class FamiliarCooldownsLoaded extends GrowthChange {
  final Map<int, DateTime> cooldowns;

  const FamiliarCooldownsLoaded(this.cooldowns);
}

final class FamiliarSkillUsed extends GrowthChange {
  final int skill;
  final DateTime readyAt;
  final Map<int, int> items;

  const FamiliarSkillUsed({
    required this.skill,
    required this.readyAt,
    required this.items,
  });
}

final class FamiliarTrained extends GrowthChange {
  const FamiliarTrained();
}

// null = idle; stocks after paying
final class PactCraftLoaded extends GrowthChange {
  final PactCraft? craft;
  final Map<ResourceKind, int> stocks;

  const PactCraftLoaded(this.craft, {this.stocks = const {}});
}

final class PactCrafted extends GrowthChange {
  final int item;
  final int quantity;

  const PactCrafted(this.item, this.quantity);
}

final class FestBoardLoaded extends GrowthChange {
  final int turns;
  final int error;
  final List<FestSlot?> cells;

  const FestBoardLoaded({
    required this.turns,
    required this.error,
    required this.cells,
  });
}

final class FestMissionLoaded extends GrowthChange {
  final int turns;
  final FestSlot? current;
  final int pos;
  final int kind;
  final int progress;
  final DateTime? endsAt;
  final List<FestSlot?> solos;

  const FestMissionLoaded({
    required this.turns,
    required this.current,
    required this.pos,
    required this.kind,
    required this.progress,
    required this.endsAt,
    required this.solos,
  });
}

final class FestProgressed extends GrowthChange {
  final int? progress; // null = done
  const FestProgressed(this.progress);
}

final class FestFinished extends GrowthChange {
  const FestFinished();
}

final class CargoTraded extends GrowthChange {
  final int status;
  final int item;
  final int count;
  final ResourceKind? pay;
  final int left;

  const CargoTraded(this.status, this.item, this.count, this.pay, this.left);
}

final class ResearchStarted extends GrowthChange {
  final int id;
  final int level;
  final int seconds; // after every bonus; 0 = done at once
  final DateTime endsAt;
  final Map<ResourceKind, int> stocks;

  const ResearchStarted({
    required this.id,
    required this.level,
    required this.seconds,
    required this.endsAt,
    required this.stocks,
  });
}

final class ResearchDone extends GrowthChange {
  final int id;
  final int level;
  final Map<int, int> items;

  const ResearchDone(this.id, this.level, {required this.items});
}

final class TrainingStarted extends GrowthChange {
  final Training training;
  final Map<ResourceKind, int> stocks;

  const TrainingStarted(this.training, this.stocks);
}

final class SoldiersAdded extends GrowthChange {
  final int kind;
  final int tier;
  final int quantity;
  final Resource food;

  const SoldiersAdded({
    required this.kind,
    required this.tier,
    required this.quantity,
    required this.food,
  });
}

final class TrainingLoaded extends GrowthChange {
  final Training training;

  const TrainingLoaded(this.training);
}

final class HospitalLoaded extends GrowthChange {
  final Hospital hospital;

  const HospitalLoaded(this.hospital);
}

final class SanctuaryLoaded extends GrowthChange {
  final SoldierGrid instant;
  final SoldierGrid divine;
  final SanctuaryPower? power;

  const SanctuaryLoaded(this.instant, this.divine, {this.power});
}

final class SanctuaryPowerChanged extends GrowthChange {
  final SanctuaryPower power;

  const SanctuaryPowerChanged(this.power);
}

final class SanctuaryRisen extends GrowthChange {
  final SoldierGrid soldiers;
  final bool paid;

  const SanctuaryRisen(this.soldiers, {required this.paid});
}

final class AidSeen extends GrowthChange {
  final bool waiting;

  const AidSeen({required this.waiting});
}

final class AidTaken extends GrowthChange {
  final Map<ResourceKind, int> stocks;

  const AidTaken(this.stocks);
}

final class InjuredChanged extends GrowthChange {
  final SoldierGrid injured;

  const InjuredChanged(this.injured);
}

final class HealingStarted extends GrowthChange {
  final SoldierGrid healing;
  final DateTime? endsAt;

  const HealingStarted(this.healing, this.endsAt);
}

final class HealingDone extends GrowthChange {
  final SoldierGrid soldiers;

  const HealingDone(this.soldiers);
}

final class WallLoaded extends GrowthChange {
  final Wall wall;

  const WallLoaded(this.wall);
}

final class TrapsLoaded extends GrowthChange {
  final int traps;

  const TrapsLoaded(this.traps);
}

final class TrapRepairLoaded extends GrowthChange {
  final int damaged;
  final int repairing;

  const TrapRepairLoaded({required this.damaged, required this.repairing});
}

final class ShelterLoaded extends GrowthChange {
  final int troops;

  const ShelterLoaded(this.troops);
}

final class ResearchLoaded extends GrowthChange {
  final ResearchState research;

  const ResearchLoaded(this.research);
}

final class TalentsLoaded extends GrowthChange {
  final TalentState talents;

  const TalentsLoaded(this.talents);
}
