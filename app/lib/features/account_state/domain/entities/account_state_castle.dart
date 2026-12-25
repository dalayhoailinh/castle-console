part of 'account_state.dart';

extension on AccountState {
  Map<int, int>? _gain(Map<int, int> items) => switch (bag) {
    final had? => _added(had, items),
    null => null,
  };

  Map<int, int> _added(Map<int, int> had, Map<int, int> items) => {
    ...had,
    for (final MapEntry(key: item, value: n) in items.entries)
      item: (had[item] ?? 0) + n,
  };

  AccountState _castle(CastleChange change) => switch (change) {
    ResourcesLoaded(:final resources) => _copy(
      resources: {...this.resources, ...resources},
    ),
    ResourceChanged(:final kind, :final resource) => _copy(
      resources: {...resources, kind: resource},
    ),
    RoleLoaded(:final energy) => _copy(
      quests: quests.copyWith(
        mysteryBox: change.mysteryBox,
        plays: change.plays,
        gifts: switch (change.marketGiftDay) {
          final day? => {...quests.gifts, FreeGift.market: day},
          null => null,
        },
      ),
      energy: energy,
      castleZone: change.castleZone,
      castlePoint: change.castlePoint,
      gems: change.gems,
      power: change.power,
      vipLevel: change.vipLevel,
      vipPoints: change.vipPoints,
      stamina: change.stamina,
      heroStages: change.stages,
      heroQueues: change.heroQueues,
      lordLevel: change.lordLevel,
      leaderHero: change.leaderHero,
      heroExpPool: change.heroExpPool,
      adventure: switch (change.clockOffset) {
        final offset? => adventure.withClock(offset),
        null => null,
      },
    ),
    GemsChanged(:final gems) => _copy(gems: gems),
    FreeGiftSeen(:final gift, :final day) => _copy(
      quests: quests.copyWith(gifts: {...quests.gifts, gift: day}),
    ),
    FreeGiftTaken(:final gift, :final day, :final items) => _copy(
      quests: quests.copyWith(gifts: {...quests.gifts, gift: day}),
      gems: switch (gems) {
        final had? => had + change.gems,
        null => null,
      },
      bag: _gain(items),
    ),
    PowerChanged(:final power) => _copy(power: power),
    BuffsLoaded(:final buffs) => _copy(buffs: buffs, buffsKnown: true),
    BuffEnded(:final buffId) => _copy(
      buffs: [
        for (final buff in buffs)
          if (buff.buffId != buffId) buff,
      ],
    ),
    BuildingsLoaded(:final buildings) => _copy(buildings: buildings),
    BuildQueuesLoaded(:final queues) => _copy(buildQueues: queues),
    FurnitureLoaded(:final levels) => _copy(
      furniture: {
        ...furniture,
        for (final MapEntry(:key, :value) in levels.entries)
          key: FurnitureLevels(value),
      },
    ),
    FurnitureUpgraded(
      :final x,
      :final y,
      :final slot,
      :final level,
      :final stocks,
    ) =>
      _copy(
        furniture: _withFurniture(x, y, slot, level),
        resources: _withStocks(stocks),
      ),
    FurnitureRefused() => this,
    QueueRented(:final until) => _copy(buildQueues: _rentedTo(until)),
    AccountVersionLoaded(:final version, :final sub) => _copy(
      buildTable: version == 0 ? 0 : (sub == 2 ? 2 : 1),
    ),
    BuildBegun(
      :final queueIndex,
      :final queue,
      :final stocks,
      :final usedItems,
    ) =>
      _copy(
        buildQueues: _withQueue(queueIndex, queue),
        resources: _withStocks(stocks),
        bag: _usedUp(usedItems),
      ),
    BuildCompleted(
      :final queueIndex,
      :final building,
      :final stocks,
      :final itemTotals,
    ) =>
      _copy(
        buildings: _withBuilding(building),
        buildQueues: _withQueue(queueIndex, null),
        resources: _withStocks(stocks),
        bag: bag == null || itemTotals.isEmpty ? bag : {...bag!, ...itemTotals},
      ),
    BagPartLoaded(:final first, :final items) => _copy(
      bag: {...(first ? const <int, int>{} : bag ?? const {}), ...items},
    ),
    ItemQuantityChanged(:final itemId, :final quantity) => _copy(
      vipPoints: change.vipPointsTotal,
      vipLevel: change.vipLevel,
      energy: switch ((energy, change.energy, change.energyAt)) {
        (final e?, final points?, final at?) => Energy(
          points: points,
          recoveredAt: at,
          msPerPoint: e.msPerPoint,
        ),
        _ => energy,
      },
      bag: _added({
        for (final MapEntry(:key, :value)
            in (bag ?? const <int, int>{}).entries)
          if (key != itemId) key: value,
        if (quantity > 0) itemId: quantity,
      }, change.gainedItems),
    ),
    SoldiersLoaded(:final soldiers) => _copy(
      army: army.copyWith(soldiers: soldiers),
    ),
    CargoLoaded(:final ship) => _copy(quests: quests.copyWith(cargo: ship)),
    TalentsAdded(:final unspent, :final levels) => switch (talents) {
      null => this,
      final t => _copy(
        talents: TalentState(
          levels: {...t.levels, ...levels},
          unspent: unspent,
        ),
      ),
    },
  };
}
