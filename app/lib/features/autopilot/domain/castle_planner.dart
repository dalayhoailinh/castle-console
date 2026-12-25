import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/bag_resources.dart';
import '../../account_state/domain/cargo_value.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/entities/quests.dart';
import '../../account_state/domain/level_costs.dart';
import '../../account_state/domain/research_upgrade.dart';
import '../../account_state/domain/troop_training.dart';
import '../../settings/domain/entities/account_settings.dart';
import 'auto_planner.dart';
import 'build_planner.dart';

import 'dart:math';

import 'entities/intent.dart';
import 'target_chains.dart';

abstract final class CastlePlanner {
  static List<Intent> talents(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
  ) {
    final talents = state.talents;
    if (!settings.flag(BoolSetting.autoTalents) ||
        talents == null ||
        talents.unspent <= 0) {
      return const [];
    }
    final wanted = <int, int>{};
    void want(int id, int level) {
      final top = min(level, tables.talentMaxLevels[id] ?? 0);
      if (top <= (wanted[id] ?? 0)) return;
      wanted[id] = top;
      if (tables.talentNeeds[id] case (final need, final needLevel)) {
        want(need, needLevel);
      }
    }

    settings.targets(TargetSetting.talents).forEach(want);
    final levels = {...talents.levels};
    final adds = <int, int>{};
    var points = talents.unspent;
    for (var moved = true; moved && points > 0;) {
      moved = false;
      for (final id in wanted.keys.toList()..sort()) {
        final level = levels[id] ?? 0;
        final need = tables.talentNeeds[id];
        final ready = need == null || (levels[need.$1] ?? 0) >= need.$2;
        if (!ready || level >= wanted[id]!) continue;
        if (!adds.containsKey(id) &&
            adds.length >= AutoPlanner.talentsPerOrder) {
          continue;
        }
        final add = min(wanted[id]! - level, points);
        levels[id] = level + add;
        adds[id] = (adds[id] ?? 0) + add;
        points -= add;
        moved = true;
        if (points == 0) break;
      }
    }
    if (adds.isEmpty) return const [];
    return [
      Intent(
        key: 'talents:${talents.unspent}:${adds.keys.join(',')}',
        why: TalentPointsFree(talents.unspent),
        action: TalentAction(adds),
        oncePerSession: true,
      ),
    ];
  }

  static List<Intent> cargo(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
  ) {
    final ship = state.quests.cargo;
    if (!settings.flag(BoolSetting.cargoTrade) || ship == null) {
      return const [];
    }
    for (var slot = 0; slot < ship.offers.length; slot++) {
      final offer = ship.offers[slot];
      if (!ship.isOpen(slot) || !_cargoWanted(offer, settings, tables)) {
        continue;
      }
      final pay = offer.pay!;
      final short = BagResources.shortfall({
        pay: offer.payAmount,
      }, state.resources);
      final boxes = short.isEmpty
          ? const <(int, int)>[]
          : settings.flag(BoolSetting.cargoUseBag)
          ? BagResources.cover(short, state.bag ?? const {}, tables)
          : null;
      if (boxes == null) continue;
      return [
        Intent(
          key:
              'cargo:$slot:${ship.resetAt.millisecondsSinceEpoch}:${offer.item}',
          why: CargoOffered(offer.stars),
          action: CargoTradeAction(slot, offer, boxes: boxes),
          oncePerSession: true,
        ),
      ];
    }
    return const [];
  }

