import 'package:equatable/equatable.dart';

import 'resources.dart';

class TimedQuest extends Equatable {
  static const waiting = 0;
  static const collected = 1;
  static const ready = 2;
  static const running = 3;

  final int index;
  final int id;
  final int quality;
  final int item;
  final int state;

  const TimedQuest({
    required this.index,
    required this.id,
    required this.quality,
    required this.item,
    required this.state,
  });

  TimedQuest withState(int value) => TimedQuest(
    index: index,
    id: id,
    quality: quality,
    item: item,
    state: value,
  );

  @override
  List<Object?> get props => [index, id, quality, item, state];
}

class TimedQuests extends Equatable {
  static const admin = 1;
  static const guild = 2;

  final int kind;
  final DateTime? refreshAt;
  final DateTime? endsAt;
  final List<TimedQuest> quests;

  const TimedQuests({
    required this.kind,
    required this.quests,
    this.refreshAt,
    this.endsAt,
  });

  TimedQuest? get running =>
      quests.where((q) => q.state == TimedQuest.running).firstOrNull;

  int get left => quests.where((q) => q.state != TimedQuest.collected).length;

  TimedQuests withQuest(int index, int state, {DateTime? endsAt}) =>
      TimedQuests(
        kind: kind,
        refreshAt: refreshAt,
        endsAt: endsAt ?? (state == TimedQuest.running ? this.endsAt : null),
        quests: [
          for (final q in quests) q.index == index ? q.withState(state) : q,
        ],
      );

  @override
  List<Object?> get props => [kind, refreshAt, endsAt, quests];
}

class VipQuest extends Equatable {
  static const every = Duration(hours: 1);

  final int collected;
  final DateTime? lastAt;

  const VipQuest({required this.collected, this.lastAt});

  @override
  List<Object?> get props => [collected, lastAt];
}

class MysteryBox extends Equatable {
  final DateTime? nextAt;
  final int openedToday;
  final int nextItem;

  const MysteryBox({this.nextAt, this.openedToday = 0, this.nextItem = 0});

  @override
  List<Object?> get props => [nextAt, openedToday, nextItem];
}

// Daily quests: id -> progress
class DailyQuests extends Equatable {
  static const collected = -1;

  final int points;
  final int chests; // bit per milestone chest taken
  final Map<int, int> progress;
  final Map<int, int> goals;

  const DailyQuests({
    required this.points,
    required this.chests,
    required this.progress,
    this.goals = const {},
  });

  List<int> get done => [
    for (final MapEntry(key: id, value: p) in progress.entries)
      if (p != collected && goals[id] != null && p >= goals[id]!) id,
  ];

  bool isOpen(int id) => progress.containsKey(id) && progress[id] != collected;

  DailyQuests withProgress(int id, int value) => DailyQuests(
    points: points,
    chests: chests,
    progress: {...progress, id: value},
    goals: goals,
  );

  // the prize takes every done quest at once
  DailyQuests collect(int newPoints) => DailyQuests(
    points: newPoints,
    chests: chests,
    progress: {
      for (final MapEntry(key: id, value: p) in progress.entries)
        id: done.contains(id) ? collected : p,
    },
    goals: goals,
  );

  @override
  List<Object?> get props => [points, chests, progress, goals];
}

class SignIn extends Equatable {
  static const day = Duration(days: 1);

  final DateTime? endsAt;
  final DateTime? lastAt;
  final int total;

  const SignIn({required this.total, this.endsAt, this.lastAt});

  bool canSign(DateTime now) =>
      (endsAt == null || now.isBefore(endsAt!)) &&
      (lastAt == null || !now.isBefore(lastAt!.add(day)));

  @override
  List<Object?> get props => [endsAt, lastAt, total];
}

class DailyPlays extends Equatable {
  static const elite = 0;
  static const normal = 1;
  static const _eliteUsed = 1;
  static const _normalUsed = 2;
  static const _eliteUnlocked = 1 << 9;

