import 'package:equatable/equatable.dart';

import '../../../core/tables/game_tables.dart';
import 'entities/account_state.dart';
import 'level_costs.dart';

class BuildingUpgrade extends Equatable {
  final int toLevel;
  final LevelCost cost;
  final Map<ResourceKind, int> missingResources;
  final List<(int buildId, int level)> missingBuildings;
  final Map<int, int> missingItems; // item -> how many short
  final int otherNeeds;

  const BuildingUpgrade({
    required this.toLevel,
    required this.cost,
    required this.missingResources,
    required this.missingBuildings,
    this.missingItems = const {},
    required this.otherNeeds,
  });

  bool get isReady =>
      missingResources.isEmpty &&
      missingBuildings.isEmpty &&
      missingItems.isEmpty;

  static BuildingUpgrade? next(
    GameTables tables,
    AccountState state,
    Building building,
  ) {
    final toLevel = building.level + 1;
    final level = tables.levelsOf(
      state.buildTable,
    )[(building.buildId, toLevel)];
    if (level == null || state.resources.isEmpty) return null;

    final top = <int, int>{};
    for (final b in state.buildings ?? const <Building>[]) {
      if (b.level > (top[b.buildId] ?? 0)) top[b.buildId] = b.level;
    }
    final missingBuildings = <(int, int)>[];
    final missingItems = <int, int>{};
    var other = 0;
    for (final need
        in tables.buildingNeeds[level.group] ?? const <BuildingNeed>[]) {
      if (need.kind == BuildingNeed.item) {
        final have = state.bag?[need.condition] ?? 0;
        if (have < need.amount) {
          missingItems[need.condition] = need.amount - have;
        }
      } else if (need.kind != BuildingNeed.buildingLevel) {
        other++;
      } else if ((top[need.condition] ?? 0) < need.amount) {
        missingBuildings.add((need.condition, need.amount));
      }
    }

    return BuildingUpgrade(
      toLevel: toLevel,
      cost: level.cost,
      missingResources: LevelCosts.shortBy(level.cost, state.resources),
      missingBuildings: missingBuildings,
      missingItems: missingItems,
      otherNeeds: other,
    );
  }

  @override
  List<Object?> get props => [
    toLevel,
    cost.seconds,
    missingResources,
    missingBuildings,
    missingItems,
    otherNeeds,
  ];
}
