import 'dart:math';

import 'package:equatable/equatable.dart';

abstract final class AdventureDay {
  static const cycleSeconds = 2400;
  static const nightSeconds = 599; // a cycle starts with the night

  static bool isNight(DateTime server) => _intoCycle(server) < nightSeconds;

  static Duration untilShift(DateTime server) {
    final into = _intoCycle(server);
    final shiftAt = into < nightSeconds ? nightSeconds : cycleSeconds;
    return Duration(seconds: shiftAt - into);
  }

  static int _intoCycle(DateTime time) =>
      time.millisecondsSinceEpoch ~/
      Duration.millisecondsPerSecond %
      cycleSeconds;
}

enum AdventureHours {
  allDay,
  dayOnly,
  nightOnly;

  bool allows(DateTime server) => switch (this) {
    allDay => true,
    dayOnly => !AdventureDay.isNight(server),
    nightOnly => AdventureDay.isNight(server),
  };
}

enum AdventureKind {
  fortress(doneStage: 2),
  raid(doneStage: 4),
  rescue(doneStage: 2),
  deliver(doneStage: 2),
  seed(doneStage: 6),
  treasure(doneStage: 3),
  conch(doneStage: 1);

  final int doneStage; // a point at this stage is finished

  const AdventureKind({required this.doneStage});
}

sealed class AdventureStatus extends Equatable {
  const AdventureStatus();

  @override
  List<Object?> get props => [];
}

final class AdventureReady extends AdventureStatus {
  const AdventureReady();
}

final class AdventureWaiting extends AdventureStatus {
  final Duration left;

  const AdventureWaiting(this.left);

  @override
  List<Object?> get props => [left];
}

final class AdventureMarching extends AdventureStatus {
  const AdventureMarching();
}

final class AdventureGrowing extends AdventureStatus {
  final Duration left;

  const AdventureGrowing(this.left);

  @override
  List<Object?> get props => [left];
}

final class AdventureBloomed extends AdventureStatus {
  const AdventureBloomed();
}

final class AdventureMonsterFlower extends AdventureStatus {
  const AdventureMonsterFlower();
}

final class AdventureHarvesting extends AdventureStatus {
  const AdventureHarvesting();
}

final class AdventureRaidPending extends AdventureStatus {
  final Duration left;

  const AdventureRaidPending(this.left);

  @override
  List<Object?> get props => [left];
}

final class AdventureRaidComing extends AdventureStatus {
  final Duration left;

  const AdventureRaidComing(this.left);

  @override
  List<Object?> get props => [left];
}

final class AdventureDone extends AdventureStatus {
  const AdventureDone();
}

class AdventureQuest extends Equatable {
  static const _marching = 1;
  static const _seedSprouted = 2;
  static const _seedFlower = 3;
  static const _seedMonster = 4;
  static const _seedHarvesting = 5;
  static const _raidPending = 2;
  static const _raidComing = 3;
  static const raidHitWindow = Duration(seconds: 30);
  static const monsterQuality = 6;

  final int serverSerial;
  final AdventureKind kind;
  final AdventureHours hours;
  final List<int> stages;
  final List<int> colors;
  final int special;
  final int? rightAnswer;
  final DateTime? growsUntil;
  final DateTime? raidAt;
  final int lossesSinceLogin;
  final int quality;

  const AdventureQuest({
    required this.serverSerial,
    required this.kind,
    required this.hours,
    required this.stages,
    this.colors = const [],
    this.special = 0,
    this.rightAnswer,
    this.growsUntil,
    this.raidAt,
    this.lossesSinceLogin = 0,
    this.quality = 0,
  });

  bool get isDone => stages.contains(kind.doneStage);

  bool get isMonster => kind == AdventureKind.seed && quality == monsterQuality;

  bool canHunt(DateTime server) {
    if (!isMonster) return false;
    final status = statusAt(server);
    return status is AdventureBloomed || status is AdventureMonsterFlower;
  }