  final int prizeFlags;
  final int labyrinth;
  final bool tycoonUsed;
  final bool tycoonBoard;
  final List<int> tycoonChests;
  final bool labyrinthBoard;
  final int labyrinthRuns;
  final Map<int, int> blessed;
  final int gameDaysSinceLogin;

  const DailyPlays({
    required this.prizeFlags,
    required this.labyrinth,
    required this.tycoonUsed,
    this.tycoonBoard = false,
    this.tycoonChests = const [],
    this.labyrinthBoard = false,
    this.labyrinthRuns = 0,
    this.blessed = const {},
    this.gameDaysSinceLogin = 0,
  });

  int? get blessedLabyrinth =>
      [normal, elite].where((mode) => (blessed[mode] ?? 0) > 0).firstOrNull;

  int? get freeLabyrinth => prizeFlags & _eliteUnlocked != 0
      ? (labyrinth & _eliteUsed == 0 ? elite : null)
      : (labyrinth & _normalUsed == 0 ? normal : null);

  DailyPlays copyWith({
    int? labyrinth,
    bool? tycoonUsed,
    bool? tycoonBoard,
    List<int>? tycoonChests,
    bool? labyrinthBoard,
    int? labyrinthRuns,
    Map<int, int>? blessed,
    int? day,
  }) => DailyPlays(
    prizeFlags: prizeFlags,
    labyrinth: labyrinth ?? this.labyrinth,
    tycoonUsed: tycoonUsed ?? this.tycoonUsed,
    tycoonBoard: tycoonBoard ?? this.tycoonBoard,
    tycoonChests: tycoonChests ?? this.tycoonChests,
    labyrinthBoard: labyrinthBoard ?? this.labyrinthBoard,
    labyrinthRuns: labyrinthRuns ?? this.labyrinthRuns,
    blessed: blessed ?? this.blessed,
    gameDaysSinceLogin: day ?? gameDaysSinceLogin,
  );

  @override
  List<Object?> get props => [
    prizeFlags,
    labyrinth,
    tycoonUsed,
    tycoonBoard,
    tycoonChests,
    labyrinthBoard,
    labyrinthRuns,
    blessed,
    gameDaysSinceLogin,
  ];
}

class CargoOffer extends Equatable {
  final int item;
  final int count;
  final ResourceKind? pay;
  final int payAmount;
  final int stars;

  const CargoOffer({
    required this.item,
    required this.count,
    required this.pay,
    required this.payAmount,
    required this.stars,
  });

  @override
  List<Object?> get props => [item, count, pay, payAmount, stars];
}

class CargoShip extends Equatable {
  final List<CargoOffer> offers;
  final int traded;
  final DateTime resetAt;
  final Set<int> unknownSlots;

  const CargoShip({
    required this.offers,
    required this.traded,
    required this.resetAt,
    this.unknownSlots = const {},
  });

  bool isOpen(int slot) =>
      traded & (1 << slot) == 0 && !unknownSlots.contains(slot);

  CargoShip afterTrade(int status) => CargoShip(
    offers: offers,
    traded: status,
    resetAt: resetAt,
    unknownSlots: {
      ...unknownSlots,
      for (var slot = 0; slot < offers.length; slot++)
        if (traded & (1 << slot) != 0 && status & (1 << slot) == 0) slot,
    },
  );

  @override
  List<Object?> get props => [offers, traded, resetAt, unknownSlots];
}

class FestSlot extends Equatable {
  final int key;
  final int difficulty;

  const FestSlot(this.key, this.difficulty);

  @override
  List<Object?> get props => [key, difficulty];
}

class GuildFest extends Equatable {
  static const board = 0;
  static const solo = 1;

  final int turns;
  final int? error;
  final List<FestSlot?>? cells;
  final List<FestSlot?> solos;
  final FestSlot? current;
  final int pos;
  final int kind;
  final int progress;
  final DateTime? endsAt;
  final bool done;
  final int boardsReceived;

