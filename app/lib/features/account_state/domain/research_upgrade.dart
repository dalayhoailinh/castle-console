import 'package:equatable/equatable.dart';

import '../../../core/tables/game_tables.dart';
import 'entities/account_state.dart';
import 'level_costs.dart';

class ResearchUpgrade extends Equatable {
  static const _academy = 10;

  final int toLevel;
  final ResearchLevel level;
  final Map<ResourceKind, int> missingResources;
  final int? missingAcademy;
  final List<(int id, int level)> missingResearch;
  final Map<int, int> missingItems; // item -> how many short
  final int missingMana;

  const ResearchUpgrade({
    required this.toLevel,
    required this.level,
    required this.missingResources,
    required this.missingAcademy,
    required this.missingResearch,
    this.missingItems = const {},
    this.missingMana = 0,
  });

  bool get isReady => missingResources.isEmpty && canStart;

  bool get canStart =>
      missingAcademy == null &&
      missingResearch.isEmpty &&
      missingItems.isEmpty &&
      missingMana == 0 &&
      !missingResources.containsKey(ResourceKind.anima);

  static ResearchUpgrade? next(
    GameTables tables,
    AccountState state,
    int researchId,
  ) {
    final research = state.research;
    final buildings = state.buildings;
    if (research == null || buildings == null || state.resources.isEmpty) {
      return null;
    }
    final toLevel = (research.levels[researchId] ?? 0) + 1;
    final level = tables.researchLevels[(researchId, toLevel)];
    if (level == null) return null;

    final have = state.bag?[level.item] ?? 0;
    final anima = state.resources[ResourceKind.anima]?.stock ?? 0;
    final mana = state.other.mana ?? 0;
    var academy = 0;
    for (final b in buildings) {
      if (b.buildId == _academy && b.level > academy) academy = b.level;
    }
    return ResearchUpgrade(
      toLevel: toLevel,
      level: level,
      missingResources: {
        ...LevelCosts.shortBy(level.cost, state.resources),
        if (level.anima > anima) ResourceKind.anima: level.anima - anima,
      },
      missingAcademy: academy < level.academyLevel ? level.academyLevel : null,
      missingResearch: [
        for (final (id, need) in level.requires)
          if ((research.levels[id] ?? 0) < need) (id, need),
      ],
      missingItems: {
        if (level.item != 0 && have < level.itemCount)
          level.item: level.itemCount - have,
      },
      missingMana: level.mana > mana ? level.mana - mana : 0,
    );
  }

  @override
  List<Object?> get props => [
    toLevel,
    level.cost.seconds,
    missingResources,
    missingAcademy,
    missingResearch,
    missingItems,
    missingMana,
  ];
}
