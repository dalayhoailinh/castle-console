import 'package:equatable/equatable.dart';

import 'army.dart';
import 'lord_fate.dart';

class March extends Equatable {
  static const camping = 1;
  static const gathering = 2;
  static const attackMarching = 5;
  static const gatherMarching = 7;
  static const huntMarching = 9;
  static const huntSlot = 8;
  static const realmGatherMarching = 34;
  static const realmGathering = 35;
  static const realmGatherReturn = 36;
  static const realmHuntMarching = 37;
  static const realmHuntRetreat = 39;

  final int slot;
  final int kind;
  final int troops;
  final SoldierGrid soldiers;
  final int zone;
  final int point;
  final DateTime? begin;
  final DateTime endsAt;
  final int maxLoad;
  final int pointKind; // 1..5 = mines
  final int pointLevel;
  final int? loot;
  final bool fromMarchList;

  const March({
    required this.slot,
    required this.kind,
    required this.troops,
    this.soldiers = const {},
    required this.zone,
    required this.point,
    this.begin,
    required this.endsAt,
    this.maxLoad = 0,
    this.pointKind = 0,
    this.pointLevel = 0,
    this.loot,
    this.fromMarchList = false,
  });

  static const _homewardKinds = {14, 15, 16, 17, 20, 23, 24, 25, 26, 36};

  bool get isGathering => kind == gathering || kind == realmGathering;

  bool get bringsTroopsBack =>
      isGathering ||
      kind == attackMarching ||
      kind == gatherMarching ||
      kind == realmGatherMarching ||
      _homewardKinds.contains(kind);

  // only these can be called back
  bool get recallable => kind >= 1 && kind <= 4;
  bool get isInRealm => kind >= realmGatherMarching && kind <= realmHuntRetreat;
  bool get usesHeroes =>
      slot == huntSlot ||
      (kind >= realmHuntMarching && kind <= realmHuntRetreat);

  int? carried(DateTime now) {
    final begin = this.begin;
    if (!isGathering || begin == null || maxLoad == 0) return loot;
    final total = endsAt.difference(begin).inSeconds;
    if (total <= 0) return maxLoad;
    return maxLoad * now.difference(begin).inSeconds.clamp(0, total) ~/ total;
  }

  March copyWith({
    int? kind,
    DateTime? begin,
    DateTime? endsAt,
    int? capacity,
    int? loot,
  }) => March(
    slot: slot,
    kind: kind ?? this.kind,
    troops: troops,
    soldiers: soldiers,
    zone: zone,
    point: point,
    begin: begin ?? this.begin,
    endsAt: endsAt ?? this.endsAt,
    maxLoad: capacity ?? maxLoad,
    pointKind: pointKind,
    pointLevel: pointLevel,
    loot: loot ?? this.loot,
    fromMarchList: fromMarchList,
  );

  @override
  List<Object?> get props => [
    slot,
    kind,
    troops,
    soldiers,
    zone,
    point,
    begin,
    endsAt,
    maxLoad,
    pointKind,
    pointLevel,
    loot,
    fromMarchList,
  ];
}

class WatchLine extends Equatable {
  final int lineId;
  final int kind;
  final DateTime arrivesAt;
  final int? slot;

  const WatchLine({
    required this.lineId,
    required this.kind,
    required this.arrivesAt,
    this.slot,
  });

  WatchLine arriving(DateTime at) =>
      WatchLine(lineId: lineId, kind: kind, arrivesAt: at, slot: slot);

  @override
  List<Object?> get props => [lineId, kind, arrivesAt, slot];
}

class Prison extends Equatable {
  final int prisoners;
  final int highestLevel;

  const Prison({required this.prisoners, required this.highestLevel});

  @override
  List<Object?> get props => [prisoners, highestLevel];
}

class ReportMeta extends Equatable {
  final int id;
  final bool isRead;
  final int kind;

