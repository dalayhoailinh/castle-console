import 'dart:developer' as developer;
import 'dart:io';
import 'dart:math';

part 'game_tables_load.dart';
part 'game_tables_reads.dart';
part 'table_rows.dart';

class GameTables {
  static const _shieldKind = 14;

  final Map<int, int> vipPoints;
  final Map<int, String> itemNames;
  final Map<int, int> shieldEffects; // item id -> 1 shield, 2 anti-scout
  final Map<int, String> buildingNames;
  final Map<int, int> itemKinds;
  final Set<int> buyGiftBoxes;
  final Map<(int, int), String> soldierNames;
  final Map<(int, int), int> soldierKeys;
  final Map<(int, int), int> soldierBaseLoads;
  final Map<(int, int), int> soldierSlowness;
  final Map<(int, int), int> gearEnergyCaps;
  final Map<(int, int), Map<int, int>> gearEffects;
  final Map<int, int> energyItems;
  final Map<int, (int, int)> gearKinds;
  final List<HeroEnergy> heroEnergy;
  final Map<int, MonsterKind> monsterKinds;
  final Map<int, int> heroKinds; // 1 STR, 2 AGI, 3 INT
  final Map<int, String> researchNames;
  final Map<int, int> researchKinds;
  final Map<int, int> researchMaxLevels;
  final Map<int, String> researchKindNames;
  final Map<int, String> talentNames;
  final Map<int, String> familiarNames;
  final Map<int, List<int>> familiarSkills;
  final Map<int, PetSkill> petSkills;
  final Map<int, (int rarity, int soul)> familiarSouls;
  final Map<int, List<int>> familiarStones;
  final Map<int, int> talentMaxLevels;
  final Map<int, String> heroNames;
  final Map<int, String> monsterNames;
  final Map<(String, int), String> icons;
  final Map<(int, int), String> familiarSkillTexts;
  final String? iconDir;
  final Map<int, ItemEffect> itemEffects;
  final Map<int, String> noticeKinds;
  final Map<(int, int), BuildingLevel> buildingLevels;
  final Map<int, List<BuildingNeed>> buildingNeeds;
  final Map<int, Map<int, (int furniture, int unlock)>> furnitureSlots;
  final Map<(int, int), (int resource, int cost)> furnitureCosts;
  final Map<(int, int), ResearchLevel> researchLevels;
  final Map<(int, int), Map<int, int>> buildingEffects;
  final Map<int, String> effectNames;
  final Map<int, String> buffNames;
  final Map<int, DailyMission> dailyMissions;
  final Map<int, VipQuests> vipQuests;
  final Map<int, (int effect, int minutes, int value)> boostItems;
  final Map<int, (int kind, int minutes)> speedupItems;
  final Map<int, (int resource, int amount)> resourceItems;
  final Map<int, int> adventureQuests;
  final List<(int kind, int x, int y)> realmMines;
  final List<int> realmMonsters;
  final List<StoreItem> storeItems;
  final Map<int, (int talent, int level)> talentNeeds;
  final Map<(int, int), LevelCost> soldierCosts;
  final Map<(int, int), int> soldierResearch;
  final Map<(int, int), Map<int, int>> buildingLevelEffects;
  // table 1 or 2, by the account's version
  final Map<int, Map<(int, int), BuildingLevel>> buildingLevelTables;
  final Map<int, Map<(int, int), Map<int, int>>> buildingEffectTables;
  final Map<int, FestMission> festMissions;
  final Map<int, PactRecipe> pactRecipes;
  final Map<(int, int), HeroStage> heroStages;
  final Map<int, String> heroChapters;
  final Map<int, int> heroMedals;
  final Map<int, int> vipEliteRuns;
  final Map<(int, int), List<int>> heroGear;
  final Map<int, int> heroGearLevels;
  final Map<int, int> heroLevels;
  final Map<int, int> arenaTopicBits;
  final Map<int, int> heroPositions;
  final Map<int, List<(int, int)>> gearRecipes;
  final Map<(int, int), List<List<int>>> guideTeams;

