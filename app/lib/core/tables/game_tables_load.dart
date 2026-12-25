part of 'game_tables.dart';

Future<GameTables> _load(Directory data, Directory? icons) async {
  final vipPoints = <int, int>{};
  for (final row in await GameTables._rows(data, 'vip_levels.tsv')) {
    final level = int.tryParse(row[0]);
    final points = int.tryParse(row.elementAtOrNull(1) ?? '');
    if (level != null && points != null) vipPoints[level] = points;
  }

  final itemNames = <int, String>{};
  for (final row in await GameTables._rows(data, 'names_items.tsv')) {
    final id = int.tryParse(row[0]);
    final name = row.elementAtOrNull(1);
    if (id != null && name != null) itemNames[id] = name;
  }

  final shieldEffects = <int, int>{};
  final itemEffects = <int, ItemEffect>{};
  for (final row in await GameTables._rows(data, 'item_effects.tsv')) {
    final id = int.tryParse(row[0]);
    final kind = int.tryParse(row.elementAtOrNull(1) ?? '');
    final effect = int.tryParse(row.elementAtOrNull(2) ?? '');
    final value = int.tryParse(row.elementAtOrNull(3) ?? '');
    if (id == null || kind == null || effect == null) continue;
    if (value != null) itemEffects[id] = ItemEffect(kind, effect, value);
    if (kind == GameTables._shieldKind) shieldEffects[id] = effect;
  }

  final buildingNames = <int, String>{};
  for (final row in await GameTables._rows(data, 'names_buildings.tsv')) {
    final id = int.tryParse(row[0]);
    final name = row.elementAtOrNull(1);
    if (id != null && name != null) buildingNames[id] = name;
  }

  final itemKinds = <int, int>{};
  for (final row in await GameTables._rows(data, 'item_kinds.tsv')) {
    final id = int.tryParse(row[0]);
    final kind = int.tryParse(row.elementAtOrNull(1) ?? '');
    if (id != null && kind != null) itemKinds[id] = kind;
  }

  final buyGiftBoxes = <int>{
    for (final row in await GameTables._rows(data, 'gift_boxes_buy.tsv'))
      ?int.tryParse(row[0]),
  };

  final soldierNames = <(int, int), String>{};
  final soldierKeys = <(int, int), int>{};
  final soldierLoads = <(int, int), int>{};
  final soldierSpeeds = <(int, int), int>{};
  final soldierCosts = <(int, int), LevelCost>{};
  final soldierResearch = <(int, int), int>{};
  for (final row in await GameTables._rows(data, 'soldiers.tsv')) {
    final troopKind = int.tryParse(row.elementAtOrNull(2) ?? '');
    final tier = int.tryParse(row.elementAtOrNull(3) ?? '');
    final name = row.elementAtOrNull(4);
    if (row.elementAtOrNull(1) != '0') continue;
    if (troopKind != null && tier != null && name != null) {
      soldierNames[(troopKind, tier)] = name;
    }
    final key = int.tryParse(row.first);
    if (troopKind != null && tier != null && key != null) {
      soldierKeys[(troopKind, tier)] = key;
    }
    final load = int.tryParse(row.elementAtOrNull(6) ?? '');
    if (troopKind != null && tier != null && load != null) {
      soldierLoads[(troopKind, tier)] = load;
    }
    final speed = int.tryParse(row.elementAtOrNull(7) ?? '');
    if (troopKind != null && tier != null && speed != null) {
      soldierSpeeds[(troopKind, tier)] = speed;
    }
    final v = [for (final cell in row.skip(8)) int.tryParse(cell)];
    if (troopKind != null &&
        tier != null &&
        v.length == 7 &&
        !v.contains(null)) {
      soldierCosts[(troopKind, tier)] = LevelCost(
        seconds: v[5]!,
        food: v[0]!,
        stone: v[1]!,
        wood: v[2]!,
        ore: v[3]!,
        gold: v[4]!,
      );
      soldierResearch[(troopKind, tier)] = v[6]!;
    }
  }

  Future<Map<(int, int), Map<int, int>>> levelEffects(String name) async {
    final out = <(int, int), Map<int, int>>{};
    for (final row in await GameTables._rows(data, name)) {
      if (row.map(int.tryParse).toList() case [
        final building?,
        final level?,
        final effect?,
        final value?,
      ]) {
        out.putIfAbsent((building, level), () => {})[effect] = value;
      }
    }
    return out;
  }

  final buildingLevelEffects = await levelEffects('building_effects.tsv');
  final buildingEffectTables = {
    1: await levelEffects('building_effects_m.tsv'),
    2: await levelEffects('building_effects_mb.tsv'),
  };

  final researchKinds = <int, int>{};
  final researchMaxLevels = <int, int>{};
  for (final row in await GameTables._rows(data, 'research_table.tsv')) {
    final id = int.tryParse(row[0]);
    final kind = int.tryParse(row.elementAtOrNull(1) ?? '');
    final top = int.tryParse(row.elementAtOrNull(2) ?? '');
    if (id == null || kind == null || top == null) continue;
    researchKinds[id] = kind;
    researchMaxLevels[id] = top;
  }
  final talentMaxLevels = <int, int>{};
  for (final row in await GameTables._rows(data, 'talent_table.tsv')) {
    final id = int.tryParse(row[0]);
    final top = int.tryParse(row.elementAtOrNull(1) ?? '');
    if (id != null && top != null) talentMaxLevels[id] = top;
  }

  Future<Map<(int, int), BuildingLevel>> levels(String name) async {
    final out = <(int, int), BuildingLevel>{};
    for (final row in await GameTables._rows(data, name)) {
      final v = [for (final cell in row) int.tryParse(cell)];
      if (v.length < 10 || v.contains(null)) continue;
      out[(v[0]!, v[1]!)] = BuildingLevel(
        cost: GameTables._cost(v),
        group: v[8]!,
        power: v[9]!,
      );
    }
    return out;
  }

  final buildingLevels = await levels('building_levels.tsv');
  final buildingLevelTables = {
    1: await levels('building_levels_m.tsv'),
    2: await levels('building_levels_mb.tsv'),
  };
  final buildingNeeds = <int, List<BuildingNeed>>{};
  for (final row in await GameTables._rows(data, 'building_requirements.tsv')) {
    final v = [for (final cell in row) int.tryParse(cell)];
    if (v.length < 4 || v.contains(null)) continue;
    (buildingNeeds[v[0]!] ??= []).add(BuildingNeed(v[1]!, v[2]!, v[3]!));
  }

  final furnitureSlots = <int, Map<int, (int, int)>>{};
  for (final row in await GameTables._rows(data, 'furniture_slots.tsv')) {
    final v = [for (final cell in row) int.tryParse(cell)];
    if (v.length < 4 || v.contains(null)) continue;
    (furnitureSlots[v[0]!] ??= {})[v[1]!] = (v[2]!, v[3]!);
  }
  final furnitureCosts = <(int, int), (int, int)>{};
  for (final row in await GameTables._rows(data, 'furniture_levels.tsv')) {
    final v = [for (final cell in row) int.tryParse(cell)];
    if (v.length < 4 || v.contains(null)) continue;
    furnitureCosts[(v[0]!, v[1]!)] = (v[2]!, v[3]!);
  }

  final buildingEffects = <(int, int), Map<int, int>>{};
  for (final row in await GameTables._rows(data, 'building_capacity.tsv')) {
    final v = [for (final cell in row) int.tryParse(cell)];
    if (v.length < 4 || v.contains(null)) continue;
    (buildingEffects[(v[0]!, v[1]!)] ??= {})[v[2]!] = v[3]!;
  }

  final researchLevels = <(int, int), ResearchLevel>{};
  for (final row in await GameTables._rows(data, 'research_levels.tsv')) {
    final v = [for (final cell in row) int.tryParse(cell)];
    if (v.length < 20 || v.contains(null)) continue;
    researchLevels[(v[0]!, v[1]!)] = ResearchLevel(
      cost: GameTables._cost(v),
      academyLevel: v[8]!,
      requires: [
        for (var i = 9; i < 17; i += 2)
          if (v[i]! > 0) (v[i]!, v[i + 1]!),
      ],
      power: v[17]!,
      effect: v[18]!,
      value: v[19]!,
      anima: v.elementAtOrNull(20) ?? 0,
      item: v.elementAtOrNull(21) ?? 0,
      itemCount: v.elementAtOrNull(22) ?? 0,
      technolabesNeeded: v.elementAtOrNull(23) ?? 1,
      mana: v.elementAtOrNull(24) ?? 0,
    );
  }

  final gearEffects = <(int, int), Map<int, int>>{};
  for (final row in await GameTables._rows(data, 'gear_effects.tsv')) {
    if (row.map(int.tryParse).toList() case [
      final item?,
      final colour?,
      final effect?,
      final value?,
    ]) {
      (gearEffects[(item, colour)] ??= {})[effect] = value;
    }
  }
  final guideTeams = <(int, int), List<List<int>>>{};
  for (final row in await GameTables._rows(data, 'guide_lineups.tsv')) {
    if (row case [final mode, final point, final team, ...]) {
      final key = (int.tryParse(mode), int.tryParse(point));
      if (key case (final int m, final int p)) {
        (guideTeams[(m, p)] ??= []).add([
          for (final id in team.split(',')) ?int.tryParse(id),
        ]);
      }
    }
  }

  return GameTables(
    guideTeams: guideTeams,
    vipPoints: vipPoints,
    itemNames: itemNames,
    shieldEffects: shieldEffects,
    buildingNames: buildingNames,
    itemKinds: itemKinds,
    buyGiftBoxes: buyGiftBoxes,
    soldierNames: soldierNames,
    soldierKeys: soldierKeys,
    soldierBaseLoads: soldierLoads,
    soldierSlowness: soldierSpeeds,
    gearEffects: gearEffects,
    dailyMissions: await _readDailyMissions(data),
    soldierCosts: soldierCosts,
    soldierResearch: soldierResearch,
    buildingLevelEffects: buildingLevelEffects,
    buildingLevelTables: buildingLevelTables,
    buildingEffectTables: buildingEffectTables,
    talentNeeds: await _readTalentNeeds(data),
    resourceItems: await _readResourceItems(data),
    adventureQuests: await _readAdventureQuests(data),
    realmMines: await _readRealmMines(data),
    realmMonsters: await _readRealmMonsters(data),
    pactRecipes: await _readPactRecipes(data),
    heroStages: await _readHeroStages(data),
    heroChapters: await _readHeroChapters(data),
    heroGear: await _readHeroGear(data),
    heroPositions: await _readHeroPositions(data),
    arenaTopicBits: await _readArenaTopics(data),
    heroLevels: await _readHeroLevels(data),
    heroGearLevels: await _readHeroGearLevels(data),
    gearRecipes: await _readGearRecipes(data),
    vipEliteRuns: await _readVipEliteRuns(data),
    heroMedals: await _readHeroMedals(data),
    festMissions: await _readFestMissions(data),
    storeItems: [
      for (final row in await GameTables._rows(data, 'store_items.tsv'))
        if (row.map(int.tryParse).toList() case [
          final id?,
          final item?,
          final count?,
          final gems?,
          final coins?,
        ])
          StoreItem(id: id, item: item, count: count, gems: gems, coins: coins),
    ],
    speedupItems: await _readSpeedupItems(data),
    boostItems: await _readBoostItems(data),
    vipQuests: await _readVipQuests(data),
    energyItems: await _readEnergyItems(data),
    gearKinds: await _readGearKinds(data),
    gearEnergyCaps: await _readGearEnergy(data),
    monsterKinds: await _readMonsterKinds(data),
    heroKinds: await _readHeroKinds(data),
    heroEnergy: [
      for (final row in await GameTables._rows(data, 'energy_heroes.tsv'))
        if (row.map(int.tryParse).toList() case [
          final hero?,
          final rank?,
          final step?,
          final base?,
          final kind?,
        ])
          HeroEnergy(
            hero: hero,
            minRank: rank,
            perStarStep: step,
            base: base,
            kind: kind,
          ),
    ],
    researchNames: await GameTables._names(data, 'names_research.tsv'),
    researchKinds: researchKinds,
    researchMaxLevels: researchMaxLevels,
    researchKindNames: await GameTables._names(
      data,
      'names_research_kinds.tsv',
    ),
    talentNames: await GameTables._names(data, 'names_talents.tsv'),
    familiarNames: await _readFamiliarNames(data),
    familiarSkills: await _readFamiliarSkills(data),
    familiarSouls: await _readFamiliarSouls(data),
    familiarStones: await _readFamiliarStones(data),
    petSkills: await _readPetSkills(data),
    talentMaxLevels: talentMaxLevels,
    icons: await _readIcons(data),
    familiarSkillTexts: await _readFamiliarSkillTexts(data),
    iconDir: icons?.path,
    heroNames: await GameTables._names(data, 'names_heroes.tsv'),
    monsterNames: await GameTables._names(data, 'names_monsters.tsv'),
    itemEffects: itemEffects,
    noticeKinds: await GameTables._names(data, 'notice_kinds.tsv'),
    buildingLevels: buildingLevels,
    buildingNeeds: buildingNeeds,
    furnitureSlots: furnitureSlots,
    furnitureCosts: furnitureCosts,
    researchLevels: researchLevels,
    buildingEffects: buildingEffects,
    effectNames: await GameTables._names(data, 'effect_names.tsv'),
    buffNames: await GameTables._names(data, 'buff_names.tsv'),
  );
}
