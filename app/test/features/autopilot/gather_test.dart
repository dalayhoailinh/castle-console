import 'dart:math';

import 'package:app/core/tables/game_tables.dart';
import 'package:app/core/utils/coordinates.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/quests.dart';
import 'package:app/features/account_state/domain/entities/army.dart';
import 'package:app/features/account_state/domain/entities/world.dart';
import 'package:app/features/autopilot/domain/auto_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/autopilot/domain/gather_planner.dart';
import 'package:app/features/autopilot/domain/travel.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

DateTime at(int seconds) => DateTime.fromMillisecondsSinceEpoch(seconds * 1000);

// data/soldiers.tsv, column load
const loads = {
  (0, 1): 7,
  (0, 2): 9,
  (0, 3): 12,
  (0, 4): 20,
  (1, 1): 6,
  (1, 2): 8,
  (1, 3): 10,
  (1, 4): 15,
  (2, 1): 5,
  (2, 2): 7,
  (2, 3): 9,
  (2, 4): 12,
  (3, 1): 8,
  (3, 2): 10,
  (3, 3): 15,
  (3, 4): 30,
  (0, 5): 27,
  (1, 5): 19,
  (2, 5): 16,
  (3, 5): 42,
};
// data/soldiers.tsv, column speed (higher = slower)
const speeds = {
  (0, 1): 7,
  (0, 2): 9,
  (0, 3): 13,
  (0, 4): 20,
  (1, 1): 6,
  (1, 2): 8,
  (1, 3): 11,
  (1, 4): 15,
  (2, 1): 5,
  (2, 2): 7,
  (2, 3): 9,
  (2, 4): 13,
  (3, 1): 9,
  (3, 2): 13,
  (3, 3): 18,
  (3, 4): 31,
};
const tables = GameTables(
  soldierBaseLoads: loads,
  soldierSlowness: speeds,
  resourceItems: {1009: (0, 30000)},
  realmMines: [(1, 9, 3), (1, 11, 3), (2, 19, 3)],
  dailyMissions: {
    137: DailyMission(22, 100000, 5, ''),
    139: DailyMission(24, 100000, 5, ''),
  },
);

// kind * 4 + tier - 1 -> count
SoldierGrid troops(Map<int, int> cells) => {
  for (final MapEntry(key: i, value: n) in cells.entries)
    (i >> 2, (i & 3) + 1): n,
};

const castle = (581, 136);
(int, int) near(int dx, int dy) {
  final (x, y) = tileXY(castle.$1, castle.$2);
  return tileAt(x + dx, y + dy)!;
}

MapTile mine(
  int dx,
  int dy, {
  int kind = 1,
  int level = 4,
  int left = 1575000,
  String gatherer = '',
}) {
  final (zone, point) = near(dx, dy);
  return MapTile(
    zone: zone,
    point: point,
    kind: kind,
    level: level,
    left: left,
    gatherer: gatherer,
  );
}

