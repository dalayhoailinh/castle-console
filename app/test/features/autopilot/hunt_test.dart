import 'package:app/core/tables/game_tables.dart';
import 'package:app/core/utils/coordinates.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/hero.dart';
import 'package:app/features/account_state/domain/entities/research.dart';
import 'package:app/features/account_state/domain/entities/world.dart';
import 'package:app/features/autopilot/domain/auto_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/autopilot/domain/hunt_planner.dart';
import 'package:app/features/autopilot/presentation/autopilot_texts.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

DateTime at(int seconds) => DateTime.fromMillisecondsSinceEpoch(seconds * 1000);

const castle = (581, 136);
(int, int) near(int dx, int dy) {
  final (x, y) = tileXY(castle.$1, castle.$2);
  return tileAt(x + dx, y + dy)!;
}

MapTile monster(
  int dx,
  int dy, {
  int level = 1,
  double health = 100,
  int id = 9,
}) {
  final (zone, point) = near(dx, dy);
  return MapTile(
    zone: zone,
    point: point,
    kind: HuntPlanner.monsterKind,
    level: level,
    monster: id,
    health: health,
  );
}

OwnedHero hero(int id, {int star = 1, int enhance = 1, int level = 1}) =>
    OwnedHero(
      heroId: id,
      level: level,
      exp: 0,
      enhance: enhance,
      star: star,
      equipMask: 0,
      skills: const [1, 1, 1, 1],
    );

const _team = [18, 13, 23, 15, 2]; // the bot's team

AccountState readyToHunt({
  int energy = 45000,
  List<MapTile> tiles = const [],
  List<int>? lastTeam = _team,
  bool research = true,
  int msPerPoint = 1000000,
}) {
  var state = const AccountState()
      .apply(
        RoleLoaded(
          gems: 0,
          stamina: 0,
          castleZone: castle.$1,
          castlePoint: castle.$2,
          energy: Energy(
            points: energy,
            recoveredAt: at(1000),
            msPerPoint: msPerPoint,
          ),
        ),
      )
      .apply(const MarchesLoaded([], slots: 5))
      .apply(MapTilesReceived(tiles: tiles, updates: const []));
  // no energy research: the cap is 15 000, a floor
  if (research) {
    state = state.apply(
      const ResearchLoaded(
        ResearchState(levels: {}, runningId: 0, targetLevel: 0),
      ),
    );
  }
  if (lastTeam != null) {
    state = state.apply(EnergyHunted(energy, at(980), heroes: lastTeam));
  }
  return state;
}

