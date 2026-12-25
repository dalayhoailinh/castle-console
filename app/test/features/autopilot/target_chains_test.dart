import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/research.dart';
import 'package:app/features/autopilot/domain/auto_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/autopilot/domain/target_chains.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

const cost = LevelCost(
  seconds: 60,
  food: 1,
  stone: 0,
  wood: 0,
  ore: 0,
  gold: 0,
);

ResearchLevel research({
  int academy = 1,
  List<(int, int)> requires = const [],
}) => ResearchLevel(
  cost: cost,
  academyLevel: academy,
  requires: requires,
  power: 1,
  effect: 0,
  value: 0,
);

final tables = GameTables(
  researchMaxLevels: const {39: 10, 40: 3, 41: 1},
  researchLevels: {
    (39, 5): research(academy: 26, requires: const [(40, 2)]),
    (40, 1): research(),
    (40, 2): research(requires: const [(41, 1)]),
    (41, 1): research(),
  },
  buildingLevels: const {
    (8, 11): BuildingLevel(cost: cost, group: 7, power: 1),
    (9, 10): BuildingLevel(cost: cost, group: 0, power: 1),
    (9, 11): BuildingLevel(cost: cost, group: 0, power: 1),
    (10, 26): BuildingLevel(cost: cost, group: 0, power: 1),
  },
  buildingNeeds: const {
    7: [BuildingNeed(BuildingNeed.buildingLevel, 9, 11)],
  },
);

AccountState account({Map<int, int> levels = const {39: 4, 40: 1}}) =>
    const AccountState()
        .apply(
          ResourcesLoaded({
            ResourceKind.food: Resource(stock: 100, perHour: 0),
          }),
        )
        .apply(
          const BuildingsLoaded([
            Building(x: 0, y: 0, buildId: 8, level: 10),
            Building(x: 1, y: 0, buildId: 9, level: 9),
            Building(x: 5, y: 5, buildId: 10, level: 25),
          ]),
        )
        .apply(BagPartLoaded(first: true, items: const {}))
        .apply(
          ResearchLoaded(
            ResearchState(levels: levels, runningId: 0, targetLevel: 0),
          ),
        );

void main() {
  final settings = const AccountSettings()
      .withFlag(BoolSetting.autoResearch, true)
      .withFlag(BoolSetting.autoUpgrade, true)
      .withFlag(BoolSetting.autoSwitchGear, false)
      .withNumber(IntSetting.maxBuildLevel, 9)
      .withTargets(TargetSetting.research, {39: 10})
      .withTargets(TargetSetting.buildings, {TargetKeys.cell(0, 0): 11});

  test('a research target pulls its research and the Academy, deep', () {
    final chains = TargetChains.of(account(), settings, tables);
    expect(chains.pulledResearch, {40: 2, 41: 1});
    expect(chains.pulledBuildings[TargetKeys.cell(5, 5)], 26);
  });

  test('a building target pulls the building its next level needs', () {
    final chains = TargetChains.of(account(), settings, tables);
    expect(chains.pulledBuildings[TargetKeys.cell(1, 0)], 11);
    expect(
      chains.buildingTarget(
        settings,
        tables,
        const Building(x: 1, y: 0, buildId: 9, level: 9),
      ),
      11,
      reason: 'above Cấp công trình tối đa 9',
    );
  });

  test('the planner works on what is pulled, first', () {
    final actions = [
      for (final i in AutoPlanner.decide(
        state: account(),
        settings: settings,
        tables: tables,
        now: DateTime(2026, 12, 7),
      ))
        ?i.action,
    ];
    expect(actions.whereType<ResearchAction>().single.id, 41);
    expect(
      actions.whereType<UpgradeBuildingAction>().single.buildId,
      9,
      reason: 'the wall before the castle; the Academy has no level 27 row',
    );
  });

  test('a need that is also a typed target is still pulled', () {
    final both = settings.withTargets(TargetSetting.buildings, {
      TargetKeys.cell(0, 0): 11,
      TargetKeys.cell(1, 0): 13,
    });
    final chains = TargetChains.of(account(), both, tables);
    expect(chains.pulledBuildings[TargetKeys.cell(1, 0)], 11);
    const wall = Building(x: 1, y: 0, buildId: 9, level: 9);
    expect(chains.rank(both, wall), 0, reason: 'ahead of typed targets');
  });

  test('an untyped building pulls nothing', () {
    final untyped = settings
        .withNumber(IntSetting.maxBuildLevel, 25)
        .withNumber(IntSetting.buildPriority, BuildPriority.none.index)
        .withTargets(TargetSetting.buildings, {});
    final chains = TargetChains.of(account(), untyped, tables);
    expect(chains.pulledBuildings.containsKey(TargetKeys.cell(1, 0)), isFalse);
  });

  test('research not by target pulls nothing (the Academy to 55)', () {
    final all = settings.withFlag(BoolSetting.researchByTarget, false);
    final chains = TargetChains.of(account(), all, tables);
    expect(chains.pulledResearch, isEmpty);
    expect(chains.pulledBuildings.containsKey(TargetKeys.cell(5, 5)), isFalse);
  });

  test('the table keeps only what was typed', () {
    expect(settings.targets(TargetSetting.research), {39: 10});
  });

  test('nothing pulled once the needs are met', () {
    final met = account(levels: {39: 4, 40: 2, 41: 1});
    expect(TargetChains.of(met, settings, tables).pulledResearch, isEmpty);
  });
}