  int get rewardPoint => switch (kind) {
    AdventureKind.deliver ||
    AdventureKind.treasure => max(0, stages.indexOf(kind.doneStage)),
    _ => 0,
  };

  // Point and choice the game's button sends; null: not now
  ({int point, int choice})? startAt(DateTime server) {
    final status = statusAt(server);
    if (status is! AdventureReady && status is! AdventureBloomed) return null;
    if (isMonster && status is AdventureBloomed) return null;
    return switch (kind) {
      AdventureKind.rescue ||
      AdventureKind.seed ||
      AdventureKind.raid => (point: 0, choice: 0),
      AdventureKind.conch => switch (rightAnswer) {
        final answer? => (point: 0, choice: answer),
        null => null,
      },
      AdventureKind.deliver => _spyPoint(),
      AdventureKind.treasure => _treasurePoint(),
      AdventureKind.fortress => null,
    };
  }

  ({int point, int choice})? _treasurePoint() {
    if (special >= stages.length || stages[special] != 0) return null;
    return (point: special, choice: 0);
  }

  ({int point, int choice})? _spyPoint() {
    final spies = [
      for (var i = 0; i < colors.length; i++)
        if (colors[i] == special) i,
    ];
    if (spies.length != 1 || stages[spies.single] != 0) return null;
    return (point: spies.single, choice: 0);
  }

  AdventureStatus statusAt(DateTime server) {
    if (isDone) return const AdventureDone();
    final running = switch (kind) {
      AdventureKind.seed => _seedStatus(server),
      AdventureKind.raid => _raidStatus(server),
      _ => stages.contains(_marching) ? const AdventureMarching() : null,
    };
    if (running != null) return running;
    if (hours.allows(server)) return const AdventureReady();
    return AdventureWaiting(AdventureDay.untilShift(server));
  }

  AdventureStatus? _seedStatus(DateTime server) {
    final stage = stages.firstOrNull;
    if (stage == _marching) return const AdventureMarching();
    if (stage == _seedHarvesting) return const AdventureHarvesting();
    if (stage == _seedMonster) return const AdventureMonsterFlower();
    if (stage != _seedSprouted && stage != _seedFlower) return null;
    final left = _until(growsUntil, server);
    if (stage == _seedSprouted && left > Duration.zero) {
      return AdventureGrowing(left);
    }
    return hours.allows(server) ? const AdventureBloomed() : null;
  }

  AdventureStatus? _raidStatus(DateTime server) => switch (stages.firstOrNull) {
    _marching => const AdventureMarching(),
    _raidPending => AdventureRaidPending(_until(growsUntil, server)),
    _raidComing => AdventureRaidComing(_until(raidAt, server)),
    _ => null,
  };

  static Duration _until(DateTime? end, DateTime server) {
    if (end == null || !end.isAfter(server)) return Duration.zero;
    return end.difference(server);
  }

  bool get isRaidRunning =>
      kind == AdventureKind.raid && !isDone && stages.any((s) => s != 0);

  int? get _fightStage => switch (kind) {
    AdventureKind.fortress => _marching,
    AdventureKind.raid => _raidComing,
    _ => null,
  };

  AdventureQuest withStage(int point, int stage) {
    if (point < 0 || point >= stages.length) return this;
    final lost = stage == 0 && stages[point] == _fightStage;
    return _copy(
      stages: [
        for (var i = 0; i < stages.length; i++) i == point ? stage : stages[i],
      ],
      losses: lost ? lossesSinceLogin + 1 : null,
    );
  }

  AdventureQuest withLosses(int losses) => _copy(losses: losses);

  AdventureQuest withGrowsUntil(DateTime until) => _copy(growsUntil: until);

  AdventureQuest withRaidAt(DateTime at) => _copy(raidAt: at);

  AdventureQuest withAnswer(int answer) => _copy(answer: answer);