  const ReportMeta({
    required this.id,
    required this.isRead,
    required this.kind,
  });

  @override
  List<Object?> get props => [id, isRead, kind];
}

enum ReportKind { scout, combat, monster, gather }

class ReportSummary extends Equatable {
  final ReportKind kind;
  final int id;
  final DateTime at;
  final int zone;
  final int point;
  final String lord;
  final String? defender;
  final int? result;
  final int? monsterId;
  final int? monsterLevel;
  final int? pointKind;
  final int? pointLevel;
  final int? amount;
  final int? healthBefore;
  final int? healthAfter;
  final int? healthMax;
  final int? comboHits;
  final int? comboScale; // their damage bonus, 1/10000
  final int? actions;

  const ReportSummary({
    required this.kind,
    required this.id,
    required this.at,
    required this.zone,
    required this.point,
    this.lord = '',
    this.defender,
    this.result,
    this.monsterId,
    this.monsterLevel,
    this.pointKind,
    this.pointLevel,
    this.amount,
    this.healthBefore,
    this.healthAfter,
    this.healthMax,
    this.comboHits,
    this.comboScale,
    this.actions,
  });

  @override
  List<Object?> get props => [
    kind,
    id,
    at,
    zone,
    point,
    lord,
    defender,
    result,
    monsterId,
    monsterLevel,
    pointKind,
    pointLevel,
    amount,
    healthBefore,
    healthAfter,
    healthMax,
    comboHits,
    comboScale,
    actions,
  ];
}

class MapTile extends Equatable {
  static const resourceKinds = {1, 2, 3, 4, 5, 6, 7, 15, 16};

  final int zone;
  final int point;
  final int kind;
  final int? level;
  final int? left;
  final double rate; // taken per second; 0 = nobody
  final DateTime? gatherBegin;
  final String gatherer;
  final String gathererTag;
  final String owner;
  final String ownerTag;
  final int? kingdom;
  final int? monster;
  final double? health; // monster, percent

  const MapTile({
    required this.zone,
    required this.point,
    required this.kind,
    this.level,
    this.left,
    this.rate = 0,
    this.gatherBegin,
    this.gatherer = '',
    this.gathererTag = '',
    this.owner = '',
    this.ownerTag = '',
    this.kingdom,
    this.monster,
    this.health,
  });

  int? leftAt(DateTime now) {
    final left = this.left;
    final begin = gatherBegin;
    if (left == null || begin == null || rate <= 0) return left;
    final seconds = now.difference(begin).inSeconds;
    if (seconds <= 0) return left;
    final taken = (rate * seconds).floor();
    return taken < left ? left - taken : 0;
  }

  MapTile withGather(MapTile update) => MapTile(
    zone: zone,
    point: point,
    kind: kind,
    level: level,
    left: update.left,
    rate: update.rate,
    gatherBegin: update.gatherBegin,
    gatherer: update.gatherer,
    gathererTag: update.gathererTag,
  );

  MapTile withHealth(double percent) => MapTile(
    zone: zone,
    point: point,
    kind: kind,
    level: level,
    monster: monster,
    health: percent,
  );

  @override
  List<Object?> get props => [
    zone,
    point,
    kind,
    level,
    left,
    rate,
    gatherBegin,
    gatherer,
    gathererTag,
    owner,
    ownerTag,
    kingdom,
    monster,
    health,
  ];
}

class MapLine extends Equatable {
  final int id;
  final String owner;
  final String ownerTag;
  final int kingdom;
  final (int, int) from;
  final (int, int) to;
  final DateTime begin;
  final int seconds;

  const MapLine({
    required this.id,
    required this.owner,
    required this.ownerTag,
    required this.kingdom,
    required this.from,
    required this.to,
    required this.begin,
    required this.seconds,
  });

  DateTime get end => begin.add(Duration(seconds: seconds));