void main() {
  final f = (10000 + 8293) / 10000;

  group('troops', () {
    test('no more than the march size, spread over the tiers', () {
      final home = troops({0: 30000, 4: 30000});
      final sent = GatherPlanner.pick(
        home,
        10000000,
        loads,
        f,
        maxTroops: 44000,
      );
      expect(sent.values.fold(0, (a, b) => a + b), 44000);
      expect(
        GatherPlanner.pick(home, 10000000, loads, f).values.reduce(max),
        30000,
      );
    });

    // castle troops before each send, amount from the bot's log
    test('the bot\'s trips: lowest tier first, just enough, one kept home', () {
      final home = {0: 27296};
      expect(
        GatherPlanner.pick(troops(home), 100000, loads, f),
        troops({0: 7810}),
      );
      expect(
        GatherPlanner.pick(troops(home), 92164, loads, f),
        troops({0: 7198}),
      );
      expect(
        GatherPlanner.pick(troops(home), 35000, loads, f),
        troops({0: 2734}),
      );
      expect(
        GatherPlanner.pick(troops(home), 13216, loads, f),
        troops({0: 1033}),
      );
      expect(
        GatherPlanner.pick(
          troops({
            0: 9554,
            1: 2351,
            2: 13190,
            5: 96374,
            6: 33816,
            8: 10968,
            9: 73162,
            10: 13829,
            12: 7664,
            14: 1854,
          }),
          1561773,
          loads,
          f,
        ),
        troops({0: 9553, 1: 2351, 5: 81197, 8: 10968, 12: 7664}),
      );
      expect(
        GatherPlanner.pick(
          troops({0: 1, 2: 13190, 6: 33816, 9: 1090, 10: 13829, 14: 1854}),
          844993,
          loads,
          f,
        ),
        troops({2: 13190, 6: 29602, 9: 1090}),
      );
      expect(
        GatherPlanner.pick(
          troops({0: 1, 6: 4214, 10: 13829, 14: 1854}),
          1000000,
          loads,
          f,
        ),
        troops({6: 4214, 10: 13829, 14: 1854}),
      );
      expect(GatherPlanner.pick(troops({0: 1}), 1000, loads, f), isEmpty);
    });

    test('high tier first: the same rule from the other end', () {
      final home = {(0, 1): 1000, (1, 2): 1000, (0, 4): 100, (2, 5): 10};
      List<(int, int)> order({required bool high}) => GatherPlanner.pick(
        home,
        10000000,
        loads,
        f,
        highFirst: high,
      ).keys.toList();
      expect(order(high: false), [(0, 1), (1, 2), (0, 4), (2, 5)]);
      expect(order(high: true), [(2, 5), (0, 4), (1, 2), (0, 1)]);
      expect(GatherPlanner.pick(home, 20, loads, f, highFirst: true).keys, [
        (2, 5),
      ]);
    });

    test('the load bonus comes from trips seen; a mine can only cap one', () {
      expect(
        GatherPlanner.factor([
          LoadSample(troops({0: 7810}), 100007),
        ], loads),
        f,
      );
      expect(
        GatherPlanner.factor([
          LoadSample(troops({0: 7810}), 60000),
          LoadSample(troops({0: 1033}), 13227),
        ], loads),
        f,
      );
      expect(GatherPlanner.factor(const [], loads), isNull);
    });

    test('learned from the march at arrival and from the login table', () {
      final state = const AccountState()
          .apply(
            MarchStarted(
              March(
                slot: 0,
                kind: 7,
                troops: 7810,
                soldiers: troops({0: 7810}),
                zone: 1,
                point: 1,
                endsAt: at(100),
              ),
            ),
          )
          .apply(
            MarchGathering(
              slot: 0,
              kind: 2,
              begin: at(100),
              endsAt: at(1632),
              capacity: 100007,
            ),
          );
      expect(state.map.loads, [
        LoadSample(troops({0: 7810}), 100007),
      ]);
      final login = const AccountState().apply(
        MarchesLoaded([
          March(
            slot: 3,
            kind: 2,
            troops: 1033,
            soldiers: troops({0: 1033}),
            zone: 1,
            point: 1,
            endsAt: at(100),
            maxLoad: 13227,
          ),
        ], slots: 5),
      );
      expect(login.map.marchSlots, 5);
      expect(login.map.loads.single.capacity, 13227);
    });
  });

  group('mines', () {
    List<MapTile> pick(
      List<MapTile> tiles, {
      bool higherFirst = true,
      Map<int, double>? stocks,
      Set<(int, int)> taken = const {},
    }) => GatherPlanner.mines(
      tiles: tiles,
      castle: castle,
      kinds: {1, 2, 3, 4, 5},
      levels: {1, 2, 3, 4, 5},
      minimum: 10000,
      maxUnits: 60,
      higherFirst: higherFirst,
      taken: taken,
      now: at(0),
      stocks: stocks,
    );

    test('only free mines of the chosen kinds, levels and size, near', () {
      final good = mine(4, 0, level: 2);
      final found = pick([
        good,
        mine(2, 2, gatherer: 'Someone'),
        mine(0, 4, kind: 6),
        mine(-2, 2, level: 6),
        mine(2, -2, left: 9000),
        mine(80, 0),
        mine(-4, 0, kind: 8),
      ]);
      expect(found, [good]);
      expect(pick([good], taken: {(good.zone, good.point)}), isEmpty);
    });

    test(
      'higher level first, else nearest; or the resource the castle lacks',
      () {
        final near2 = mine(2, 0, level: 2);
        final far4 = mine(20, 0, level: 4, kind: 4);
        expect(pick([near2, far4]), [far4, near2]);
        expect(pick([near2, far4], higherFirst: false), [near2, far4]);
        expect(pick([near2, far4], stocks: {1: 900.0, 4: 5000.0}), [
          near2,
          far4,
        ]);
      },
    );

    test('lowest holdings: stock, bag boxes and loads on the road', () {
      March carrying(int pointKind, {int capacity = 0, int? loot}) => March(
        slot: pointKind,
        kind: March.gathering,
        troops: 100,
        soldiers: const {(0, 1): 100},
        zone: 0,
        point: 0,
        endsAt: at(60),
        maxLoad: capacity,
        pointKind: pointKind,
        loot: loot,
      );
      Map<int, double> hold({
        Map<int, int> owned = const {},
        Map<int, int> weights = const {},
        List<March> marches = const [],
      }) => GatherPlanner.holdings(
        owned: owned,
        weights: weights,
        marches: marches,
        perSoldier: const {(0, 1): 7},
        factor: 2,
      );

      final owned = {1: 50000, 2: 20000, 3: 30000, 4: 30000, 5: 30000};
      expect(hold(owned: owned)[2], 20000);
      final road = hold(
        owned: owned,
        marches: [
          carrying(2),
          carrying(3, capacity: 9000),
          carrying(4, capacity: 9000, loot: 500),
        ],
      );
      expect(road[2], 20000 + 100 * 7 * 2);
      expect(road[3], 39000);
      expect(road[4], 30500);
      expect(hold(owned: owned, weights: {5: 3})[5], 10000);
    });

    test('march time: straight X / Y distance x slowest speed x pace', () {
      final trips = [
        for (final (dx, dy, seconds) in [
          (-46, 64, 216),
          (-31, 75, 223),
          (-42, 50, 179),
        ])
          TripSample(marchDistance(castle, near(dx, dy)), seconds, const {
            (0, 1): 1000,
          }),
      ];
      final pace = Travel.pace(trips, speeds, heroes: false);
      expect(pace, closeTo(Travel.unmeasuredArmyPace, 0.001));
      for (final t in trips) {
        expect(Travel.seconds(t.distance, pace, 7), t.seconds);
      }
      expect(Travel.slowest({(0, 1): 5, (3, 1): 1}, speeds), 9);
      expect(Travel.fastest({(0, 1): 5, (2, 1): 1}, speeds), 5);
      expect(
        Travel.pace(const [], speeds, heroes: true),
        Travel.heroPace,
        reason: 'nothing seen yet',
      );
    });
  });

  group('planner', () {
    final gather = const AccountSettings().withFlag(
      BoolSetting.autoGather,
      true,
    );
    final food = mine(4, 0, level: 2, left: 100000);

    AccountState ready({
      List<March> out = const [],
      SoldierGrid soldiers = const {(0, 1): 27296},
      List<MapTile> tiles = const [],
    }) => const AccountState()
        .apply(
          RoleLoaded(
            gems: 0,
            stamina: 0,
            castleZone: castle.$1,
            castlePoint: castle.$2,
          ),
        )
        .apply(SoldiersLoaded(soldiers))
        .apply(MarchesLoaded(out, slots: 5))
        .apply(MapTilesReceived(tiles: tiles, updates: const []));
    List<Intent> decide(
      AccountState state, {
      AccountSettings? s,
      bool fresh = true,
      Set<String> givenUp = const {},
      DateTime? recalledAt,
      DateTime? now,
    }) => AutoPlanner.decide(
      state: state,
      settings: s ?? gather,
      tables: tables,
      now: now ?? at(1000),
      mapFresh: fresh,
      givenUp: givenUp,
      recalledAt: recalledAt,
    ).where((i) => i.key.startsWith('gather') || i.key == 'map:scan').toList();

    March out(int slot, {int pointKind = 1}) => March(
      slot: slot,
      kind: 2,
      troops: 1,
      zone: 9,
      point: slot,
      endsAt: at(9000),
      pointKind: pointKind,
    );

    test('lowest holdings: food boxes in the bag send it to stone', () {
      final stone = mine(-4, 0, level: 2, kind: 2, left: 100000);
      Resource has(int stock) => Resource(stock: stock, perHour: 0);
      final stocked = ready(tiles: [food, stone]).apply(
        ResourcesLoaded({
          ResourceKind.food: has(10000),
          ResourceKind.stone: has(50000),
          ResourceKind.wood: has(90000),
          ResourceKind.ore: has(90000),
          ResourceKind.gold: has(90000),
        }),
      );
      final lowest = gather.withFlag(BoolSetting.gatherLowestStock, true);
      GatherAction? sent(AccountState s) =>
          decide(s, s: lowest).single.action as GatherAction?;

      expect(sent(stocked)?.mineKind, 1);
      final boxes = stocked.apply(
        const BagPartLoaded(first: true, items: {1009: 2}),
      );
      expect(sent(boxes)?.mineKind, 2);
    });

    test('realm open: its mine of the lowest kind, no map scan', () {
      Resource has(int stock) => Resource(stock: stock, perHour: 0);
      final open = ready()
          .apply(RealmAccessLoaded(at(90000)))
          .apply(
            ResourcesLoaded({
              ResourceKind.food: has(50000),
              ResourceKind.stone: has(10000),
            }),
          );
      final onlyFood = gather.withFlag(BoolSetting.gatherStone, false);

      final send = decide(open, fresh: false, s: onlyFood).single;
      final action = send.action as GatherAction;
      expect(action.inRealm, isTrue);
      expect((action.zone, action.point), realmTileAt(9, 3));
      expect(action.mineKind, 1);
      expect(action.level, 5);
      expect(
        (decide(open, fresh: false).single.action as GatherAction).mineKind,
        2,
      );
      final (zone, point) = realmTileAt(9, 3);
      final busy = open.apply(
        MarchesLoaded([
          March(
            slot: 0,
            kind: March.realmGatherMarching,
            troops: 1,
            zone: zone,
            point: point,
            endsAt: at(9000),
            pointKind: 1,
          ),
        ], slots: 5),
      );
      expect(
        (decide(busy, fresh: false, s: onlyFood).single.action as GatherAction)
            .point,
        realmTileAt(11, 3).$2,
      );
      final off = gather.withFlag(BoolSetting.realmGather, false);
      expect(
        decide(open, fresh: false, s: off).single.action,
        isA<ScanMapAction>(),
      );
      expect(
        decide(open, fresh: false, now: at(100000)).single.action,
        isA<ScanMapAction>(),
      );
    });

    test('off by default; on: scan first, then the best mine', () {
      final state = ready(tiles: [food]);
      expect(decide(state, s: const AccountSettings()), isEmpty);
      final scan = decide(state, fresh: false).single;
      expect(scan.action, ScanMapAction(castle.$1, castle.$2, 2));
      expect(scan.sentInDryRun, isTrue);
      final send = decide(state).single;
      expect(
        send.action,
        GatherAction(
          zone: food.zone,
          point: food.point,
          troops: const {(0, 1): 4762},
          mineKind: 1,
          level: 2,
          amount: 100000,
        ),
      );
      expect(send.why, const MineFree(loadKnown: false));
    });

    test(
      'a daily gather quest open: the next march goes there, even unticked',
      () {
        final wood = mine(6, 0, kind: 4, level: 2, left: 100000);
        final state = ready(tiles: [food, wood]).apply(
          const DailyQuestsLoaded(
            DailyQuests(
              points: 0,
              chests: 0,
              progress: {137: DailyQuests.collected, 139: 15300},
              goals: {137: 100000, 139: 100000},
            ),
          ),
        );
        final only = gather.withFlag(BoolSetting.gatherWood, false);
        expect(
          (decide(state, s: only).single.action! as GatherAction).mineKind,
          1,
          reason: 'off: the ticked kinds',
        );
        final daily = only.withFlag(BoolSetting.gatherDaily, true);
        expect(
          (decide(state, s: daily).single.action! as GatherAction).mineKind,
          4,
        );
        final busy = state.apply(
          MarchesLoaded([out(1, pointKind: 4)], slots: 5),
        );
        expect(
          (decide(busy, s: daily).single.action! as GatherAction).mineKind,
          1,
          reason: 'a march already gathers wood',
        );
      },
    );

    test('an unticked quest kind takes only what the quest still needs', () {
      DailyQuestsLoaded quest(int got) => DailyQuestsLoaded(
        DailyQuests(
          points: 0,
          chests: 0,
          progress: {139: got},
          goals: const {139: 100000},
        ),
      );
      final wood = mine(6, 0, kind: 4, level: 2, left: 900000);
      final daily = gather
          .withFlag(BoolSetting.gatherWood, false)
          .withFlag(BoolSetting.gatherDaily, true)
          .withFlag(BoolSetting.gatherWholeOnly, true);
      final small = decide(
        ready(tiles: [food, wood]).apply(quest(40000)),
        s: daily,
      ).single;
      final march = small.action! as GatherAction;
      expect(march.mineKind, 4);
      expect(march.amount, 63000);
      expect(small.why, const DailyGatherShort(60000));
      expect(
        GatherPlanner.baseLoad(march.troops, loads) *
            GatherPlanner.unmeasuredFactor,
        lessThan(63000 + 100),
      );
      final noWood = decide(
        ready(tiles: [food]).apply(quest(0)),
        s: daily.withFlag(BoolSetting.gatherWholeOnly, false),
      ).single;
      expect(
        (noWood.action! as GatherAction).mineKind,
        1,
        reason: 'no quest mine near: the ticked kinds',
      );
    });

    test('with a trip seen, just enough troops', () {
      final state = ready(tiles: [food]).apply(
        MarchesLoaded([
          March(
            slot: 4,
            kind: 2,
            troops: 7810,
            soldiers: troops({0: 7810}),
            zone: 9,
            point: 9,
            endsAt: at(9000),
            maxLoad: 100007,
            pointKind: 1,
          ),
        ], slots: 5),
      );
      final send = decide(state).single.action! as GatherAction;
      expect(send.troops, troops({0: 7810}));
    });

    test('few troops: shared by the marches still free', () {
      final big = mine(4, 0, left: 1000000);
      final state = ready(tiles: [big], soldiers: {(0, 1): 3000});
      final two = decide(state).single.action! as GatherAction;
      expect(two.troops, troops({0: 1500}), reason: 'default: 2 armies');
      final all = gather.withNumber(IntSetting.maxGatherArmies, 0);
      final five = decide(state, s: all).single.action! as GatherAction;
      expect(five.troops, troops({0: 600}), reason: '5 free slots');
    });

    test('a realm march at its mine teaches the load too', () {
      final state = ready().apply(
        MarchesLoaded([
          March(
            slot: 1,
            kind: March.realmGathering,
            troops: 7810,
            soldiers: troops({0: 7810}),
            zone: 9,
            point: 9,
            endsAt: at(9000),
            maxLoad: 100007,
          ),
        ], slots: 5),
      );
      expect(state.map.loads, hasLength(1));
    });

    test('limits: armies out, spare slots, troops home', () {
      final state = ready(tiles: [food], out: [out(0), out(1)]);
      expect(decide(state), isEmpty, reason: '2 out = the default most');
      final all = gather.withNumber(IntSetting.maxGatherArmies, 0);
      expect(decide(state, s: all).single.action, isA<GatherAction>());
      final spare = all
          .withFlag(BoolSetting.keepSpareArmy, true)
          .withNumber(IntSetting.spareArmies, 3);
      expect(decide(state, s: spare), isEmpty, reason: '2 out + 3 spare = 5');
      expect(
        decide(ready(tiles: [food], soldiers: {(0, 1): 1})).single.blocked,
        const NoTroopsHome(),
      );
    });

    test('no mine, a mine given up, an attack coming, after a recall', () {
      expect(decide(ready()).single.blocked, const NoMineNear());
      final key = 'gather:${food.zone}:${food.point}';
      expect(
        decide(ready(tiles: [food]), givenUp: {key}).single.blocked,
        const NoMineNear(),
      );
      final attacked = ready(tiles: [food]).apply(
        WatchLineAdded(WatchLine(lineId: 1, kind: 5, arrivesAt: at(1040))),
      );
      expect(decide(attacked), isEmpty);
      expect(decide(ready(tiles: [food]), recalledAt: at(0)), isEmpty);
      expect(
        decide(
          ready(tiles: [food]),
          recalledAt: at(1000 - 31 * 60),
        ).single.action,
        isA<GatherAction>(),
      );
    });

    test('a mine someone else marches to: skipped', () {
      final wood = mine(6, 0, kind: 4, level: 2, left: 100000);
      MapLine to((int, int) tile, String owner) => MapLine(
        id: owner.hashCode,
        owner: owner,
        ownerTag: '',
        kingdom: 1,
        from: (1, 1),
        to: tile,
        begin: at(900),
        seconds: 600,
      );
      AccountState withLine(MapLine l) => ready(
        tiles: [food, wood],
      ).apply(MapTilesReceived(tiles: const [], updates: const [], lines: [l]));
      GatherAction? sent(AccountState state) => AutoPlanner.decide(
        state: state,
        settings: gather,
        tables: tables,
        now: at(1000),
        mapFresh: true,
        lordName: 'Me',
      ).map((i) => i.action).whereType<GatherAction>().firstOrNull;
      final first = sent(ready(tiles: [food, wood]))!;
      final there = (first.zone, first.point);
      final other = there == (food.zone, food.point)
          ? (wood.zone, wood.point)
          : (food.zone, food.point);
      final rival = sent(withLine(to(there, 'Rival')))!;
      expect((rival.zone, rival.point), other);
      final own = sent(withLine(to(there, 'Me')))!;
      expect((own.zone, own.point), there, reason: 'our own line is fine');
    });

    test('only mines it can empty, when asked', () {
      final whole = gather.withFlag(BoolSetting.gatherWholeOnly, true);
      final big = mine(4, 0, left: 10000000);
      expect(
        decide(ready(tiles: [big]), s: whole).single.blocked,
        const NoMineNear(),
      );
      expect(decide(ready(tiles: [big])).single.action, isA<GatherAction>());
    });

    test('too long a walk for the troops it would send: skipped', () {
      final minute = gather.withNumber(IntSetting.gatherWalkMinutes, 1);
      final far = mine(25, 1, left: 50000);
      final home = const {(0, 1): 27296, (2, 1): 10};
      expect(
        decide(
          ready(tiles: [far], soldiers: home),
          s: minute,
        ).single.blocked,
        const NoMineNear(),
      );
      expect(
        decide(ready(tiles: [far], soldiers: home)).single.action,
        isA<GatherAction>(),
        reason: '10 minutes is enough',
      );
    });

    test('each march out teaches the pace', () {
      final state = ready().apply(
        MarchStarted(
          March(
            slot: 0,
            kind: 7,
            troops: 1000,
            soldiers: const {(0, 1): 1000},
            zone: near(3, 3).$1,
            point: near(3, 3).$2,
            begin: at(1000),
            endsAt: at(1012),
          ),
        ),
      );
      expect(state.map.trips.single.seconds, 12);
      expect(state.map.trips.single.distance, closeTo(sqrt(18), 1e-9));
    });
  });
}
