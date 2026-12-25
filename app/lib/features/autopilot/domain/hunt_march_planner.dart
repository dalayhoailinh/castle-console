import '../../../core/tables/game_tables.dart';
import '../../../core/utils/coordinates.dart';
import '../../account_state/domain/energy_cap.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/entities/world.dart';
import '../../account_state/domain/gear_sets.dart';
import '../../settings/domain/entities/account_settings.dart';
import 'auto_planner.dart';
import 'entities/intent.dart';
import 'gear_planner.dart';
import 'hunt_planner.dart';
import 'realm_hunt_planner.dart';
import 'travel.dart';

abstract final class HuntMarchPlanner {
  static List<Intent> hunt(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    DateTime now,
    bool mapFresh,
    Set<String> givenUp,
    String? lordName,
    int? lordLevel,
    int? lordKingdom,
    Set<(int, int)> gearSkipped,
  ) {
    if (!settings.flag(BoolSetting.autoHunt)) return const [];
    if (RealmHuntPlanner.isOn(state, settings, now)) {
      return RealmHuntPlanner.hunt(
        state,
        settings,
        tables,
        now,
        lordLevel,
        gearSkipped,
      );
    }
    final zone = state.castleZone;
    final point = state.castlePoint;
    final energy = state.energy;
    final marches = state.map.marches;
    if (zone == null ||
        point == null ||
        energy == null ||
        marches == null ||
        AutoPlanner.danger(state, settings, now) ||
        marches.any((m) => m.slot == March.huntSlot)) {
      return const [];
    }
    final cap = EnergyCap.of(state, tables);
    final uncapped = energy.at(now);
    final points = cap == null || uncapped < cap.value ? uncapped : cap.value;
    const hitCost = HuntPlanner.energyPerHit;
    final delay = Duration(
      milliseconds: settings.number(IntSetting.huntDelayMs),
    );
    List<int> heroes(int monsterId) => HuntPlanner.team(
      counter: tables.monsterKinds[monsterId]?.counter ?? 0,
      chosen: settings.flag(BoolSetting.huntChosenHeroes),
      agiHeroes: settings.list(ListSetting.huntAgiHeroes),
      intHeroes: settings.list(ListSetting.huntIntHeroes),
      lastTeam: state.map.huntHeroes,
      owned: state.heroes,
      heroKinds: tables.heroKinds,
      away: state.awayHeroes(now),
    );
    final last = state.map.reports
        .where((r) => r.kind == ReportKind.monster)
        .firstOrNull;
    final left = last?.healthAfter;
    final max = last?.healthMax;
    final items = settings.flag(BoolSetting.huntEnergyItems);
    List<Intent> geared(Intent hit) {
      if (hit.action == null || !settings.flag(BoolSetting.huntGear)) {
        return [hit];
      }
      final swaps = GearPlanner.gearFor(
        state,
        tables,
        now,
        lordLevel,
        gearSkipped,
        GearSets.hunting,
        const BeforeHunting(),
      );
      return swaps.isEmpty ? [hit] : swaps;
    }

    if (last != null &&
        left != null &&
        left > 0 &&
        max != null &&
        max > 0 &&
        now.difference(last.at) < AutoPlanner.keepTarget) {
      final key = 'hunt:${last.zone}:${last.point}:$left';
      if (!givenUp.contains(key)) {
        final health = left * 100 / max;
        final monster = last.monsterId ?? 0;
        final level = last.monsterLevel ?? 0;
        if (points < hitCost) {
          final item = items
              ? HuntPlanner.energyItem(
                  state.bag,
                  tables.energyItems,
                  hitCost - points,
                )
              : null;
          if (item case (final id, final count)) {
            return [
              Intent(
                key: 'hunt:energy:$id:${state.bag?[id]}',
                why: EnergyLow(points),
                action: UseItemAction(id, count),
              ),
            ];
          }
          if (settings.flag(BoolSetting.huntChat) &&
              (state.social.guild?.tag ?? '').isNotEmpty) {
            final (x, y) = tileXY(last.zone, last.point);
            final where = lordKingdom == null
                ? 'X:$x Y:$y'
                : 'K:$lordKingdom X:$x Y:$y';
            return [
              Intent(
                key: 'hunt:chat:${last.zone}:${last.point}',
                why: EnergyLow(points),
                oncePerSession: true,
                action: ChatAction(
                  ChatAction.guild,
                  '${tables.monsterNames[monster] ?? 'Quái $monster'} '
                  'cấp $level còn ${health.toStringAsFixed(2)}% máu $where',
                ),
              ),
            ];
          }
          return const [];
        }
        return geared(
          _hit(
            key,
            const MonsterAlive(),
            heroes(monster),
            delay,
            zone: last.zone,
            point: last.point,
            level: level,
            monsterId: monster,
            health: health,
          ),
        );
      }
    }

    if (cap == null) return const [];
    final goingOn =
        !settings.flag(BoolSetting.huntStopAfterKill) &&
        last != null &&
        !last.at.isBefore(energy.recoveredAt) &&
        energy.points >= hitCost;
    final need = goingOn
        ? hitCost
        : (EnergyCap.steady(state, tables) ?? cap.value) *
              settings.number(IntSetting.huntStartPercent) ~/
              100;
    if (points < need) return const [];
    final why = EnergyReady(points);
    final target = settings.number(IntSetting.huntDailyTarget);
    final kills = HuntPlanner.killsToday(state.map.reports, now);
    if (target > 0 && kills >= target) {
      return [Intent(key: 'hunt', why: why, blocked: DailyTargetDone(kills))];
    }
    if (!mapFresh) return [AutoPlanner.scan(settings, zone, point)];
    final guildTag = state.social.guild?.tag;
    final avoidGuild = settings.flag(BoolSetting.huntAvoidGuild);
    final monsters = HuntPlanner.monsters(
      tiles: state.map.tiles.values,
      castle: (zone, point),
      levels: {
        for (final (level, setting) in AutoPlanner.monsterLevels)
          if (settings.flag(setting)) level,
      },
      counters: {
        if (settings.flag(BoolSetting.huntMagicPhysical)) 0,
        if (settings.flag(BoolSetting.huntHighPdef)) HuntPlanner.pdefHigh,
        if (settings.flag(BoolSetting.huntHighMdef)) HuntPlanner.mdefHigh,
      },
      counterOf: {
        for (final MapEntry(key: id, value: kind)
            in tables.monsterKinds.entries)
          id: kind.counter,
      },
      kinds: settings.flag(BoolSetting.huntAllMonsters)
          ? null
          : settings.list(ListSetting.huntMonsters).toSet(),
      maxUnits: _huntReach(state, settings, tables),
      priority: settings.huntPriority,
      stealPercent: settings.number(IntSetting.huntStealPercent),
      contested: !settings.flag(BoolSetting.huntAvoidConflict)
          ? const {}
          : {
              for (final line in state.map.lines.values)
                if (line.owner != lordName &&
                    (avoidGuild ||
                        guildTag == null ||
                        guildTag.isEmpty ||
                        line.ownerTag != guildTag))
                  line.to,
            },
    );
    final predict = settings.flag(BoolSetting.huntCombo);
    final available =
        points +
        (items ? HuntPlanner.bagEnergy(state.bag, tables.energyItems) : 0);
    TooStrong? tooStrong;
    for (final m in monsters) {
      final tile = 'hunt:${m.zone}:${m.point}:';
      if (givenUp.any((k) => k.startsWith(tile))) continue;
      final health = m.health ?? 100;
      final share = predict
          ? HuntPlanner.hitShare(state.map.reports, m.monster!, m.level ?? 0)
          : null;
      if (share != null) {
        final hits = HuntPlanner.hitsToKill(share, health);
        final cost = (hits ?? HuntPlanner.maxHits) * hitCost;
        if (cost > available) {
          tooStrong ??= TooStrong(hits, cost, available);
          continue;
        }
      }
      final key = '${tile}new';
      return geared(
        _hit(
          key,
          why,
          heroes(m.monster!),
          delay,
          zone: m.zone,
          point: m.point,
          level: m.level ?? 0,
          monsterId: m.monster!,
          health: health,
        ),
      );
    }
    return [
      Intent(
        key: 'hunt',
        why: why,
        blocked: tooStrong ?? const NoMonsterNear(),
      ),
    ];
  }

  static Intent _hit(
    String key,
    Why why,
    List<int> heroes,
    Duration delay, {
    required int zone,
    required int point,
    required int level,
    required int monsterId,
    required double health,
  }) => heroes.every((id) => id == 0)
      ? Intent(key: 'hunt', why: why, blocked: const NoHeroes())
      : Intent(
          key: key,
          why: why,
          delay: delay,
          action: HuntAction(
            zone: zone,
            point: point,
            heroes: heroes,
            level: level,
            monsterId: monsterId,
            health: health,
          ),
        );

  static double _huntReach(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
  ) =>
      settings.number(IntSetting.huntWalkSeconds) /
      Travel.pace(state.map.trips, tables.soldierSlowness, heroes: true);
}