  const GameTables({
    this.vipPoints = const {},
    this.itemNames = const {},
    this.shieldEffects = const {},
    this.buildingNames = const {},
    this.itemKinds = const {},
    this.buyGiftBoxes = const {},
    this.soldierNames = const {},
    this.soldierKeys = const {},
    this.soldierBaseLoads = const {},
    this.soldierSlowness = const {},
    this.gearEnergyCaps = const {},
    this.gearEffects = const {},
    this.energyItems = const {},
    this.gearKinds = const {},
    this.heroEnergy = const [],
    this.monsterKinds = const {},
    this.heroKinds = const {},
    this.researchNames = const {},
    this.researchKinds = const {},
    this.researchMaxLevels = const {},
    this.researchKindNames = const {},
    this.talentNames = const {},
    this.familiarNames = const {},
    this.familiarSkills = const {},
    this.petSkills = const {},
    this.familiarSouls = const {},
    this.familiarStones = const {},
    this.talentMaxLevels = const {},
    this.heroNames = const {},
    this.monsterNames = const {},
    this.icons = const {},
    this.familiarSkillTexts = const {},
    this.iconDir,
    this.itemEffects = const {},
    this.noticeKinds = const {},
    this.buildingLevels = const {},
    this.buildingNeeds = const {},
    this.furnitureSlots = const {},
    this.furnitureCosts = const {},
    this.researchLevels = const {},
    this.buildingEffects = const {},
    this.effectNames = const {},
    this.buffNames = const {},
    this.dailyMissions = const {},
    this.vipQuests = const {},
    this.boostItems = const {},
    this.speedupItems = const {},
    this.resourceItems = const {},
    this.adventureQuests = const {},
    this.realmMines = const [],
    this.realmMonsters = const [],
    this.storeItems = const [],
    this.talentNeeds = const {},
    this.soldierCosts = const {},
    this.soldierResearch = const {},
    this.buildingLevelEffects = const {},
    this.buildingLevelTables = const {},
    this.buildingEffectTables = const {},
    this.festMissions = const {},
    this.pactRecipes = const {},
    this.heroStages = const {},
    this.heroChapters = const {},
    this.heroMedals = const {},
    this.vipEliteRuns = const {},
    this.heroGear = const {},
    this.heroGearLevels = const {},
    this.heroLevels = const {},
    this.arenaTopicBits = const {},
    this.heroPositions = const {},
    this.gearRecipes = const {},
    this.guideTeams = const {},
  });

  static const unlockedBuildLevel = 25;
  static const treasuryBuilding = 16;
  static const vaultTop = 9;

  // 26 and above stays locked in the game
  int buildingTop(int buildId, {int table = 0}) {
    if (buildId == treasuryBuilding) return vaultTop;
    var top = 0;
    for (final (id, level) in levelsOf(table).keys) {
      if (id == buildId && level > top) top = level;
    }
    return top > 1 ? min(top, unlockedBuildLevel) : top;
  }

  static Future<GameTables> load(Directory data, {Directory? icons}) =>
      _load(data, icons);

  // Level row columns 2..7: seconds, food, stone, wood, ore, gold
  static LevelCost _cost(List<int?> v) => LevelCost(
    seconds: v[2]!,
    food: v[3]!,
    stone: v[4]!,
    wood: v[5]!,
    ore: v[6]!,
    gold: v[7]!,
  );

  int? medalOf(int hero) => [
    for (final MapEntry(key: item, value: owner) in heroMedals.entries)
      if (owner == hero) item,
  ].firstOrNull;

  int? vipLevel(int points) {
    if (vipPoints.isEmpty) return null;
    var level = 0;
    for (final MapEntry(key: at, value: needed) in vipPoints.entries) {
      if (points >= needed && at > level) level = at;
    }
    return level;
  }

  static Future<Map<int, String>> _names(Directory data, String file) async {
    final names = <int, String>{};
    for (final row in await _rows(data, file)) {
      final id = int.tryParse(row[0]);
      final name = row.elementAtOrNull(1);
      if (id != null && name != null) names[id] = name;
    }
    return names;
  }

  Map<(int, int), BuildingLevel> levelsOf(int table) =>
      buildingLevelTables[table] ?? buildingLevels;

  Map<(int, int), Map<int, int>> levelEffectsOf(int table) =>
      buildingEffectTables[table] ?? buildingLevelEffects;

  static Future<List<List<String>>> _rows(Directory data, String name) async {
    final file = File([data.path, name].join(Platform.pathSeparator));
    try {
      final lines = await file.readAsLines();
      return [
        for (final line in lines.skip(1))
          if (line.isNotEmpty) line.split('\t'),
      ];
    } on FileSystemException catch (e) {
      developer.log('no table $name', name: 'tables', error: e);
      return [];
    }
  }
}
