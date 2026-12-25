part of 'account_change.dart';

final class ResourcesLoaded extends CastleChange {
  final Map<ResourceKind, Resource> resources;

  const ResourcesLoaded(this.resources);
}

final class ResourceChanged extends CastleChange {
  final ResourceKind kind;
  final Resource resource;

  const ResourceChanged(this.kind, this.resource);
}

final class RoleLoaded extends CastleChange {
  final int gems;
  final int stamina;
  final int? power;
  final int? vipLevel;
  final int? vipPoints;
  final Energy? energy;
  final int? castleZone;
  final int? castlePoint;
  final int? leaderHero;
  final MysteryBox? mysteryBox;
  final DailyPlays? plays;
  final HeroStages? stages;
  final HeroQueues? heroQueues;
  final DateTime? marketGiftDay;
  final int? lordLevel;
  final int? heroExpPool;
  final Duration? clockOffset; // server clock minus this computer's

  const RoleLoaded({
    required this.gems,
    required this.stamina,
    this.power,
    this.vipLevel,
    this.vipPoints,
    this.energy,
    this.castleZone,
    this.castlePoint,
    this.leaderHero,
    this.mysteryBox,
    this.plays,
    this.stages,
    this.heroQueues,
    this.marketGiftDay,
    this.lordLevel,
    this.heroExpPool,
    this.clockOffset,
  });
}

final class FreeGiftSeen extends CastleChange {
  final FreeGift gift;
  final DateTime day;

  const FreeGiftSeen(this.gift, this.day);
}

final class FreeGiftTaken extends CastleChange {
  final FreeGift gift;
  final DateTime day;
  final int gems;
  final Map<int, int> items;

  const FreeGiftTaken(
    this.gift,
    this.day, {
    this.gems = 0,
    this.items = const {},
  });
}

final class GemsChanged extends CastleChange {
  final int gems;

  const GemsChanged(this.gems);
}

final class PowerChanged extends CastleChange {
  final int power;

  const PowerChanged(this.power);
}

final class BuffsLoaded extends CastleChange {
  final List<Buff> buffs;

  const BuffsLoaded(this.buffs);
}

final class BuffEnded extends CastleChange {
  final int buffId;

  const BuffEnded(this.buffId);
}

final class BuildingsLoaded extends CastleChange {
  final List<Building> buildings;

  const BuildingsLoaded(this.buildings);
}

final class QueueRented extends CastleChange {
  final DateTime until;

  const QueueRented(this.until);
}

final class AccountVersionLoaded extends CastleChange {
  final int version;
  final int sub;

  const AccountVersionLoaded(this.version, this.sub);
}

final class FurnitureLoaded extends CastleChange {
  final Map<(int, int), List<int>> levels;

  const FurnitureLoaded(this.levels);
}

final class FurnitureUpgraded extends CastleChange {
  static const everySlot = 255;

  final int x;
  final int y;
  final int slot;
  final int level;
  final Map<ResourceKind, int> stocks;

  const FurnitureUpgraded({
    required this.x,
    required this.y,
    required this.slot,
    required this.level,
    required this.stocks,
  });
}

final class FurnitureRefused extends CastleChange {
  final int x;
  final int y;
  final int code;

  const FurnitureRefused({
    required this.x,
    required this.y,
    required this.code,
  });
}

final class BuildQueuesLoaded extends CastleChange {
  final List<BuildQueue> queues;

  const BuildQueuesLoaded(this.queues);
}

final class BuildBegun extends CastleChange {
  final int queueIndex;
  final BuildQueue queue;
  final Map<ResourceKind, int> stocks;
  final Map<int, int> usedItems;

  const BuildBegun({
    required this.queueIndex,
    required this.queue,
    required this.stocks,
    required this.usedItems,
  });
}

final class BuildCompleted extends CastleChange {
  final int queueIndex;
  final Building building;
  final Map<ResourceKind, int> stocks;
  final Map<int, int> itemTotals;

  const BuildCompleted({
    required this.queueIndex,
    required this.building,
    this.stocks = const {},
    this.itemTotals = const {},
  });
}

final class BagPartLoaded extends CastleChange {
  final bool first;
  final Map<int, int> items;

  const BagPartLoaded({required this.first, required this.items});
}

// an item's new total, not a delta
final class ItemQuantityChanged extends CastleChange {
  final int itemId;
  final int quantity;
  final int? vipPointsTotal;
  final int? vipLevel;
  final int? energy;
  final DateTime? energyAt;
  final Map<int, int> gainedItems;

  const ItemQuantityChanged(
    this.itemId,
    this.quantity, {
    this.vipPointsTotal,
    this.vipLevel,
    this.energy,
    this.energyAt,
    this.gainedItems = const {},
  });
}

final class SoldiersLoaded extends CastleChange {
  final SoldierGrid soldiers;

  const SoldiersLoaded(this.soldiers);
}

final class TalentsAdded extends CastleChange {
  final int unspent;
  final Map<int, int> levels;

  const TalentsAdded(this.unspent, this.levels);
}

final class CargoLoaded extends CastleChange {
  final CargoShip ship;

  const CargoLoaded(this.ship);
}
