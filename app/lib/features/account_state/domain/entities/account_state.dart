import 'package:equatable/equatable.dart';

import '../../../../core/utils/coordinates.dart';
import 'account_change.dart';
import 'adventure.dart';
import 'arena.dart';
import 'army.dart';
import 'familiars.dart';
import 'hero.dart';
import 'hero_stages.dart';
import 'lord_gear.dart';
import 'quests.dart';
import 'realm.dart';
import 'research.dart';
import 'social.dart';
import 'world.dart';
import 'resources.dart';

export 'resources.dart';

part 'account_state_adventure.dart';
part 'account_state_castle.dart';
part 'account_state_growth.dart';
part 'account_state_world.dart';
part 'account_state_social.dart';
part 'account_state_quests.dart';

// A shield log row: end 0 = still running
class ShieldLogEntry extends Equatable {
  final int itemId;
  final DateTime begin;
  final DateTime? end;

  const ShieldLogEntry({required this.itemId, required this.begin, this.end});

  @override
  List<Object?> get props => [itemId, begin, end];
}

class Building extends Equatable {
  final int x;
  final int y;
  final int buildId;
  final int level;

  const Building({
    required this.x,
    required this.y,
    required this.buildId,
    required this.level,
  });

  @override
  List<Object?> get props => [x, y, buildId, level];
}

class FurnitureLevels extends Equatable {
  final List<int> slots; // 7 levels
  final int allRaisedTo;

  const FurnitureLevels(this.slots, {this.allRaisedTo = 0});

  int level(int slot, int unlock) {
    final had = slots.elementAtOrNull(slot) ?? 0;
    return unlock <= allRaisedTo && allRaisedTo > had ? allRaisedTo : had;
  }

  @override
  List<Object?> get props => [slots, allRaisedTo];
}

enum BuildQueueKind { none, construct, deconstruct, convert }

class BuildQueue extends Equatable {
  final BuildQueueKind kind;
  final int x;
  final int y;
  final int buildId;
  final int level;
  final DateTime endsAt;
  final DateTime? rentedUntil; // second queue only

  const BuildQueue({
    required this.kind,
    required this.x,
    required this.y,
    required this.buildId,
    required this.level,
    required this.endsAt,
    this.rentedUntil,
  });

  static final idle = BuildQueue(
    kind: BuildQueueKind.none,
    x: 0,
    y: 0,
    buildId: 0,
    level: 0,
    endsAt: DateTime.fromMillisecondsSinceEpoch(0),
  );

  bool get isBusy => kind != BuildQueueKind.none && buildId != 0;

  BuildQueue withRent(DateTime? until) => BuildQueue(
    kind: kind,
    x: x,
    y: y,
    buildId: buildId,
    level: level,
    endsAt: endsAt,
    rentedUntil: until,
  );

  @override
  List<Object?> get props => [kind, x, y, buildId, level, endsAt, rentedUntil];
}

class AccountState extends Equatable {
  final Map<ResourceKind, Resource> resources;
  final int? gems;
  final int? power;
  final int? vipLevel;
  final int? vipPoints;
  final int? stamina;
  final List<Buff> buffs;
  final Energy? energy;
  final OtherResources other;
  final int? castleZone;
  final int? castlePoint;
  final bool buffsKnown;
  final List<ShieldLogEntry>? shieldLog;
  final List<Building>? buildings;
  final Map<(int, int), FurnitureLevels> furniture;
  final int buildTable;
  final List<BuildQueue> buildQueues;
  final Map<int, int>? bag; // item id -> quantity; null until the bag arrives
  final ArmyState army;
  final ResearchState? research;
  final TalentState? talents;
  final List<OwnedHero>? heroes;
  final List<int>? defenderHeroIds;
  final GearState gear;
  final MapState map;
  final RealmState realm;
  final AdventureState adventure;
  final SocialState social;
  final QuestState quests;
  final FamiliarState familiars;
  final HeroStages? heroStages;
  final HeroQueues? heroQueues;
  final HeroGacha? heroGacha;
  final int? lordLevel;
  final int? leaderHero;
  final int? heroExpPool;
  final ArenaState? arena;

  const AccountState({
    this.resources = const {},
    this.gems,
    this.power,
    this.vipLevel,
    this.vipPoints,
    this.stamina,
    this.buffs = const [],
    this.energy,
    this.other = const OtherResources(),
    this.castleZone,
    this.castlePoint,
    this.buffsKnown = false,
    this.shieldLog,
    this.buildings,
    this.furniture = const {},
    this.buildTable = 0,
    this.buildQueues = const [],
    this.bag,
    this.army = const ArmyState(),
    this.research,
    this.talents,
    this.heroes,
    this.defenderHeroIds,
    this.gear = const GearState(),
    this.map = const MapState(),
    this.realm = const RealmState(),
    this.adventure = const AdventureState(),
    this.social = const SocialState(),
    this.quests = const QuestState(),
    this.familiars = const FamiliarState(),
    this.heroStages,
    this.heroQueues,
    this.heroGacha,
    this.lordLevel,
    this.leaderHero,
    this.heroExpPool,
    this.arena,
  });

