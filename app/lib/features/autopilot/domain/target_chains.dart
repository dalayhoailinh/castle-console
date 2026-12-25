import 'dart:math';

import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/building_upgrade.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/research_upgrade.dart';
import '../../settings/domain/entities/account_settings.dart';

class TargetChains {
  static const academy = 10;
  static const _rounds = 50;

  final Map<int, int> pulledBuildings;
  final Map<int, int> pulledResearch;
  final int buildTable;

  const TargetChains({
    this.pulledBuildings = const {},
    this.pulledResearch = const {},
    this.buildTable = 0,
  });

  int buildingTarget(AccountSettings settings, GameTables tables, Building b) {
    final cell = TargetKeys.cell(b.x, b.y);
    final own =
        settings.targets(TargetSetting.buildings)[cell] ??
        settings.number(IntSetting.maxBuildLevel);
    return min(
      max(own, pulledBuildings[cell] ?? 0),
      tables.buildingTop(b.buildId, table: buildTable),
    );
  }

  int rank(AccountSettings settings, Building b) {
    final cell = TargetKeys.cell(b.x, b.y);
    if (pulledBuildings.containsKey(cell)) return 0;
    if (settings.buildPriority.buildings.contains(b.buildId)) return 0;
    if (settings.targets(TargetSetting.buildings).containsKey(cell)) return 1;
    return 2;
  }

  bool aimed(AccountSettings settings, Building b) => rank(settings, b) < 2;

  int researchTarget(AccountSettings settings, GameTables tables, int id) {
    final top = tables.researchMaxLevels[id] ?? 0;
    final own = settings.flag(BoolSetting.researchByTarget)
        ? settings.targets(TargetSetting.research)[id] ?? 0
        : top;
    return min(max(own, pulledResearch[id] ?? 0), top);
  }

  static TargetChains of(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
  ) {
    final buildings = state.buildings ?? const <Building>[];
    final levels = state.research?.levels ?? const <int, int>{};
    final researchPulls =
        settings.flag(BoolSetting.autoResearch) &&
        settings.flag(BoolSetting.researchByTarget);
    var chains = TargetChains(buildTable: state.buildTable);
    for (var round = 0; round < _rounds; round++) {
      final pulledBuildings = {...chains.pulledBuildings};
      final pulledResearch = {...chains.pulledResearch};
      void pullBuilding(int id, int level) {
        Building? top;
        for (final b in buildings) {
          if (b.buildId == id && (top == null || b.level > top.level)) top = b;
        }
        if (top == null || top.level >= level) return;
        final cell = TargetKeys.cell(top.x, top.y);
        pulledBuildings[cell] = max(pulledBuildings[cell] ?? 0, level);
      }

      if (researchPulls) {
        for (final id in tables.researchMaxLevels.keys) {
          final target = chains.researchTarget(settings, tables, id);
          if ((levels[id] ?? 0) >= target) continue;
          final up = ResearchUpgrade.next(tables, state, id);
          if (up == null) continue;
          if (up.missingAcademy case final level?) pullBuilding(academy, level);
          for (final (need, level) in up.missingResearch) {
            if (chains.researchTarget(settings, tables, need) >= level) {
              continue;
            }
            pulledResearch[need] = max(pulledResearch[need] ?? 0, level);
          }
        }
      }
      for (final b in buildings) {
        if (!chains.aimed(settings, b)) continue;
        if (b.level >= chains.buildingTarget(settings, tables, b)) continue;
        final up = BuildingUpgrade.next(tables, state, b);
        for (final (need, level)
            in up?.missingBuildings ?? const <(int, int)>[]) {
          pullBuilding(need, level);
        }
      }
      final same =
          _same(pulledBuildings, chains.pulledBuildings) &&
          _same(pulledResearch, chains.pulledResearch);
      if (same) return chains;
      chains = TargetChains(
        pulledBuildings: pulledBuildings,
        pulledResearch: pulledResearch,
        buildTable: state.buildTable,
      );
    }
    return chains;
  }

  static bool _same(Map<int, int> a, Map<int, int> b) =>
      a.length == b.length && a.entries.every((e) => b[e.key] == e.value);
}
