import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/adventure.dart';
import 'package:app/features/account_state/domain/entities/world.dart';
import 'package:app/features/autopilot/domain/adventure_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

const _tables = GameTables(adventureQuests: {3: 6});
final _on = const AccountSettings().withFlag(BoolSetting.adventureLog, true);

AdventureQuest _quest(int sn, AdventureKind kind, List<int> stages) =>
    AdventureQuest(
      serverSerial: sn,
      kind: kind,
      hours: AdventureHours.allDay,
      stages: stages,
    );

AccountState _state({
  int done = 0,
  int rewardedLevel = 2,
  List<AdventureQuest> quests = const [],
}) => AccountState(
  adventure: const AdventureState()
      .withLevel(3, done, rewardedLevel: rewardedLevel)
      .withQuests(quests),
);

List<AutoAction?> _plan(AccountState state, {AccountSettings? settings}) => [
  for (final intent in AdventurePlanner.rewards(
    state,
    settings ?? _on,
    _tables,
  ))
    intent.action,
];

void main() {
  final open = _quest(1, AdventureKind.rescue, [0]);
  final delivered = _quest(2, AdventureKind.deliver, [0, 0, 2]);
  final rescued = _quest(3, AdventureKind.rescue, [2]);

  test('off by default, and nothing before the log is known', () {
    final state = _state(quests: [rescued]);

    expect(_plan(state, settings: const AccountSettings()), isEmpty);
    expect(_plan(const AccountState()), isEmpty);
  });

  test('one finished quest at a time, with its right point', () {
    expect(_plan(_state(quests: [open, delivered, rescued])), [
      const AdventureRewardAction(2, 2, AdventureKind.deliver),
    ]);
    expect(_plan(_state(quests: [open])), isEmpty);
  });

  test('enough quests done: the level reward, never another quest', () {
    expect(_plan(_state(done: 6, quests: [rescued])), [
      const AdventureLevelAction(3),
    ]);
  });

  test('a level reward already taken waits for the server', () {
    expect(
      _plan(_state(done: 6, rewardedLevel: 3, quests: [rescued])),
      isEmpty,
    );
  });

  test('a level missing from the table does nothing', () {
    final state = AccountState(
      adventure: const AdventureState().withLevel(9, 0).withQuests([rescued]),
    );

    expect(_plan(state), isEmpty);
  });

  group('starting quests', () {
    final now = DateTime.utc(2026, 12, 16, 12);

    List<Intent> starts(AccountState state, {AccountSettings? settings}) =>
        AdventurePlanner.starts(state, settings ?? _on, now);

    test('off by default', () {
      expect(
        starts(_state(quests: [open]), settings: const AccountSettings()),
        isEmpty,
      );
    });

    test('the first quest that can start, one at a time', () {
      final marching = _quest(4, AdventureKind.rescue, [1]);
      final intents = starts(_state(quests: [rescued, marching, open]));

      expect(
        [for (final i in intents) i.action],
        [const AdventureStartAction(1, 0, 0, AdventureKind.rescue)],
      );
    });

    test('a new stage gives a new key, so a bloomed flower is sent again', () {
      final seed = _quest(5, AdventureKind.seed, [0]);
      final bloomed = _quest(5, AdventureKind.seed, [3]);

      expect(
        starts(_state(quests: [seed])).single.key,
        isNot(starts(_state(quests: [bloomed])).single.key),
      );
    });

    test('nothing when no quest can start', () {
      final fortress = _quest(6, AdventureKind.fortress, [0]);
      final raid = _quest(7, AdventureKind.raid, [0]);

      expect(starts(_state(quests: [rescued, fortress, raid])), isEmpty);
    });
  });

  group('refill', () {
    final due = DateTime.utc(2026, 12, 16, 14, 11, 46);
    AccountState stocked(DateTime? at) => AccountState(
      adventure: const AdventureState().withLevel(6, 0).withNextQuestsAt(at),
    );
    List<Intent> plan(DateTime? at, DateTime now, {AccountSettings? s}) =>
        AdventurePlanner.refill(stocked(at), s ?? _on, now);

    test('past the refill time: one ask, once for that time', () {
      final intents = plan(due, due.add(const Duration(seconds: 1)));

      expect(intents.map((i) => i.action), [const AdventureRefillAction()]);
      expect(intents.single.oncePerSession, isTrue);
    });

    test('a new refill time is a new key', () {
      final later = due.add(const Duration(hours: 6));
      final first = plan(due, later.add(const Duration(seconds: 1))).single;
      final second = plan(later, later.add(const Duration(seconds: 1))).single;

      expect(first.key, isNot(second.key));
    });

    test('not yet, unknown, or the log off: nothing', () {
      expect(plan(due, due), isEmpty);
      expect(plan(null, due), isEmpty);
      expect(
        plan(
          due,
          due.add(const Duration(minutes: 1)),
          s: const AccountSettings(),
        ),
        isEmpty,
      );
    });
  });

  group('monster flower', () {
    final now = DateTime.utc(2026, 12, 19, 13);
    final flower = AdventureQuest(
      serverSerial: 15,
      kind: AdventureKind.seed,
      hours: AdventureHours.allDay,
      stages: const [2],
      growsUntil: now.subtract(const Duration(minutes: 1)),
      quality: AdventureQuest.monsterQuality,
    );
    const team = [7, 1, 13, 3, 15];

    AccountState home({
      AdventureQuest? quest,
      int energy = 1,
      List<March> marches = const [],
    }) => AccountState(
      adventure: const AdventureState().withLevel(18, 0).withQuests([
        quest ?? flower,
      ]),
      energy: Energy(points: energy, recoveredAt: now, msPerPoint: 1305),
      map: MapState(marches: marches, huntHeroes: team),
    );

    List<Intent> plan(AccountState state) =>
        AdventurePlanner.flower(state, _on, _tables, now);

    test('a grown flower is hit with five heroes, not harvested', () {
      final state = home();

      expect(plan(state).single.action, const AdventureHuntAction(15, team));
      expect(flower.startAt(now), isNull);
    });

    test('a plain seed is harvested, not hit', () {
      final seed = AdventureQuest(
        serverSerial: 15,
        kind: AdventureKind.seed,
        hours: AdventureHours.allDay,
        stages: const [2],
        growsUntil: now.subtract(const Duration(minutes: 1)),
      );

      expect(plan(home(quest: seed)), isEmpty);
      expect(seed.startAt(now), (point: 0, choice: 0));
    });

    test('waits while heroes are out or energy is gone', () {
      final hunting = March(
        slot: March.huntSlot,
        kind: March.huntMarching,
        troops: 0,
        zone: 1,
        point: 1,
        endsAt: now.add(const Duration(seconds: 10)),
      );

      expect(plan(home(marches: [hunting])), isEmpty);
      expect(plan(home(energy: 0)), isEmpty);
    });
  });
}
