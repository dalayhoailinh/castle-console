import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/bag_resources.dart';
import '../../account_state/domain/building_upgrade.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/furniture.dart';
import '../../account_state/domain/level_costs.dart';
import '../../settings/domain/entities/account_settings.dart';
import 'auto_planner.dart';

import 'dart:math';

import 'entities/intent.dart';
import 'shop_planner.dart';
import 'target_chains.dart';

abstract final class BuildPlanner {
  static List<Intent> upgrade(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    DateTime now,
    TargetChains chains,
  ) {
    final buildings = state.buildings;
    if (!settings.flag(BoolSetting.autoUpgrade) || buildings == null) {
      return const [];
    }
    final queues = state.buildQueues;
    final first = queues.elementAtOrNull(0);
    final rented = queues.elementAtOrNull(1);
    final firstFree = first == null || !first.isBusy;
    final rentEnd = rented != null && !rented.isBusy
        ? rented.rentedUntil
        : null;
    final busy = {
      for (final q in queues)
        if (q.isBusy) (q.x, q.y),
    };
    if (!firstFree &&
        rented != null &&
        !rented.isBusy &&
        !(rented.rentedUntil?.isAfter(now) ?? false)) {
      return _rent(state, settings, tables, chains, busy, rented.rentedUntil);
    }
    if (!firstFree && rentEnd == null) return const [];
    final lowestFirst = settings.flag(BoolSetting.buildLowestFirst);
    bool fits(BuildingUpgrade up) =>
        firstFree ||
        rentEnd!.isAfter(now.add(Duration(seconds: up.cost.seconds)));
    final candidates =
        <(Building, BuildingUpgrade)>[
          for (final b in buildings)
            if (!busy.contains((b.x, b.y)) &&
                b.level < chains.buildingTarget(settings, tables, b))
              if (BuildingUpgrade.next(tables, state, b) case final up?
                  when up.missingBuildings.isEmpty &&
                      up.otherNeeds == 0 &&
                      fits(up))
                (b, up),
        ]..sort(
          (a, b) => _order(a, b, (x) => chains.rank(settings, x), lowestFirst),
        );
    final strict = settings.flag(BoolSetting.strictPriority);
    var waiting = 3;
    for (final (b, up) in candidates) {
      final rank = chains.rank(settings, b);
      if (strict && rank > waiting) return const [];
      if (Furniture.needed(tables, state, b) case final level?) {
        // a slot to lift, warehouse pays all
        final bill = Furniture.cost(tables, state, b);
        final paid = bill != null && BagResources.pays(state.resources, bill);
        if (!paid) {
          waiting = min(waiting, rank);
          continue;
        }
        final (done, open) = Furniture.progress(tables, state, b);
        final had = state.furniture[(b.x, b.y)];
        return [
          Intent(
            key:
                'furniture:${b.x}:${b.y}:${had?.slots.join(',')}:${had?.allRaisedTo}',
            why: FurnitureShort(done, open, bill),
            action: UpgradeFurnitureAction(
              x: b.x,
              y: b.y,
              buildId: b.buildId,
              level: level,
            ),
            oncePerSession: true,
          ),
        ];
      }
      final boxes = bagFor(
        state,
        settings,
        tables,
        LevelCosts.amounts(up.cost),
      );
      if (boxes == null) {
        waiting = min(waiting, rank);
        continue;
      }
      if (up.missingItems.isNotEmpty) {
        final buy = _buyFor(state, settings, tables, b, up);
        if (buy != null) return [buy];
        waiting = min(waiting, rank);
        continue;
      }
      return [
        Intent(
          key: 'upgrade:${b.x}:${b.y}:${up.toLevel}',
          why: UpgradeReady(up.cost.seconds, fromBag: boxes.isNotEmpty),
          action: UpgradeBuildingAction(
            x: b.x,
            y: b.y,
            buildId: b.buildId,
            toLevel: up.toLevel,
            boxes: boxes,
          ),
          oncePerSession: true,
        ),
      ];
    }
    return const [];
  }

  static const queueRentGems = 300;
  static const rentHours = 48;