  bool get isEmpty => this == const AccountState();

  Set<int> awayHeroes(DateTime now) => {
    if (leaderHero case final id? when map.lord.isAway(now)) id,
  };

  List<BuildQueue> _rentedTo(DateTime until) => [
    buildQueues.elementAtOrNull(0) ?? BuildQueue.idle,
    (buildQueues.elementAtOrNull(1) ?? BuildQueue.idle).withRent(until),
  ];

  List<BuildQueue> _withQueue(int index, BuildQueue? queue) {
    if (index < 0 || index > 1) return buildQueues;
    final next = [
      for (var i = 0; i < 2; i++)
        i < buildQueues.length ? buildQueues[i] : BuildQueue.idle,
    ];
    next[index] = (queue ?? BuildQueue.idle).withRent(next[index].rentedUntil);
    return next;
  }

  SoldierGrid? _without(SoldierGrid sent) {
    final soldiers = army.soldiers;
    if (soldiers == null) return null;
    return {
      for (final MapEntry(key: cell, value: count) in soldiers.entries)
        if (count > (sent[cell] ?? 0)) cell: count - (sent[cell] ?? 0),
    };
  }

  TripSample? _trip(March march) {
    final zone = castleZone;
    final point = castlePoint;
    final begin = march.begin;
    if (zone == null || point == null || begin == null) return null;
    if (march.isInRealm || march.kind == March.attackMarching) return null;
    return TripSample(
      marchDistance((zone, point), (march.zone, march.point)),
      march.endsAt.difference(begin).inSeconds,
      march.soldiers,
    );
  }

  AccountState _sampled(int slot) {
    final m = map.marches?.where((m) => m.slot == slot).firstOrNull;
    if (m == null || m.maxLoad == 0 || m.soldiers.isEmpty) return this;
    return _copy(
      map: map.withLoads([
        LoadSample(m.soldiers, m.maxLoad, fromMarchList: m.fromMarchList),
      ]),
    );
  }

  AccountState _march(int slot, March Function(March) change) => _copy(
    map: map.copyWith(
      marches: [
        for (final m in map.marches ?? const <March>[])
          if (m.slot == slot) change(m) else m,
      ],
    ),
  );

  Map<ResourceKind, Resource> _withStocks(Map<ResourceKind, int> stocks) => {
    ...resources,
    for (final MapEntry(key: kind, value: stock) in stocks.entries)
      kind: Resource(stock: stock, perHour: resources[kind]?.perHour ?? 0),
  };

  List<Building>? _withBuilding(Building building) {
    final list = buildings;
    if (list == null) return null;
    bool same(Building b) => b.x == building.x && b.y == building.y;
    return [
      for (final b in list) same(b) ? building : b,
      if (!list.any(same)) building,
    ];
  }

  Map<(int, int), FurnitureLevels> _withFurniture(
    int x,
    int y,
    int slot,
    int level,
  ) {
    final had = furniture[(x, y)] ?? const FurnitureLevels([]);
    return {
      ...furniture,
      (x, y): slot == FurnitureUpgraded.everySlot
          ? FurnitureLevels(
              had.slots,
              allRaisedTo: level > had.allRaisedTo ? level : had.allRaisedTo,
            )
          : FurnitureLevels([
              for (var s = 0; s < 7; s++)
                s == slot ? level : had.slots.elementAtOrNull(s) ?? 0,
            ], allRaisedTo: had.allRaisedTo),
    };
  }

  Map<int, int>? _usedUp(Map<int, int> used) {
    final current = bag;
    if (current == null || used.isEmpty) return current;
    return {
      ...current,
      for (final MapEntry(key: id, value: n) in used.entries)
        id: (current[id] ?? 0) - n < 0 ? 0 : (current[id] ?? 0) - n,
    };
  }

  AccountState _timed(int kind, TimedQuests Function(TimedQuests) change) {
    final list = quests.of(kind);
    if (list == null) return this;
    return _copy(quests: quests.withTimed(change(list)));
  }

  AccountState apply(AccountChange change, {DateTime? at}) {
    final next = _applied(change);
    if (at == null || identical(next.resources, resources)) return next;
    return next._copy(
      resources: {
        for (final MapEntry(key: kind, value: r) in next.resources.entries)
          kind: identical(r, resources[kind])
              ? r
              : Resource(stock: r.stock, perHour: r.perHour, toldAt: at),
      },
    );
  }

  AccountState drainedTo(DateTime now) => _copy(
    resources: resources.map((kind, r) => MapEntry(kind, r.drainedTo(now))),
  );