void main() {
  const team = [18, 13, 23, 15, 2]; // the bot's team
  final hunt = const AccountSettings().withFlag(BoolSetting.autoHunt, true);

  AccountState ready({
    int energy = 45000,
    List<MapTile> tiles = const [],
    List<int>? lastTeam = team,
    bool research = true,
    int msPerPoint = 1000000,
  }) => readyToHunt(
    energy: energy,
    tiles: tiles,
    lastTeam: lastTeam,
    research: research,
    msPerPoint: msPerPoint,
  );

  ReportReceived report(MapTile m, int after, {int seconds = 990}) =>
      ReportReceived(
        ReportSummary(
          kind: ReportKind.monster,
          id: after,
          at: at(seconds),
          zone: m.zone,
          point: m.point,
          lord: '',
          monsterId: m.monster,
          monsterLevel: m.level,
          healthBefore: 1080000,
          healthAfter: after,
          healthMax: 1080000,
        ),
      );

  List<Intent> decide(
    AccountState state, {
    AccountSettings? s,
    bool fresh = true,
    Set<String> givenUp = const {},
  }) => AutoPlanner.decide(
    state: state,
    settings: s ?? hunt,
    tables: const GameTables(),
    now: at(1000),
    mapFresh: fresh,
    givenUp: givenUp,
    lordName: 'Me',
  ).where((i) => i.key.startsWith('hunt') || i.key == 'map:scan').toList();

  group('choices', () {
    final owned = [
      hero(1),
      hero(2, star: 5),
      hero(3, star: 5, enhance: 3),
      hero(4, level: 60),
      hero(5, star: 2),
      hero(6, star: 3),
    ];
    const kinds = {1: 1, 2: 2, 3: 3, 4: 3, 5: 3, 6: 3};

    List<int> team(int counter, {bool chosen = false, List<int>? last}) =>
        HuntPlanner.team(
          counter: counter,
          chosen: chosen,
          agiHeroes: const [2, 0, 0, 0, 0],
          intHeroes: const [3, 4, 0, 0, 0],
          lastTeam: last,
          owned: owned,
          heroKinds: kinds,
        );

    test(
      'heroes picked: by counter, else the last team, else the strongest',
      () {
        expect(team(0, last: [7, 0, 0, 0, 0]), [7, 0, 0, 0, 0]);
        expect(team(0), [3, 2, 6, 5, 4]);
        expect(team(HuntPlanner.pdefHigh), [3, 6, 5, 4, 2]);
        expect(team(HuntPlanner.mdefHigh), [2, 3, 6, 5, 4]);
      },
    );

    test('heroes chosen: INT against PDEF, AGI against MDEF', () {
      expect(team(HuntPlanner.pdefHigh, chosen: true), [3, 4, 0, 0, 0]);
      expect(team(HuntPlanner.mdefHigh, chosen: true), [2, 0, 0, 0, 0]);
      expect(team(0, chosen: true), [2, 0, 0, 0, 0]);
    });

    List<MapTile> pick(
      List<MapTile> tiles, {
      HuntPriority priority = HuntPriority.any,
      Set<int> counters = const {0, 1, 2},
      Set<int>? kinds,
      Set<(int, int)> contested = const {},
    }) => HuntPlanner.monsters(
      tiles: tiles,
      castle: castle,
      levels: {1, 2},
      counters: counters,
      counterOf: const {9: 0, 4: 2},
      kinds: kinds,
      maxUnits: 40,
      priority: priority,
      stealPercent: 50,
      contested: contested,
    );

    test('monsters: living, chosen levels, counters and kinds, free, near', () {
      final good = monster(4, 0);
      final contested = monster(2, 2);
      final yeti = monster(6, 0, id: 4);
      final tiles = [
        good,
        contested,
        yeti,
        monster(0, 4, level: 3),
        monster(-2, 2, health: 0),
        monster(60, 0),
      ];
      expect(pick(tiles, contested: {(contested.zone, contested.point)}), [
        good,
        yeti,
      ]);
      expect(pick(tiles, counters: {0}).contains(yeti), isFalse);
      expect(pick(tiles, kinds: {4}), [yeti]);
    });

    test('priority: any = nearest; full health; lowest; steal under 50 %', () {
      final hurt = monster(2, 0, health: 40);
      final full = monster(10, 0);
      final half = monster(6, 0, health: 60);
      final all = [hurt, full, half];
      expect(pick(all), [hurt, half, full]);
      expect(pick(all, priority: HuntPriority.fullHealth), [full, half, hurt]);
      expect(pick(all, priority: HuntPriority.lowHealth), [hurt, half, full]);
      expect(pick(all, priority: HuntPriority.steal), [hurt]);
    });
  });

  group('planner', () {
    final spider = monster(4, 0);

    test('off by default; energy first, then a scan, then a hit', () {
      final state = ready(tiles: [spider]);
      expect(decide(state, s: const AccountSettings()), isEmpty);
      expect(decide(ready(energy: 13499, tiles: [spider])), isEmpty);
      expect(
        decide(ready(tiles: [spider], research: false)),
        isEmpty,
        reason: 'no cap known: research not read yet',
      );
      expect(decide(state, fresh: false).single.key, 'map:scan');
      final hit = decide(state).single;
      expect(
        hit.action,
        HuntAction(
          zone: spider.zone,
          point: spider.point,
          heroes: team,
          level: 1,
          monsterId: 9,
          health: 100,
        ),
      );
      expect(hit.why, const EnergyReady(15000));
    });

    test('the same monster again while it lives, once the heroes are home', () {
      final hit = ready(
        energy: 3000,
        tiles: [spider],
      ).apply(report(spider, 519226));
      final again = decide(hit, fresh: false).single;
      expect(again.why, const MonsterAlive());
      expect((again.action! as HuntAction).health, closeTo(48.08, 0.01));
      expect(again.key, 'hunt:${spider.zone}:${spider.point}:519226');

      final out = hit.apply(
        EnergyHunted(
          3000,
          at(1000),
          march: March(
            slot: March.huntSlot,
            kind: March.huntMarching,
            troops: 0,
            zone: spider.zone,
            point: spider.point,
            endsAt: at(1002),
          ),
        ),
      );
      expect(decide(out), isEmpty, reason: 'the heroes are out');
      expect(
        decide(ready(energy: 2000, tiles: [spider]).apply(report(spider, 1))),
        isEmpty,
        reason: 'not enough energy for a hit',
      );
      final full = ready(tiles: [spider]).apply(report(spider, 519226));
      expect(
        decide(full, givenUp: {again.key}).single.blocked,
        const NoMonsterNear(),
        reason: 'given up and the only monster near is that one',
      );
    });

    test('after a kill: on to the next, unless set to stop', () {
      final next = monster(6, 0);
      final killed = ready(
        energy: 10000,
        tiles: [next],
      ).apply(report(spider, 0));
      final stop = hunt.withFlag(BoolSetting.huntStopAfterKill, true);
      expect(decide(killed, s: stop), isEmpty, reason: 'below 90 % and killed');
      final stillFull = ready(
        energy: 14000,
        tiles: [next],
      ).apply(report(spider, 0));
      expect(
        (decide(stillFull, s: stop).single.action! as HuntAction).point,
        next.point,
        reason: 'set to stop, but still above 90 %',
      );
      expect(
        (decide(killed).single.action! as HuntAction).point,
        next.point,
        reason: 'the bot default goes on to the next monster',
      );
    });

    test(
      'goes on however long ago the kill was, until a hit leaves too little',
      () {
        final next = monster(6, 0);
        final old = ready(tiles: [next])
            .apply(EnergyHunted(10000, at(0)))
            .apply(report(spider, 0, seconds: 5));
        expect(decide(old).single.action, isA<HuntAction>());

        final asked = ready(
          energy: 10000,
          tiles: [next],
        ).apply(report(spider, 0, seconds: 900));
        expect(decide(asked), isEmpty);

        final spent = ready(
          tiles: [next],
          msPerPoint: 100,
        ).apply(EnergyHunted(2000, at(0))).apply(report(spider, 0, seconds: 0));
        expect(decide(spent), isEmpty);
      },
    );

    test('daily kill target reached: no new monster', () {
      final killed = ready(tiles: [monster(6, 0)])
          .apply(report(spider, 0, seconds: 990));
      final one = hunt.withNumber(IntSetting.huntDailyTarget, 1);
      expect(decide(killed, s: one).single.blocked, const DailyTargetDone(1));
      expect(decide(killed).single.action, isA<HuntAction>());
    });

    test('the bot delay goes with each hit', () {
      final hit = decide(ready(tiles: [spider])).single;
      expect(hit.delay, const Duration(milliseconds: 1000));
    });

    test('no team known, no monster near, an enemy coming', () {
      expect(
        decide(ready(tiles: [spider], lastTeam: null)).single.blocked,
        const NoHeroes(),
      );
      expect(decide(ready()).single.blocked, const NoMonsterNear());
      final attacked = ready(tiles: [spider]).apply(
        WatchLineAdded(WatchLine(lineId: 1, kind: 5, arrivesAt: at(1040))),
      );
      expect(decide(attacked), isEmpty);
    });

    test('one scan for gathering and hunting, wide enough for both', () {
      final both = hunt
          .withFlag(BoolSetting.autoGather, true)
          .withNumber(IntSetting.gatherSearchFactor, 3);
      final state = ready().apply(const SoldiersLoaded({(0, 1): 100}));
      final scans = AutoPlanner.decide(
        state: state,
        settings: both,
        tables: const GameTables(),
        now: at(1000),
      ).where((i) => i.key == 'map:scan');
      expect(scans.map((i) => i.action).toSet(), {
        ScanMapAction(castle.$1, castle.$2, 3),
      });
    });
  });

  test('the log line reads like the bot\'s', () {
    const tables = GameTables(monsterNames: {9: 'Nhện Địa ngục'});
    final (x, y) = tileXY(castle.$1, castle.$2);
    expect(
      AutopilotTexts.action(
        tables,
        HuntAction(
          zone: castle.$1,
          point: castle.$2,
          heroes: team,
          level: 1,
          monsterId: 9,
          health: 38.09,
        ),
      ),
      'săn quái Nhện Địa ngục, cấp 1, máu 38.09% (X:$x Y:$y)',
    );
  });
}