  bool isRaidHitting(DateTime server) {
    final at = raidAt;
    if (kind != AdventureKind.raid || at == null) return false;
    return server.difference(at).abs() <= raidHitWindow;
  }

  AdventureQuest _copy({
    List<int>? stages,
    int? answer,
    DateTime? growsUntil,
    DateTime? raidAt,
    int? losses,
  }) => AdventureQuest(
    serverSerial: serverSerial,
    kind: kind,
    hours: hours,
    stages: stages ?? this.stages,
    colors: colors,
    special: special,
    rightAnswer: answer ?? rightAnswer,
    growsUntil: growsUntil ?? this.growsUntil,
    raidAt: raidAt ?? this.raidAt,
    lossesSinceLogin: losses ?? lossesSinceLogin,
    quality: quality,
  );

  @override
  List<Object?> get props => [
    serverSerial,
    kind,
    hours,
    stages,
    colors,
    special,
    rightAnswer,
    growsUntil,
    raidAt,
    lossesSinceLogin,
    quality,
  ];
}

class AdventureState extends Equatable {
  final int? level;
  final int done;
  final int rewardedLevel;
  final DateTime? nextQuestsAt;
  final List<AdventureQuest> quests;
  final Duration clockOffset; // server clock minus this computer's

  const AdventureState({
    this.level,
    this.done = 0,
    this.rewardedLevel = 0,
    this.nextQuestsAt,
    this.quests = const [],
    this.clockOffset = Duration.zero,
  });

  bool mustTakeLevel(int needed) => done >= needed;

  bool canTakeLevel(int needed) {
    final level = this.level;
    return level != null && mustTakeLevel(needed) && level > rewardedLevel;
  }

  DateTime serverTime(DateTime device) => device.add(clockOffset);

  bool isRaidHitting(DateTime device) {
    final server = serverTime(device);
    return quests.any((q) => q.isRaidHitting(server));
  }

  AdventureState withClock(Duration offset) => _copy(clockOffset: offset);

  AdventureState withLevel(int level, int done, {int? rewardedLevel}) =>
      _copy(level: level, done: done, rewardedLevel: rewardedLevel);

  AdventureState withQuests(List<AdventureQuest> quests) =>
      _copy(quests: quests);

  AdventureState withQuest(AdventureQuest quest) {
    final known = quests.any((q) => q.serverSerial == quest.serverSerial);
    return _copy(
      quests: [
        for (final q in quests)
          q.serverSerial == quest.serverSerial
              ? quest.withLosses(q.lossesSinceLogin)
              : q,
        if (!known) quest,
      ],
    );
  }

  AdventureState changed(
    int sn,
    AdventureQuest Function(AdventureQuest) change,
  ) => _copy(
    quests: [for (final q in quests) q.serverSerial == sn ? change(q) : q],
  );

  AdventureState rewarded(int sn, int done) => _copy(
    done: done,
    quests: [
      for (final q in quests)
        if (q.serverSerial != sn) q,
    ],
  );

  AdventureState withNextQuestsAt(DateTime? at) => AdventureState(
    level: level,
    done: done,
    rewardedLevel: rewardedLevel,
    nextQuestsAt: at,
    quests: quests,
    clockOffset: clockOffset,
  );

  AdventureState _copy({
    int? level,
    int? done,
    int? rewardedLevel,
    List<AdventureQuest>? quests,
    Duration? clockOffset,
  }) => AdventureState(
    level: level ?? this.level,
    done: done ?? this.done,
    rewardedLevel: rewardedLevel ?? this.rewardedLevel,
    nextQuestsAt: nextQuestsAt,
    quests: quests ?? this.quests,
    clockOffset: clockOffset ?? this.clockOffset,
  );

  @override
  List<Object?> get props => [
    level,
    done,
    rewardedLevel,
    nextQuestsAt,
    quests,
    clockOffset,
  ];
}
