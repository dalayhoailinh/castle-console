import '../../../core/tables/game_tables.dart';
import '../../../core/utils/coordinates.dart';
import '../../account_state/domain/bag_resources.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/entities/world.dart';
import '../../account_state/domain/gear_sets.dart';
import '../../account_state/domain/march_size.dart';
import '../../settings/domain/entities/account_settings.dart';
import 'auto_planner.dart';

import 'dart:math';

import 'entities/intent.dart';
import 'gear_planner.dart';
import 'gather_planner.dart';
import 'travel.dart';

abstract final class FieldPlanner {
  static List<Intent> gather(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    DateTime now,
    bool mapFresh,
    Set<String> givenUp,
    DateTime? recalledAt,
    int? lordLevel,
    Set<(int, int)> gearSkipped,
    String? lordName,
  ) {
    final zone = state.castleZone;
    final point = state.castlePoint;
    final marches = state.map.marches;
    final slots = state.map.marchSlots;
    final castle = state.army.soldiers;
    if (!settings.flag(BoolSetting.autoGather) ||
        zone == null ||
        point == null ||
        marches == null ||
        slots == null ||
        castle == null) {
      return const [];
    }
    final wait = Duration(
      minutes: settings.number(IntSetting.gatherWaitMinutes),
    );
    if (AutoPlanner.danger(state, settings, now) ||
        (recalledAt != null && now.isBefore(recalledAt.add(wait)))) {
      return const [];
    }
    final out = [
      for (final m in marches)
        if (m.slot != March.huntSlot) m,
    ];
    final gathering = out
        .where(
          (m) =>
              m.pointKind >= GatherPlanner.firstMine &&
              m.pointKind <= GatherPlanner.lastMine,
        )
        .length;
    final most = settings.number(IntSetting.maxGatherArmies);
    final spare = settings.flag(BoolSetting.keepSpareArmy)
        ? settings.number(IntSetting.spareArmies)
        : 0;
    final free = slots - out.length - spare;
    if (free <= 0 || (most > 0 && gathering >= most)) return const [];
    final why = SlotFree(free);
    final home = castle.values.fold(0, (a, b) => a + b);
    if (home <= GatherPlanner.keptHome) {
      return [Intent(key: 'gather', why: why, blocked: const NoTroopsHome())];
    }
    final loads = tables.soldierBaseLoads;
    final maxTroops = MarchSize.gathering(state, tables);
    final measured = GatherPlanner.factor(
      state.map.loads,
      loads,
      listed: !castle.keys.any((cell) => cell.$2 == 5),
    );
    final factor = measured ?? GatherPlanner.unmeasuredFactor;
    final holdings = GatherPlanner.holdings(
      owned: {
        for (final (kind, resource) in AutoPlanner.mineResources)
          kind:
              (state.resources[resource]?.stock ?? 0) +
              BagResources.total(state.bag ?? const {}, tables, resource),
      },
      weights: {
        for (final (kind, setting) in AutoPlanner.mineWeights)
          kind: settings.number(setting),
      },
      marches: out,
      perSoldier: loads,
      factor: factor,
    );
    final ticked = {
      for (final (kind, setting) in AutoPlanner.mineKinds)
        if (settings.flag(setting)) kind,
    };
    List<Intent> gearFirst() => !settings.flag(BoolSetting.gatherGear)
        ? const <Intent>[]
        : GearPlanner.gearFor(
            state,
            tables,
            now,
            lordLevel,
            gearSkipped,
            GearSets.gathering,
            const BeforeGathering(),
          );
    final armies = most > 0 ? min(free, most - gathering) : free;
    final share = (GatherPlanner.baseLoad(castle, loads) * factor / armies)
        .floor();
    if (settings.flag(BoolSetting.realmGather) && state.realm.isOpen(now)) {
      final mine = GatherPlanner.realmMine(
        mines: tables.realmMines,
        kinds: ticked,
        holdings: holdings,
        marches: out,
      );
      if (mine == null) {
        return [Intent(key: 'gather', why: why, blocked: const NoMineNear())];
      }
      final troops = GatherPlanner.pick(
        castle,
        share,
        loads,
        factor,
        highFirst: settings.flag(BoolSetting.gatherHighTier),
        maxTroops: maxTroops,
      );
      if (troops.isEmpty) {
        return [Intent(key: 'gather', why: why, blocked: const NoTroopsHome())];
      }
      final swaps = gearFirst();
      if (swaps.isNotEmpty) return swaps;
      return [
        Intent(
          key: 'gather:realm:${mine.zone}:${mine.point}',
          why: MineFree(loadKnown: measured != null),
          action: GatherAction(
            zone: mine.zone,
            point: mine.point,
            troops: troops,
            mineKind: mine.kind,
            level: GatherPlanner.realmLevel,
            amount: (GatherPlanner.baseLoad(troops, loads) * factor).floor(),
            inRealm: true,
          ),
        ),
      ];
    }
    if (!mapFresh) return [AutoPlanner.scan(settings, zone, point)];
    final pace = Travel.pace(
      state.map.trips,
      tables.soldierSlowness,
      heroes: false,
    );
    final walk = settings.number(IntSetting.gatherWalkMinutes) * 60;
    final stocks = settings.flag(BoolSetting.gatherLowestStock)
        ? holdings
        : null;
    final quest = settings.flag(BoolSetting.gatherDaily)
        ? _dailyGatherNeeds(state, tables, out)
        : const <int, int>{};
    List<MapTile> find(Set<int> kinds) => GatherPlanner.mines(
      tiles: state.map.tiles.values,
      castle: (zone, point),
      kinds: kinds,
      levels: {
        for (final (level, setting) in AutoPlanner.mineLevels)
          if (settings.flag(setting)) level,
      },
      minimum: settings.number(IntSetting.gatherMinimum),
      maxUnits: _gatherReach(state, settings, tables),
      higherFirst: settings.flag(BoolSetting.gatherHigherLevel),
      taken: {
        for (final m in out) (m.zone, m.point),
        for (final l in state.map.lines.values)
          if (l.owner != lordName && l.end.isAfter(now)) l.to,
      },
      now: now,
      stocks: stocks,
    );
    for (final mine in [...find(quest.keys.toSet()), ...find(ticked)]) {
      final key = 'gather:${mine.zone}:${mine.point}';
      if (givenUp.contains(key)) continue;
      final left = mine.leftAt(now)!;
      final need = ticked.contains(mine.kind) ? null : quest[mine.kind];
      final whole = settings.flag(BoolSetting.gatherWholeOnly);
      final wanted = need != null
          ? min(left, need + need ~/ 20)
          : whole
          ? left
          : min(left, share);
      final troops = GatherPlanner.pick(
        castle,
        wanted,
        loads,
        factor,
        highFirst: settings.flag(BoolSetting.gatherHighTier),
        maxTroops: maxTroops,
      );
      if (troops.isEmpty) {
        return [Intent(key: 'gather', why: why, blocked: const NoTroopsHome())];
      }
      final seconds = Travel.seconds(
        marchDistance((zone, point), (mine.zone, mine.point)),
        pace,
        Travel.slowest(troops, tables.soldierSlowness),
      );
      if (seconds > walk) continue;
      final capacity = GatherPlanner.baseLoad(troops, loads) * factor;
      if (need == null && whole && capacity < left) {
        continue;
      }
      final swaps = gearFirst();
      if (swaps.isNotEmpty) return swaps;
      return [
        Intent(
          key: key,
          why: need == null
              ? MineFree(loadKnown: measured != null)
              : DailyGatherShort(need),
          action: GatherAction(
            zone: mine.zone,
            point: mine.point,
            troops: troops,
            mineKind: mine.kind,
            level: mine.level ?? 0,
            amount: min(wanted, capacity.floor()),
          ),
        ),
      ];
    }
    return [Intent(key: 'gather', why: why, blocked: const NoMineNear())];
  }

  static double _gatherReach(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
  ) {
    final speeds = tables.soldierSlowness;
    final fastest = Travel.fastest(state.army.soldiers ?? const {}, speeds);
    if (fastest == 0) return 0;
    final pace = Travel.pace(state.map.trips, speeds, heroes: false);
    return settings.number(IntSetting.gatherWalkMinutes) *
        60 /
        (pace * fastest);
  }

  // daily quest kind 22..26 -> mine kind
  static const _dailyMineKinds = {22: 1, 23: 2, 24: 4, 25: 3, 26: 5};

  static Map<int, int> _dailyGatherNeeds(
    AccountState state,
    GameTables tables,
    List<March> out,
  ) {
    final daily = state.quests.daily;
    if (daily == null) return const {};
    final busy = {for (final m in out) m.pointKind};
    final done = daily.done;
    return {
      for (final MapEntry(key: id, value: got) in daily.progress.entries)
        if (_dailyMineKinds[tables.dailyMissions[id]?.kind] case final kind?)
          if (daily.isOpen(id) && !done.contains(id) && !busy.contains(kind))
            kind: tables.dailyMissions[id]!.requirement - got,
    };
  }
}
