import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/energy_cap.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/entities/realm.dart';
import '../../account_state/domain/entities/world.dart';
import '../../account_state/domain/gear_sets.dart';
import '../../settings/domain/entities/account_settings.dart';
import 'auto_planner.dart';
import 'entities/intent.dart';
import 'gear_planner.dart';
import 'hunt_planner.dart';

abstract final class RealmHuntPlanner {
  static const _huntResearch = 75;
  static const _hitEnergy = [3000, 5000, 8000, 14000, 18000];

  static bool isOn(
    AccountState state,
    AccountSettings settings,
    DateTime now,
  ) => settings.flag(BoolSetting.realmHunt) && state.realm.isOpen(now);

  // As the game checks: research, no hunt out, energy
  static List<Intent> hunt(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    DateTime now,
    int? lordLevel,
    Set<(int, int)> gearSkipped,
  ) {
    final monster = state.realm.monster;
    final energy = state.energy;
    final marches = state.map.marches;
    final research = state.research;
    final cap = EnergyCap.of(state, tables);
    if (monster == null ||
        energy == null ||
        marches == null ||
        research == null ||
        cap == null ||
        AutoPlanner.danger(state, settings, now) ||
        marches.any((m) => m.slot == March.huntSlot)) {
      return const [];
    }
    final wantedId = settings.number(IntSetting.realmMonster);
    final wantedLevel = settings.number(IntSetting.realmMonsterLevel);
    bool learned(int level) =>
        (research.levels[_huntResearch + level] ?? 0) > 0;
    if (_needsSummon(monster, wantedId, wantedLevel)) {
      if (!learned(wantedLevel)) {
        return [
          Intent(
            key: 'hunt:realm',
            why: const RealmMonsterGone(),
            blocked: HuntResearchMissing(wantedLevel),
          ),
        ];
      }
      if (monster.autoHits > 0) return const [];
      return [
        Intent(
          key: 'hunt:realm:summon:${monster.serial}',
          why: const RealmMonsterGone(),
          action: RealmSummonAction(wantedId, wantedLevel),
        ),
      ];
    }
    if (!learned(monster.level)) {
      return [
        Intent(
          key: 'hunt:realm',
          why: const MonsterAlive(),
          blocked: HuntResearchMissing(monster.level),
        ),
      ];
    }
    final uncapped = energy.at(now);
    final points = uncapped < cap.value ? uncapped : cap.value;
    final cost = _hitEnergy[monster.level - 1];
    final fresh = monster.hpPercent >= RealmMonster.fullHp;
    final lastHit = state.realm.lastHitAt;
    final goingOn =
        lastHit != null &&
        !lastHit.isBefore(energy.recoveredAt) &&
        !(fresh && settings.flag(BoolSetting.huntStopAfterKill));
    final start =
        (EnergyCap.steady(state, tables) ?? cap.value) *
        settings.number(IntSetting.huntStartPercent) ~/
        100;
    if (!goingOn && points < start) return const [];
    final target = settings.number(IntSetting.huntDailyTarget);
    final kills = HuntPlanner.killsToday(state.map.reports, now);
    if (fresh && target > 0 && kills >= target) {
      return [
        Intent(
          key: 'hunt:realm',
          why: EnergyReady(points),
          blocked: DailyTargetDone(kills),
        ),
      ];
    }
    if (points < cost) {
      final item = settings.flag(BoolSetting.huntEnergyItems)
          ? HuntPlanner.energyItem(state.bag, tables.energyItems, cost - points)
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
      return const [];
    }
    final heroes = HuntPlanner.team(
      counter: tables.monsterKinds[monster.id]?.counter ?? 0,
      chosen: settings.flag(BoolSetting.huntChosenHeroes),
      agiHeroes: settings.list(ListSetting.huntAgiHeroes),
      intHeroes: settings.list(ListSetting.huntIntHeroes),
      lastTeam: state.realm.team.isEmpty
          ? state.map.huntHeroes
          : state.realm.team,
      owned: state.heroes,
      heroKinds: tables.heroKinds,
      away: state.awayHeroes(now),
    );
    if (heroes.every((id) => id == 0)) {
      return [
        Intent(
          key: 'hunt:realm',
          why: const MonsterAlive(),
          blocked: const NoHeroes(),
        ),
      ];
    }
    final swaps = settings.flag(BoolSetting.huntGear)
        ? GearPlanner.gearFor(
            state,
            tables,
            now,
            lordLevel,
            gearSkipped,
            GearSets.hunting,
            const BeforeHunting(),
          )
        : const <Intent>[];
    if (swaps.isNotEmpty) return swaps;
    return [
      Intent(
        key: 'hunt:realm:${monster.serial}:${monster.hpPercent}',
        why: fresh ? EnergyReady(points) : const MonsterAlive(),
        delay: Duration(milliseconds: settings.number(IntSetting.huntDelayMs)),
        action: RealmHitAction(
          heroes: heroes,
          monsterId: monster.id,
          level: monster.level,
          health: monster.hpPercent,
        ),
      ),
    ];
  }

  static bool _needsSummon(RealmMonster monster, int id, int level) {
    if (!monster.isSummoned || monster.isDead) return true;
    final untouched = monster.hpPercent >= RealmMonster.fullHp;
    return untouched && (monster.id != id || monster.level != level);
  }
}
