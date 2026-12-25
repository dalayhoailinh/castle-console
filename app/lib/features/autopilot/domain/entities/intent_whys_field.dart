part of 'intent.dart';

final class TroopsShort extends Why {
  final int kind;
  final int tier;
  final int owned;
  final int target;
  final bool fromBag;

  const TroopsShort(
    this.kind,
    this.tier,
    this.owned,
    this.target, {
    this.fromBag = false,
  });

  @override
  List<Object?> get props => [kind, tier, owned, target, fromBag];
}

final class SanctuaryWaiting extends Why {
  final int count;
  final int? power;

  const SanctuaryWaiting(this.count, {this.power});

  @override
  List<Object?> get props => [count, power];
}

final class AidWaiting extends Why {
  const AidWaiting();
}

final class TroopsInjured extends Why {
  final int count;
  final bool fromBag;

  const TroopsInjured(this.count, {this.fromBag = false});

  @override
  List<Object?> get props => [count, fromBag];
}

final class MaterialShort extends Why {
  final int buildId;
  final int toLevel;
  final int item;
  final int short;
  final int buying;

  const MaterialShort({
    required this.buildId,
    required this.toLevel,
    required this.item,
    required this.short,
    required this.buying,
  });

  @override
  List<Object?> get props => [buildId, toLevel, item, short, buying];
}

final class DailyGatherShort extends Why {
  final int need;

  const DailyGatherShort(this.need);

  @override
  List<Object?> get props => [need];
}

final class MineFree extends Why {
  final bool loadKnown;

  const MineFree({required this.loadKnown});

  @override
  List<Object?> get props => [loadKnown];
}

final class EnergyReady extends Why {
  final int points;

  const EnergyReady(this.points);

  @override
  List<Object?> get props => [points];
}

final class MonsterAlive extends Why {
  const MonsterAlive();
}

final class RealmMonsterGone extends Why {
  const RealmMonsterGone();
}

final class BeforeGathering extends Why {
  const BeforeGathering();
}

final class EnergyLow extends Why {
  final int points;

  const EnergyLow(this.points);

  @override
  List<Object?> get props => [points];
}

final class BeforeHunting extends Why {
  const BeforeHunting();
}

final class GearFree extends Why {
  const GearFree();
}

final class GearIdle extends Why {
  final int set;

  const GearIdle(this.set);

  @override
  List<Object?> get props => [set];
}

final class MapStale extends Why {
  const MapStale();
}

final class SlotFree extends Why {
  final int free;

  const SlotFree(this.free);

  @override
  List<Object?> get props => [free];
}

final class QuestWaiting extends Why {
  final int kind;
  final int left;

  const QuestWaiting(this.kind, this.left);

  @override
  List<Object?> get props => [kind, left];
}

final class QuestDone extends Why {
  final int kind;
  final bool byVip;

  const QuestDone(this.kind, {required this.byVip});

  @override
  List<Object?> get props => [kind, byVip];
}

final class QuestsRefresh extends Why {
  final int kind;

  const QuestsRefresh(this.kind);

  @override
  List<Object?> get props => [kind];
}
