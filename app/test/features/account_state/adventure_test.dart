import 'package:app/features/account_state/domain/entities/adventure.dart';
import 'package:flutter_test/flutter_test.dart';

// A server time that many seconds into a day-night cycle
DateTime _at(int seconds) => DateTime.fromMillisecondsSinceEpoch(
  (747000 * AdventureDay.cycleSeconds + seconds) *
      Duration.millisecondsPerSecond,
  isUtc: true,
);

final _night = _at(100);
final _day = _at(1000);

AdventureQuest _quest(
  AdventureKind kind, {
  List<int> stages = const [0],
  AdventureHours hours = AdventureHours.allDay,
  DateTime? growsUntil,
  DateTime? raidAt,
}) => AdventureQuest(
  serverSerial: 1,
  kind: kind,
  hours: hours,
  stages: stages,
  growsUntil: growsUntil,
  raidAt: raidAt,
);

void main() {
  group('day and night', () {
    test('a cycle starts with 599 seconds of night', () {
      expect(AdventureDay.isNight(_at(0)), isTrue);
      expect(AdventureDay.isNight(_at(598)), isTrue);
      expect(AdventureDay.isNight(_at(599)), isFalse);
      expect(AdventureDay.isNight(_at(2399)), isFalse);
      expect(AdventureDay.isNight(_at(2400)), isTrue);
    });

    test('time to the next change of light', () {
      expect(AdventureDay.untilShift(_at(0)), const Duration(seconds: 599));
      expect(AdventureDay.untilShift(_at(598)), const Duration(seconds: 1));
      expect(AdventureDay.untilShift(_at(599)), const Duration(seconds: 1801));
      expect(AdventureDay.untilShift(_at(2399)), const Duration(seconds: 1));
    });

    test('a recorded session ran in daylight until it was closed', () {
      expect(
        AdventureDay.isNight(DateTime.utc(2026, 12, 16, 5, 11, 10)),
        false,
      );
      expect(
        AdventureDay.isNight(DateTime.utc(2026, 12, 16, 5, 19, 58)),
        false,
      );
      expect(AdventureDay.isNight(DateTime.utc(2026, 12, 16, 5, 20, 4)), true);
    });
  });

  group('status', () {
    test('each kind is done at its own stage', () {
      const done = {
        AdventureKind.fortress: 2,
        AdventureKind.raid: 4,
        AdventureKind.rescue: 2,
        AdventureKind.deliver: 2,
        AdventureKind.seed: 6,
        AdventureKind.treasure: 3,
        AdventureKind.conch: 1,
      };
      for (final MapEntry(key: kind, value: stage) in done.entries) {
        expect(
          _quest(kind, stages: [stage]).statusAt(_day),
          const AdventureDone(),
          reason: kind.name,
        );
      }
    });

    test('untouched is ready, unless the light is wrong', () {
      final dayOnly = _quest(
        AdventureKind.conch,
        hours: AdventureHours.dayOnly,
      );
      final nightOnly = _quest(
        AdventureKind.rescue,
        hours: AdventureHours.nightOnly,
      );

      expect(dayOnly.statusAt(_day), const AdventureReady());
      expect(
        dayOnly.statusAt(_night),
        const AdventureWaiting(Duration(seconds: 499)),
      );
      expect(nightOnly.statusAt(_night), const AdventureReady());
      expect(
        nightOnly.statusAt(_day),
        const AdventureWaiting(Duration(seconds: 1400)),
      );
    });

    test('a finished quest stays finished in the wrong light', () {
      final quest = _quest(
        AdventureKind.rescue,
        stages: [2],
        hours: AdventureHours.nightOnly,
      );

      expect(quest.statusAt(_day), const AdventureDone());
    });

    test('a march to any point shows as marching', () {
      final quest = _quest(AdventureKind.deliver, stages: [0, 1, 0]);

      expect(quest.statusAt(_day), const AdventureMarching());
    });

    test('a treasure with one empty point is still open', () {
      final quest = _quest(AdventureKind.treasure, stages: [2, 0, 0]);

      expect(quest.statusAt(_day), const AdventureReady());
    });

    test('one finished point finishes a treasure', () {
      final quest = _quest(AdventureKind.treasure, stages: [2, 0, 3]);

      expect(quest.statusAt(_day), const AdventureDone());
    });
  });

  group('seed', () {
    final opens = _day.add(const Duration(seconds: 41));

    test('grows until its time, then blooms', () {
      final quest = _quest(AdventureKind.seed, stages: [2], growsUntil: opens);

      expect(
        quest.statusAt(_day),
        const AdventureGrowing(Duration(seconds: 41)),
      );
      expect(quest.statusAt(opens), const AdventureBloomed());
    });

    test('keeps growing in the wrong light, waits once open', () {
      final quest = _quest(
        AdventureKind.seed,
        stages: [2],
        hours: AdventureHours.nightOnly,
        growsUntil: opens,
      );

      expect(
        quest.statusAt(_day),
        const AdventureGrowing(Duration(seconds: 41)),
      );
      expect(quest.statusAt(opens), isA<AdventureWaiting>());
    });

    test('march, monster flower and harvest have their own status', () {
      AdventureStatus at(int stage) =>
          _quest(AdventureKind.seed, stages: [stage]).statusAt(_day);

      expect(at(0), const AdventureReady());
      expect(at(1), const AdventureMarching());
      expect(at(3), const AdventureBloomed());
      expect(at(4), const AdventureMonsterFlower());
      expect(at(5), const AdventureHarvesting());
    });
  });

  group('raid', () {
    final leaves = _day.add(const Duration(seconds: 20));
    final arrives = _day.add(const Duration(seconds: 281));
    AdventureQuest at(int stage) => _quest(
      AdventureKind.raid,
      stages: [stage],
      growsUntil: leaves,
      raidAt: arrives,
    );

    test('counts down to the army leaving, then to it arriving', () {
      expect(at(1).statusAt(_day), const AdventureMarching());
      expect(
        at(2).statusAt(_day),
        const AdventureRaidPending(Duration(seconds: 20)),
      );
      expect(
        at(3).statusAt(leaves),
        const AdventureRaidComing(Duration(seconds: 261)),
      );
    });

    test('never counts below zero', () {
      final late = arrives.add(const Duration(minutes: 5));

      expect(at(3).statusAt(late), const AdventureRaidComing(Duration.zero));
    });
  });

  group('reward point', () {
    test('the right soldier of a delivery, the found chest of a treasure', () {
      expect(_quest(AdventureKind.deliver, stages: [0, 0, 2]).rewardPoint, 2);
      expect(_quest(AdventureKind.treasure, stages: [2, 0, 3]).rewardPoint, 2);
    });

    test('zero for the other kinds and for nothing found', () {
      expect(_quest(AdventureKind.rescue, stages: [2]).rewardPoint, 0);
      expect(_quest(AdventureKind.deliver, stages: [0, 0, 0]).rewardPoint, 0);
    });
  });

  group('what to send', () {
    ({int point, int choice})? start(AdventureQuest quest) =>
        quest.startAt(_day);

    test('rescue, raid and a fresh seed: the only point, no choice', () {
      for (final kind in [
        AdventureKind.rescue,
        AdventureKind.raid,
        AdventureKind.seed,
      ]) {
        expect(start(_quest(kind)), (point: 0, choice: 0), reason: '$kind');
      }
    });

    test('a bloomed flower is picked the same way', () {
      final bloomed = _quest(
        AdventureKind.seed,
        stages: [2],
        growsUntil: _at(900),
      );

      expect(start(bloomed), (point: 0, choice: 0));
      expect(bloomed.startAt(_at(800)), isNull);
    });

    test('the conch picks its answer, and waits without one', () {
      const conch = AdventureQuest(
        serverSerial: 1,
        kind: AdventureKind.conch,
        hours: AdventureHours.allDay,
        stages: [0],
        rightAnswer: 3,
      );

      expect(start(conch), (point: 0, choice: 3));
      expect(start(_quest(AdventureKind.conch)), isNull);
    });

    test('deliver goes to the one soldier in the spy color', () {
      AdventureQuest deliver(List<int> colors, List<int> stages) =>
          AdventureQuest(
            serverSerial: 1,
            kind: AdventureKind.deliver,
            hours: AdventureHours.allDay,
            stages: stages,
            colors: colors,
            special: 3,
          );

      expect(start(deliver([1, 2, 3], [0, 0, 0])), (point: 2, choice: 0));
      expect(start(deliver([1, 3, 3], [0, 0, 0])), isNull);
      expect(start(deliver([1, 2, 4], [0, 0, 0])), isNull);
      expect(start(deliver([1, 2, 3], [5, 0, 1])), isNull);
    });

    test('nothing at the wrong hour, on the way, or already done', () {
      final nightOnly = _quest(
        AdventureKind.rescue,
        hours: AdventureHours.nightOnly,
      );

      expect(start(nightOnly), isNull);
      expect(nightOnly.startAt(_night), (point: 0, choice: 0));
      expect(start(_quest(AdventureKind.rescue, stages: [1])), isNull);
      expect(start(_quest(AdventureKind.rescue, stages: [2])), isNull);
    });

    test('treasure digs the point the server names', () {
      AdventureQuest treasure(int special, List<int> stages) => AdventureQuest(
        serverSerial: 1,
        kind: AdventureKind.treasure,
        hours: AdventureHours.allDay,
        stages: stages,
        special: special,
      );

      expect(start(treasure(1, [0, 0, 0])), (point: 1, choice: 0));
      expect(start(treasure(0, [0, 0, 2])), (point: 0, choice: 0));
      expect(start(treasure(1, [0, 2, 0])), isNull);
      expect(start(treasure(3, [0, 0, 0])), isNull);
      expect(start(treasure(2, [1, 0, 0])), isNull);
    });

    test('fortress needs soldiers, not a start', () {
      expect(start(_quest(AdventureKind.fortress)), isNull);
    });
  });

  group('raid hitting the castle', () {
    test('only around the time the dark army arrives', () {
      final raid = _quest(AdventureKind.raid, stages: [3], raidAt: _day);

      expect(raid.isRaidHitting(_day), isTrue);
      expect(raid.isRaidHitting(_at(1030)), isTrue);
      expect(raid.isRaidHitting(_at(1031)), isFalse);
      expect(raid.isRaidHitting(_at(969)), isFalse);
      expect(_quest(AdventureKind.raid).isRaidHitting(_day), isFalse);
    });
  });

  group('state', () {
    final state = const AdventureState().withQuests([
      _quest(AdventureKind.deliver, stages: [0, 0, 0]),
    ]);

    test('a stage change touches one point of one quest', () {
      final next = state.changed(1, (q) => q.withStage(2, 2));

      expect(next.quests.single.stages, [0, 0, 2]);
      expect(state.changed(9, (q) => q.withStage(2, 2)), state);
    });

    test('a stage change keeps a monster seed a monster', () {
      AdventureQuest seed(int quality) => AdventureQuest(
        serverSerial: 1,
        kind: AdventureKind.seed,
        hours: AdventureHours.allDay,
        stages: const [1],
        quality: quality,
      );
      final monster = seed(AdventureQuest.monsterQuality);

      expect(monster.withStage(0, 3).canHunt(_day), isTrue);
      expect(monster.withStage(0, 3).startAt(_day), isNull);
      expect(monster, isNot(seed(1)));
    });

    test('a point the quest does not have is ignored', () {
      expect(state.changed(1, (q) => q.withStage(7, 2)), state);
    });

    test('a quest with a known serial is replaced, a new one appended', () {
      final same = state.withQuest(_quest(AdventureKind.deliver, stages: [1]));
      final added = state.withQuest(
        const AdventureQuest(
          serverSerial: 2,
          kind: AdventureKind.seed,
          hours: AdventureHours.allDay,
          stages: [0],
        ),
      );

      expect(same.quests.single.stages, [1]);
      expect(added.quests.map((q) => q.serverSerial), [1, 2]);
    });

    test('a reward removes the quest and takes the server count', () {
      final next = state.withLevel(3, 0).rewarded(1, 4);

      expect(next.quests, isEmpty);
      expect((next.level, next.done), (3, 4));
    });

    test('the level reward is due once enough quests are done', () {
      const needed = 6;
      final level3 = state.withLevel(3, 5, rewardedLevel: 2);

      expect(level3.canTakeLevel(needed), isFalse);
      expect(level3.mustTakeLevel(needed), isFalse);
      expect(level3.withLevel(3, 6).canTakeLevel(needed), isTrue);
      expect(level3.withLevel(3, 6).mustTakeLevel(needed), isTrue);
      expect(
        level3.withLevel(3, 6, rewardedLevel: 3).canTakeLevel(needed),
        isFalse,
      );
    });

    test('the refill time can be cleared', () {
      final timed = state.withNextQuestsAt(_day);

      expect(timed.withNextQuestsAt(null).nextQuestsAt, isNull);
      expect(timed.withLevel(4, 0).nextQuestsAt, _day);
    });
  });
}
