import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/adventure.dart';
import 'package:app/features/account_state/domain/entities/army.dart';
import 'package:app/features/account_state/domain/entities/world.dart';
import 'package:app/features/account_state/domain/march_size.dart';
import 'package:app/features/autopilot/domain/adventure_fights.dart';
import 'package:app/features/autopilot/domain/auto_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime.utc(2026, 12, 22, 15);
final _on = const AccountSettings().withFlag(BoolSetting.adventureLog, true);

const _tables = GameTables(
  buildingLevelEffects: {
    (8, 12): {MarchSize.sizeEffect: 1000},
  },
);

AdventureQuest _quest(int sn, AdventureKind kind, [int stage = 0]) =>
    AdventureQuest(
      serverSerial: sn,
      kind: kind,
      hours: AdventureHours.allDay,
      stages: [stage],
    );

final _fortress = _quest(7, AdventureKind.fortress);
final _raid = _quest(8, AdventureKind.raid);

March _march(int slot, int kind) => March(
  slot: slot,
  kind: kind,
  troops: 500,
  zone: 1,
  point: slot,
  endsAt: _now.add(const Duration(hours: 1)),
);

AccountState _state(
  SoldierGrid soldiers, {
  List<AdventureQuest>? quests,
  List<March> marches = const [],
  int slots = 5,
}) => AccountState(
  adventure: const AdventureState()
      .withLevel(4, 0)
      .withQuests(quests ?? [_fortress, _raid]),
  army: ArmyState(soldiers: soldiers),
  map: MapState(marches: marches, marchSlots: slots),
).apply(const BuildingsLoaded([Building(x: 0, y: 0, buildId: 8, level: 12)]));

FightPlan _plan(
  AccountState state, {
  AccountSettings? settings,
  Set<String> givenUp = const {},
}) => AdventureFights.plan(state, settings ?? _on, _tables, _now, givenUp);

List<AutoAction?> _actions(AccountState state) => [
  for (final i in _plan(state).intents) i.action,
];

const _raidStart = AdventureStartAction(8, 0, 0, AdventureKind.raid);