  double progress(DateTime now) {
    if (seconds <= 0) return 1;
    final done = now.difference(begin).inMilliseconds / (seconds * 1000);
    return done.clamp(0, 1).toDouble();
  }

  @override
  List<Object?> get props => [
    id,
    owner,
    ownerTag,
    kingdom,
    from,
    to,
    begin,
    seconds,
  ];
}

class LoadSample extends Equatable {
  final SoldierGrid soldiers;
  final int capacity;
  final bool fromMarchList;

  const LoadSample(this.soldiers, this.capacity, {this.fromMarchList = false});

  @override
  List<Object?> get props => [soldiers, capacity, fromMarchList];
}

class TripSample extends Equatable {
  final double distance;
  final int seconds;
  final SoldierGrid soldiers;

  const TripSample(this.distance, this.seconds, this.soldiers);

  @override
  List<Object?> get props => [distance, seconds, soldiers];
}

class MapState extends Equatable {
  static const keptLoads = 8;

  final List<March>? marches;
  final Prison? prison;
  final LordFate lord;
  final List<WatchLine> watchLines;
  final bool watchKnown;
  final List<ReportMeta>? reportMeta;
  final List<ReportSummary> reports;
  final int attacks;
  final Map<(int, int), MapTile> tiles;
  final Map<int, MapLine> lines;
  final Set<int> scannedZones;
  final int? marchSlots;
  final List<LoadSample> loads;
  final List<int>? huntHeroes;
  final List<TripSample> trips;

  const MapState({
    this.marches,
    this.prison,
    this.lord = const LordAtHome(),
    this.watchLines = const [],
    this.watchKnown = false,
    this.reportMeta,
    this.reports = const [],
    this.attacks = 0,
    this.tiles = const {},
    this.lines = const {},
    this.scannedZones = const {},
    this.marchSlots,
    this.loads = const [],
    this.huntHeroes,
    this.trips = const [],
  });

  MapState copyWith({
    List<March>? marches,
    Prison? prison,
    LordFate? lord,
    List<WatchLine>? watchLines,
    bool? watchKnown,
    List<ReportMeta>? reportMeta,
    List<ReportSummary>? reports,
    int? attacks,
    Map<(int, int), MapTile>? tiles,
    Map<int, MapLine>? lines,
    Set<int>? scannedZones,
    int? marchSlots,
    List<LoadSample>? loads,
    List<int>? huntHeroes,
    List<TripSample>? trips,
  }) => MapState(
    marches: marches ?? this.marches,
    prison: prison ?? this.prison,
    lord: lord ?? this.lord,
    watchLines: watchLines ?? this.watchLines,
    watchKnown: watchKnown ?? this.watchKnown,
    reportMeta: reportMeta ?? this.reportMeta,
    reports: reports ?? this.reports,
    attacks: attacks ?? this.attacks,
    tiles: tiles ?? this.tiles,
    lines: lines ?? this.lines,
    scannedZones: scannedZones ?? this.scannedZones,
    marchSlots: marchSlots ?? this.marchSlots,
    loads: loads ?? this.loads,
    huntHeroes: huntHeroes ?? this.huntHeroes,
    trips: trips ?? this.trips,
  );

  MapState withTrip(TripSample? trip) {
    if (trip == null) return this;
    final all = [...trips, trip];
    return copyWith(
      trips: all.length > keptLoads ? all.sublist(all.length - keptLoads) : all,
    );
  }

  MapState withLoads(Iterable<LoadSample> added) {
    final all = [...loads, ...added];
    return copyWith(
      loads: all.length > keptLoads ? all.sublist(all.length - keptLoads) : all,
    );
  }

  @override
  List<Object?> get props => [
    marches,
    prison,
    lord,
    watchLines,
    watchKnown,
    reportMeta,
    reports,
    attacks,
    tiles,
    lines,
    scannedZones,
    marchSlots,
    loads,
    huntHeroes,
    trips,
  ];
}