  const GuildFest({
    this.turns = 0,
    this.error,
    this.cells,
    this.solos = const [],
    this.current,
    this.pos = 0,
    this.kind = 0,
    this.progress = 0,
    this.endsAt,
    this.done = false,
    this.boardsReceived = 0,
  });

  GuildFest withBoard(int turns, int error, List<FestSlot?> cells) => GuildFest(
    turns: turns,
    error: error,
    cells: cells,
    solos: solos,
    current: current,
    pos: pos,
    kind: kind,
    progress: progress,
    endsAt: endsAt,
    done: done,
    boardsReceived: boardsReceived + 1,
  );

  GuildFest withMission({
    required int turns,
    required FestSlot? current,
    required int pos,
    required int kind,
    required int progress,
    required DateTime? endsAt,
    required List<FestSlot?> solos,
  }) => GuildFest(
    turns: turns,
    error: error,
    cells: cells,
    solos: solos,
    current: current,
    pos: pos,
    kind: kind,
    progress: progress,
    endsAt: endsAt,
    boardsReceived: boardsReceived,
  );

  GuildFest withProgress(int progress, {bool done = false}) => GuildFest(
    turns: turns,
    error: error,
    cells: cells,
    solos: solos,
    current: current,
    pos: pos,
    kind: kind,
    progress: progress,
    endsAt: endsAt,
    done: done || this.done,
    boardsReceived: boardsReceived,
  );

  GuildFest finished() => GuildFest(
    turns: turns,
    error: error,
    solos: solos,
    boardsReceived: boardsReceived,
  );

  @override
  List<Object?> get props => [
    turns,
    error,
    cells,
    solos,
    current,
    pos,
    kind,
    progress,
    endsAt,
    done,
    boardsReceived,
  ];
}

enum FreeGift {
  market,
  forge,
  relic;

  // The game: free again a whole day later
  static bool ready(DateTime day, DateTime now) =>
      !now.isBefore(day.add(const Duration(days: 1)));
}

class QuestState extends Equatable {
  final TimedQuests? admin;
  final TimedQuests? guild;
  final VipQuest? vip;
  final MysteryBox? mysteryBox;
  final DailyQuests? daily;
  final SignIn? signIn;
  final DailyPlays? plays;
  final CargoShip? cargo;
  final GuildFest? fest;
  final Map<FreeGift, DateTime> gifts;

  const QuestState({
    this.admin,
    this.guild,
    this.vip,
    this.mysteryBox,
    this.daily,
    this.signIn,
    this.plays,
    this.cargo,
    this.fest,
    this.gifts = const {},
  });

  TimedQuests? of(int kind) => kind == TimedQuests.admin ? admin : guild;

  QuestState withTimed(TimedQuests list) => QuestState(
    admin: list.kind == TimedQuests.admin ? list : admin,
    guild: list.kind == TimedQuests.guild ? list : guild,
    vip: vip,
    mysteryBox: mysteryBox,
    daily: daily,
    signIn: signIn,
    plays: plays,
    cargo: cargo,
    fest: fest,
    gifts: gifts,
  );

  QuestState copyWith({
    VipQuest? vip,
    MysteryBox? mysteryBox,
    DailyQuests? daily,
    SignIn? signIn,
    DailyPlays? plays,
    CargoShip? cargo,
    GuildFest? fest,
    Map<FreeGift, DateTime>? gifts,
  }) => QuestState(
    admin: admin,
    guild: guild,
    vip: vip ?? this.vip,
    mysteryBox: mysteryBox ?? this.mysteryBox,
    daily: daily ?? this.daily,
    signIn: signIn ?? this.signIn,
    plays: plays ?? this.plays,
    cargo: cargo ?? this.cargo,
    fest: fest ?? this.fest,
    gifts: gifts ?? this.gifts,
  );

  @override
  List<Object?> get props => [
    admin,
    guild,
    vip,
    mysteryBox,
    daily,
    signIn,
    plays,
    cargo,
    fest,
    gifts,
  ];
}