  static List<Intent> _rent(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    TargetChains chains,
    Set<(int, int)> busy,
    DateTime? until,
  ) {
    final gems = state.gems;
    if (!settings.flag(BoolSetting.spendGems) ||
        !settings.flag(BoolSetting.rentBuildQueue) ||
        gems == null ||
        gems - queueRentGems < settings.number(IntSetting.gemReserve)) {
      return const [];
    }
    int? shortest;
    for (final b in state.buildings ?? const <Building>[]) {
      if (busy.contains((b.x, b.y)) ||
          b.level >= chains.buildingTarget(settings, tables, b) ||
          Furniture.needed(tables, state, b) != null) {
        continue;
      }
      final up = BuildingUpgrade.next(tables, state, b);
      if (up == null ||
          up.missingBuildings.isNotEmpty ||
          up.otherNeeds != 0 ||
          up.missingItems.isNotEmpty ||
          up.cost.seconds >= rentHours * 3600 ||
          bagFor(state, settings, tables, LevelCosts.amounts(up.cost)) ==
              null) {
        continue;
      }
      shortest = min(shortest ?? up.cost.seconds, up.cost.seconds);
    }
    if (shortest == null) return const [];
    return [
      Intent(
        key: 'rent:${until?.millisecondsSinceEpoch}',
        why: QueueRentNeeded(shortest),
        action: const RentQueueAction(times: 1, gems: queueRentGems),
        oncePerSession: true,
      ),
    ];
  }

  static int _order(
    (Building, BuildingUpgrade) a,
    (Building, BuildingUpgrade) b,
    int Function(Building) rank,
    bool lowestFirst,
  ) {
    final (ab, aUp) = a;
    final (bb, bUp) = b;
    final order = [
      rank(ab).compareTo(rank(bb)),
      if (lowestFirst) ab.level.compareTo(bb.level),
      aUp.cost.seconds.compareTo(bUp.cost.seconds),
      ab.buildId.compareTo(bb.buildId),
      ab.x.compareTo(bb.x),
      ab.y.compareTo(bb.y),
    ];
    return order.firstWhere((c) => c != 0, orElse: () => 0);
  }

  // Bag boxes for a short cost; null = cannot pay
  static List<(int, int)>? bagFor(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    Map<ResourceKind, int> cost,
  ) {
    if (BagResources.pays(state.resources, cost)) return const [];
    if (!settings.flag(BoolSetting.useBagResources)) return null;
    return BagResources.cover(
      BagResources.shortfall(cost, state.resources),
      state.bag ?? const {},
      tables,
    );
  }

  // First gem pack for missing materials; null = not allowed
  static Intent? _buyFor(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    Building b,
    BuildingUpgrade up,
  ) {
    final gems = state.gems;
    if (!settings.flag(BoolSetting.spendGems) || gems == null) return null;
    var budget = gems - settings.number(IntSetting.gemReserve);
    Intent? first;
    for (final MapEntry(key: item, value: short) in up.missingItems.entries) {
      final setting = AutoPlanner.buildingMaterials[item];
      if (setting == null || !settings.flag(setting)) return null;
      final wholesale = _toTargets(state, settings, tables, item);
      final packs = ShopPlanner.cheapest(
        wholesale > short ? wholesale : short,
        tables.storeItems.where((p) => p.item == item),
      );
      if (packs.isEmpty) return null;
      budget -= ShopPlanner.price(packs);
      if (budget < 0) return null;
      if (first != null) continue;
      final pack = packs.keys.reduce((a, c) => c.count > a.count ? c : a);
      first = Intent(
        key: 'buy:${pack.id}:${state.bag?[item] ?? 0}',
        why: MaterialShort(
          buildId: b.buildId,
          toLevel: up.toLevel,
          item: item,
          short: short,
          buying: packs.entries.fold(0, (n, e) => n + e.key.count * e.value),
        ),
        action: BuyItemAction(
          storeId: pack.id,
          item: item,
          count: pack.count,
          price: pack.gems,
        ),
      );
    }
    return first;
  }

  static int _toTargets(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    int item,
  ) {
    final targets = settings.targets(TargetSetting.buildings);
    final chains = TargetChains.of(state, settings, tables);
    var need = 0;
    for (final b in state.buildings ?? const <Building>[]) {
      final cell = TargetKeys.cell(b.x, b.y);
      final target = max(targets[cell] ?? 0, chains.pulledBuildings[cell] ?? 0);
      for (var level = b.level + 1; level <= target; level++) {
        final group = tables
            .levelsOf(state.buildTable)[(b.buildId, level)]
            ?.group;
        for (final n in tables.buildingNeeds[group] ?? const <BuildingNeed>[]) {
          if (n.kind == BuildingNeed.item && n.condition == item) {
            need += n.amount;
          }
        }
      }
    }
    return need - (state.bag?[item] ?? 0);
  }
}