  static bool _cargoWanted(
    CargoOffer offer,
    AccountSettings settings,
    GameTables tables,
  ) {
    final mayPay = AutoPlanner.cargoPay[offer.pay];
    if (mayPay == null ||
        offer.stars < settings.number(IntSetting.cargoMinStars)) {
      return false;
    }
    final boxes = CargoValue.boxes(tables, offer);
    final moreOfTheSame =
        boxes != null && boxes.$1 == offer.pay && boxes.$2 > offer.payAmount;
    final anyPay = settings.number(IntSetting.cargoAnyPayStars);
    if (!settings.flag(mayPay) &&
        !moreOfTheSame &&
        (anyPay == 0 || offer.stars < anyPay)) {
      return false;
    }
    final resource = tables.resourceItems[offer.item]?.$1;
    if (resource == null && settings.flag(BoolSetting.cargoResourceOnly)) {
      return false;
    }
    final skip = AutoPlanner.cargoSkip[resource];
    if (skip != null && settings.flag(skip)) {
      return false;
    }
    return !(tables.speedupItems.containsKey(offer.item) &&
        settings.flag(BoolSetting.cargoSkipSpeedups));
  }

  // Wonder siege research: in the tables, locked in the game
  static const _lockedResearch = {238, 242, 246};

  static List<Intent> research(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    Set<String> givenUp,
    TargetChains chains,
  ) {
    final research = state.research;
    if (!settings.flag(BoolSetting.autoResearch) ||
        research == null ||
        research.isBusy) {
      return const [];
    }
    final candidates = <(int, ResearchUpgrade)>[
      for (final id in tables.researchMaxLevels.keys)
        if (!_lockedResearch.contains(id) &&
            (research.levels[id] ?? 0) <
                chains.researchTarget(settings, tables, id))
          if (ResearchUpgrade.next(tables, state, id) case final up?
              when up.canStart)
            (id, up),
    ];
    final technolabe = _technolabe(
      state,
      settings,
      tables,
      candidates,
      givenUp,
    );
    if (technolabe != null) return [technolabe];
    candidates.sort((a, b) {
      final byTime = a.$2.level.cost.seconds.compareTo(b.$2.level.cost.seconds);
      return byTime != 0 ? byTime : a.$1.compareTo(b.$1);
    });
    for (final (id, up) in candidates) {
      final boxes = BuildPlanner.bagFor(
        state,
        settings,
        tables,
        LevelCosts.amounts(up.level.cost),
      );
      final key = 'research:$id:${up.toLevel}';
      if (boxes == null || givenUp.contains(key)) continue;
      return [
        Intent(
          key: key,
          why: ResearchReady(up.level.cost.seconds, fromBag: boxes.isNotEmpty),
          action: ResearchAction(id, up.toLevel, boxes: boxes),
          oncePerSession: true,
        ),
      ];
    }
    return const [];
  }

  static Intent? _technolabe(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    List<(int, ResearchUpgrade)> candidates,
    Set<String> givenUp,
  ) {
    final castleLevel = [
      for (final b in state.buildings ?? const <Building>[])
        if (b.buildId == AutoPlanner.castle) b.level,
    ].firstOrNull;
    final technolabes = state.bag?[AutoPlanner.technolabeItem] ?? 0;
    if (!settings.flag(BoolSetting.useTechnolabe) ||
        technolabes <= 0 ||
        castleLevel == null ||
        castleLevel < AutoPlanner.technolabeCastle) {
      return null;
    }
    final percent = settings.number(IntSetting.technolabeFromPercent);
    final minPower = settings.number(IntSetting.technolabeMinPower);
    (int, ResearchUpgrade, int)? best;
    for (final (id, up) in candidates) {
      final top = tables.researchMaxLevels[id] ?? 0;
      final current = up.toLevel - 1;
      final nearTop = top == 1 || current * 100 >= percent * top;
      if (!nearTop || up.level.power < minPower) continue;
      // high levels take several: Wall III 10 takes 15
      if (up.level.technolabesNeeded > technolabes) continue;
      if (givenUp.contains('technolabe:$id:${up.toLevel}')) continue;
      if (best == null || up.level.cost.seconds > best.$2.level.cost.seconds) {
        best = (id, up, top);
      }
    }
    if (best == null) return null;
    final (id, up, top) = best;
    return Intent(
      key: 'technolabe:$id:${up.toLevel}',
      why: TechnolabeReady(up.toLevel, top, up.level.power),
      action: TechnolabeAction(id, up.toLevel),
      oncePerSession: true,
    );
  }