void main() {
  test('two marches at home: both fights, nobody called back', () {
    final plan = _plan(
      _state({(0, 4): 700, (1, 2): 1300}, marches: [_march(0, 2)]),
    );

    expect(
      [for (final i in plan.intents) i.action],
      [
        const AdventureAttackAction(7, {(0, 4): 700, (1, 2): 300}),
        _raidStart,
      ],
    );
    expect(plan.holdsTroops, isTrue);
  });

  test('one quest needs one march only', () {
    expect(_actions(_state({(0, 1): 1000}, quests: [_raid])), [_raidStart]);
    expect(_actions(_state({(0, 1): 1000}, quests: [_fortress])), [
      const AdventureAttackAction(7, {(0, 1): 1000}),
    ]);
  });

  test('short: every gathering march is called, the others awaited', () {
    final state = _state(
      {(0, 2): 1999},
      marches: [
        _march(0, March.gathering),
        _march(1, March.realmGathering),
        _march(2, March.gatherMarching),
        _march(3, March.camping),
      ],
    );

    expect(_actions(state), [const RecallAction(0), const RecallAction(1)]);
  });

  test('short while they walk home: wait, and gather nothing new', () {
    for (final kind in [7, 16, 23, 25, 34, 36]) {
      final plan = _plan(_state({(0, 2): 1999}, marches: [_march(0, kind)]));

      expect(plan.intents, isEmpty, reason: 'kind $kind');
      expect(plan.holdsTroops, isTrue, reason: 'kind $kind');
    }
  });

  test('a mine about to end is left to end', () {
    final march = _march(
      0,
      March.gathering,
    ).copyWith(endsAt: _now.add(const Duration(seconds: 20)));
    final plan = _plan(_state({(0, 2): 10}, marches: [march]));

    expect(plan.intents, isEmpty);
    expect(plan.holdsTroops, isTrue);
  });

  test('everyone home and still short: the fortress first, then the raid', () {
    final soldiers = {(0, 2): 600};
    final attack = const AdventureAttackAction(7, {(0, 2): 600});

    expect(_actions(_state(soldiers)), [attack]);
    final fighting = _fortress.withStage(0, 1);
    expect(
      _actions(
        _state(
          {(0, 2): 100},
          quests: [fighting, _raid],
          marches: [_march(0, March.attackMarching)],
        ),
      ),
      isEmpty,
    );
    final won = fighting.withStage(0, 2);
    expect(_actions(_state(soldiers, quests: [won, _raid])), [_raidStart]);
  });

  test('raid on its way: troops stay, the fortress needs a second march', () {
    for (final stage in [1, 2, 3]) {
      final quests = [_fortress, _quest(8, AdventureKind.raid, stage)];
      final short = _plan(_state({(0, 2): 1999}, quests: quests));

      expect(short.intents, isEmpty, reason: 'stage $stage');
      expect(short.holdsTroops, isTrue, reason: 'stage $stage');
      expect(_actions(_state({(0, 2): 2000}, quests: quests)), [
        const AdventureAttackAction(7, {(0, 2): 1000}),
      ]);
    }
    final over = _plan(
      _state({(0, 2): 1999}, quests: [_quest(8, AdventureKind.raid, 4)]),
    );
    expect(over.holdsTroops, isFalse);
  });

  test('lost twice: said, not tried, troops free again', () {
    final lost = _raid
        .withStage(0, 3)
        .withStage(0, 0)
        .withStage(0, 3)
        .withStage(0, 0);
    final plan = _plan(_state({(0, 2): 5000}, quests: [lost]));

    expect(lost.lossesSinceLogin, 2);
    expect(plan.intents.single.action, isNull);
    expect(
      plan.intents.single.blocked,
      const LostTooOften(AdventureKind.raid, 2),
    );
    expect(plan.holdsTroops, isFalse);
  });

  test('one loss gives a new key', () {
    final lost = _fortress.withStage(0, 1).withStage(0, 0);
    final soldiers = {(0, 2): 5000};
    String key(AdventureQuest q) =>
        _plan(_state(soldiers, quests: [q])).intents.single.key;

    expect(lost.lossesSinceLogin, 1);
    expect(key(lost), isNot(key(_fortress)));
  });

  test('recalls resting: waits for the marches, no short fight', () {
    final short = _state(
      {(0, 2): 500},
      quests: [_fortress, _raid],
      marches: [_march(0, March.gathering)],
    );
    final plan = AdventureFights.plan(
      short,
      _on,
      _tables,
      _now,
      const {},
      canRecall: false,
    );
    expect(plan.intents, isEmpty);
    expect(plan.holdsTroops, isTrue);
  });

  test('a fight or a recall given up holds nothing back', () {
    final fight = _state({(0, 2): 5000}, quests: [_raid]);
    final key = _plan(fight).intents.single.key;
    final skipped = _plan(fight, givenUp: {key});
    expect(skipped.intents, isEmpty);
    expect(skipped.holdsTroops, isFalse);

    final short = _state(
      {(0, 2): 500},
      quests: [_raid],
      marches: [_march(0, March.gathering)],
    );
    final recall = _plan(short).intents.single;
    expect(recall.action, const RecallAction(0));
    expect(
      _plan(short, givenUp: {recall.key}).intents.single.action,
      _raidStart,
    );
  });

  test('no march slot: the fortress waits for one, the raid does not', () {
    final marches = [_march(0, March.gathering)];
    final plan = _plan(_state({(0, 2): 2000}, marches: marches, slots: 1));

    expect([for (final i in plan.intents) i.action], [_raidStart]);
    final hunting = [_march(March.huntSlot, March.huntMarching)];
    expect(
      _actions(_state({(0, 2): 2000}, marches: hunting, slots: 1)),
      hasLength(2),
      reason: 'the hunt has its own slot',
    );
  });

  test('off, unknown size, an enemy coming, or no troops: nothing sent', () {
    final soldiers = {(0, 2): 5000};
    final off = _plan(_state(soldiers), settings: const AccountSettings());
    expect(off.intents, isEmpty);
    expect(off.holdsTroops, isFalse);
    final unknown = AccountState(
      adventure: const AdventureState().withQuests([_raid]),
      army: ArmyState(soldiers: soldiers),
      map: const MapState(marches: [], marchSlots: 5),
    );
    expect(_plan(unknown).intents, isEmpty);
    final attacked = _state(soldiers).apply(
      WatchLineAdded(
        WatchLine(
          lineId: 1,
          kind: AutoPlanner.lineAttack,
          arrivesAt: _now.add(const Duration(minutes: 1)),
        ),
      ),
    );
    expect(_plan(attacked).intents, isEmpty);
    final empty = _plan(_state(const {}));
    expect(empty.intents, isEmpty);
    expect(empty.holdsTroops, isFalse);
  });

  test('the dark army on the tower is no enemy', () {
    final coming = _state({(0, 2): 5000}, quests: [_fortress]).apply(
      WatchLineAdded(
        WatchLine(
          lineId: 1,
          kind: 27,
          arrivesAt: _now.add(const Duration(minutes: 1)),
        ),
      ),
    );

    expect(_actions(coming), hasLength(1));
  });

  group('with the whole plan', () {
    List<Intent> decide(AccountState state, AccountSettings settings) =>
        AutoPlanner.decide(
          state: state,
          settings: settings,
          tables: _tables,
          now: _now,
        );
    AccountState castle(List<AdventureQuest> quests) =>
        _state({(0, 2): 5000}, quests: quests).apply(
          const RoleLoaded(
            gems: 0,
            stamina: 0,
            castleZone: 581,
            castlePoint: 136,
          ),
        );
    final gathering = _on.withFlag(BoolSetting.autoGather, true);
    final sending = gathering.withFlag(BoolSetting.sendActions, true);
    bool gathers(List<Intent> intents) =>
        intents.any((i) => i.key == 'map:scan' || i.key.startsWith('gather'));

    test('no gathering leaves while a raid needs the troops', () {
      final raid = [_quest(8, AdventureKind.raid, 3)];

      expect(gathers(decide(castle(const []), sending)), isTrue);
      expect(gathers(decide(castle(raid), sending)), isFalse);
      expect(gathers(decide(castle(raid), gathering)), isTrue);
    });

    test('attacked at a mine a rival also wants: one recall', () {
      final soon = _now.add(const Duration(minutes: 1));
      final state =
          _state(
                {(0, 2): 10},
                quests: const [],
                marches: [_march(1, March.gathering)],
              )
              .apply(
                WatchLineAdded(
                  WatchLine(
                    lineId: 1,
                    kind: AutoPlanner.lineAttack,
                    arrivesAt: soon,
                    slot: 1,
                  ),
                ),
              )
              .apply(
                MapTilesReceived(
                  tiles: const [],
                  updates: const [],
                  lines: [
                    MapLine(
                      id: 5,
                      owner: 'Foe',
                      ownerTag: '',
                      kingdom: 1,
                      from: (3, 3),
                      to: (1, 1),
                      begin: _now,
                      seconds: 60,
                    ),
                  ],
                ),
              );
      final intents = AutoPlanner.decide(
        state: state,
        settings: sending.withFlag(BoolSetting.recallOnConflict, true),
        tables: _tables,
        now: _now,
        lordName: 'Me',
      );

      expect(state.map.lines, isNotEmpty);
      expect(intents.where((i) => i.action is RecallAction), hasLength(1));
    });

    test('a march the enemy already sends home is called once', () {
      final state =
          _state(
            {(0, 2): 10},
            quests: [_raid],
            marches: [_march(1, March.gathering)],
          ).apply(
            WatchLineAdded(
              WatchLine(
                lineId: 1,
                kind: AutoPlanner.lineAttack,
                arrivesAt: _now.add(const Duration(minutes: 1)),
                slot: 1,
              ),
            ),
          );
      final recalls = [
        for (final i in decide(state, sending))
          if (i.action is RecallAction) i,
      ];

      expect(recalls.single.urgent, isTrue);
    });
  });
}