  AccountState _applied(AccountChange change) => switch (change) {
    CastleChange() => _castle(change),
    GrowthChange() => _growth(change),
    WorldChange() => _world(change),
    SocialChange() => _social(change),
    QuestChange() => _quests(change),
    AdventureChange() => _adventure(change),
  };

  static Map<int, MapLine> _lines(
    Map<int, MapLine> known,
    List<MapLine> added,
    List<int> gone,
  ) {
    if (added.isEmpty && gone.isEmpty) return known;
    final all = {...known, for (final l in added) l.id: l}
      ..removeWhere((id, _) => gone.contains(id));
    DateTime? newest;
    for (final l in all.values) {
      if (newest == null || l.begin.isAfter(newest)) newest = l.begin;
    }
    if (newest == null) return all;
    final cut = newest.subtract(const Duration(hours: 1));
    return all..removeWhere((_, l) => l.end.isBefore(cut));
  }

  static List<GuildGift> _newestFirst(List<GuildGift> gifts) =>
      gifts..sort((a, b) => b.receivedAt.compareTo(a.receivedAt));

  List<OwnedHero>? _withHero(int id, OwnedHero Function(OwnedHero) change) =>
      heroes == null
      ? null
      : [for (final h in heroes!) h.heroId == id ? change(h) : h];

  AccountState _copy({
    Map<ResourceKind, Resource>? resources,
    int? gems,
    int? power,
    int? vipLevel,
    int? vipPoints,
    int? stamina,
    List<Buff>? buffs,
    Energy? energy,
    OtherResources? other,
    int? castleZone,
    int? castlePoint,
    bool? buffsKnown,
    List<ShieldLogEntry>? shieldLog,
    List<Building>? buildings,
    Map<(int, int), FurnitureLevels>? furniture,
    int? buildTable,
    List<BuildQueue>? buildQueues,
    Map<int, int>? bag,
    ArmyState? army,
    ResearchState? research,
    TalentState? talents,
    List<OwnedHero>? heroes,
    List<int>? defenders,
    GearState? gear,
    MapState? map,
    RealmState? realm,
    AdventureState? adventure,
    SocialState? social,
    QuestState? quests,
    FamiliarState? familiars,
    HeroStages? heroStages,
    HeroQueues? heroQueues,
    HeroGacha? heroGacha,
    int? lordLevel,
    int? leaderHero,
    int? heroExpPool,
    ArenaState? arena,
  }) => AccountState(
    resources: resources ?? this.resources,
    gems: gems ?? this.gems,
    power: power ?? this.power,
    vipLevel: vipLevel ?? this.vipLevel,
    vipPoints: vipPoints ?? this.vipPoints,
    stamina: stamina ?? this.stamina,
    buffs: buffs ?? this.buffs,
    energy: energy ?? this.energy,
    other: other ?? this.other,
    castleZone: castleZone ?? this.castleZone,
    castlePoint: castlePoint ?? this.castlePoint,
    buffsKnown: buffsKnown ?? this.buffsKnown,
    shieldLog: shieldLog ?? this.shieldLog,
    buildings: buildings ?? this.buildings,
    furniture: furniture ?? this.furniture,
    buildTable: buildTable ?? this.buildTable,
    buildQueues: buildQueues ?? this.buildQueues,
    bag: bag ?? this.bag,
    army: army ?? this.army,
    research: research ?? this.research,
    talents: talents ?? this.talents,
    heroes: heroes ?? this.heroes,
    defenderHeroIds: defenders ?? defenderHeroIds,
    gear: gear ?? this.gear,
    map: map ?? this.map,
    realm: realm ?? this.realm,
    adventure: adventure ?? this.adventure,
    social: social ?? this.social,
    quests: quests ?? this.quests,
    familiars: familiars ?? this.familiars,
    heroStages: heroStages ?? this.heroStages,
    heroQueues: heroQueues ?? this.heroQueues,
    heroGacha: heroGacha ?? this.heroGacha,
    lordLevel: lordLevel ?? this.lordLevel,
    leaderHero: leaderHero ?? this.leaderHero,
    heroExpPool: heroExpPool ?? this.heroExpPool,
    arena: arena ?? this.arena,
  );

  @override
  List<Object?> get props => [
    resources,
    gems,
    power,
    vipLevel,
    vipPoints,
    stamina,
    buffs,
    buffsKnown,
    energy,
    other,
    castleZone,
    castlePoint,
    shieldLog,
    buildings,
    furniture,
    buildTable,
    buildQueues,
    bag,
    army,
    research,
    talents,
    heroes,
    defenderHeroIds,
    gear,
    map,
    realm,
    adventure,
    social,
    quests,
    familiars,
    heroStages,
    heroQueues,
    heroGacha,
    arena,
    lordLevel,
    leaderHero,
    heroExpPool,
  ];
}