  static List<Intent> train(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    Set<String> givenUp,
  ) {
    final training = state.army.training; // null = idle
    if (!settings.flag(BoolSetting.autoTrain) ||
        state.army.soldiers == null ||
        (training?.isBusy ?? false)) {
      return const [];
    }
    final capacity = TroopTraining.capacity(state, tables) ?? 0;
    final limit = settings.number(IntSetting.barracksLimit);
    final batch = limit > 0 && limit < capacity ? limit : capacity;
    if (batch <= 0) return const [];
    final targets = settings.targets(TargetSetting.troops);
    final start = settings.flag(BoolSetting.rotateTraining) && training != null
        ? AutoPlanner.troopOrder.indexOf((training.kind, training.tier)) + 1
        : 0;
    for (var i = 0; i < AutoPlanner.troopOrder.length; i++) {
      final (kind, tier) =
          AutoPlanner.troopOrder[(start + i) % AutoPlanner.troopOrder.length];
      final target = targets[TargetKeys.troop(kind, tier)] ?? 0;
      final owned = TroopTraining.owned(state, kind, tier);
      final key = 'train:$kind:$tier:$owned';
      if (owned >= target ||
          givenUp.contains(key) ||
          !TroopTraining.unlocked(state, tables, kind, tier)) {
        continue;
      }
      final count = _payable(
        state,
        settings,
        tables,
        TroopTraining.cost(state, tables, kind, tier, 1),
        min(batch, target - owned),
      );
      if (count <= 0) continue;
      final boxes = BuildPlanner.bagFor(
        state,
        settings,
        tables,
        TroopTraining.cost(state, tables, kind, tier, count),
      );
      if (boxes == null) continue;
      return [
        Intent(
          key: key,
          why: TroopsShort(
            kind,
            tier,
            owned,
            target,
            fromBag: boxes.isNotEmpty,
          ),
          action: TrainAction(kind, tier, count, boxes: boxes),
        ),
      ];
    }
    return const [];
  }

  static int _payable(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    Map<ResourceKind, int> unit,
    int want,
  ) {
    if (unit.isEmpty) return 0;
    final bag = settings.flag(BoolSetting.useBagResources)
        ? state.bag ?? const <int, int>{}
        : const <int, int>{};
    var count = want;
    for (final MapEntry(key: kind, value: price) in unit.entries) {
      final stock = state.resources[kind];
      final have =
          BagResources.leftInTenMinutes(stock) +
          BagResources.total(bag, tables, kind);
      count = min(count, have ~/ price);
    }
    return count;
  }

  static bool _wasteful(
    Map<ResourceKind, int> cost,
    List<(int, int)> boxes,
    GameTables tables,
  ) {
    final opened = {for (final (item, count) in boxes) item: count};
    return cost.entries.any((e) {
      final total = BagResources.total(opened, tables, e.key);
      return total - e.value > AutoPlanner.maxHealSpill && total > 10 * e.value;
    });
  }

  static List<Intent> heal(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
  ) {
    final hospital = state.army.hospital;
    if (!settings.flag(BoolSetting.autoHeal) ||
        hospital == null ||
        hospital.healing.isNotEmpty ||
        hospital.healingEndsAt != null ||
        hospital.injured.isEmpty) {
      return const [];
    }
    final injured = hospital.injured;
    final cost = TroopTraining.healCost(tables, injured);
    final boxes = BuildPlanner.bagFor(state, settings, tables, cost);
    if (boxes == null || _wasteful(cost, boxes, tables)) return const [];
    final count = injured.values.fold(0, (a, b) => a + b);
    return [
      Intent(
        key: 'heal:$count',
        why: TroopsInjured(count, fromBag: boxes.isNotEmpty),
        action: HealAction(injured, boxes: boxes),
      ),
    ];
  }
}
