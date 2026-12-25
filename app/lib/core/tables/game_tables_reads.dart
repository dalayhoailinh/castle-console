part of 'game_tables.dart';

Future<Map<int, DailyMission>> _readDailyMissions(Directory data) async => {
  for (final row in await GameTables._rows(data, 'daily_missions.tsv'))
    if (row.take(4).map(int.tryParse).toList() case [
      final id?,
      final kind?,
      final requirement?,
      final points?,
    ])
      id: DailyMission(kind, requirement, points, row.elementAtOrNull(4) ?? ''),
};

Future<Map<int, (int talent, int level)>> _readTalentNeeds(
  Directory data,
) async => {
  for (final row in await GameTables._rows(data, 'talent_needs.tsv'))
    if (row.map(int.tryParse).toList() case [
      final talent?,
      final need?,
      final level?,
    ])
      talent: (need, level),
};

Future<Map<int, (int resource, int amount)>> _readResourceItems(
  Directory data,
) async => {
  for (final row in await GameTables._rows(data, 'resource_items.tsv'))
    if (row.map(int.tryParse).toList() case [
      final item?,
      final resource?,
      final amount?,
    ])
      item: (resource, amount),
};

Future<Map<int, int>> _readAdventureQuests(Directory data) async => {
  for (final row in await GameTables._rows(data, 'adventure_levels.tsv'))
    if (row.map(int.tryParse).toList() case [final level?, final quests?])
      level: quests,
};

Future<List<(int, int, int)>> _readRealmMines(Directory data) async => [
  for (final row in await GameTables._rows(data, 'realm_mines.tsv'))
    if (row.map(int.tryParse).toList() case [final kind?, final x?, final y?])
      (kind, x, y),
];

Future<List<int>> _readRealmMonsters(Directory data) async => [
  for (final row in await GameTables._rows(data, 'realm_monsters.tsv'))
    ?int.tryParse(row.first),
];

Future<Map<int, PactRecipe>> _readPactRecipes(Directory data) async => {
  for (final row in await GameTables._rows(data, 'pact_recipes.tsv'))
    if (row.map(int.tryParse).toList() case [
      final id?,
      final item?,
      final food?,
      final stone?,
      final wood?,
      final ore?,
      final gold?,
      final anima?,
      final seconds?,
      final research?,
    ])
      item: PactRecipe(
        id: id,
        item: item,
        cost: LevelCost(
          seconds: seconds,
          food: food,
          stone: stone,
          wood: wood,
          ore: ore,
          gold: gold,
        ),
        anima: anima,
        research: research,
      ),
};

Future<Map<(int, int), HeroStage>> _readHeroStages(Directory data) async => {
  for (final row in await GameTables._rows(data, 'hero_stages.tsv'))
    if (row.take(8).map(int.tryParse).toList() case [
      final mode?,
      final point?,
      final chapter?,
      final index?,
      final starred?,
      final stamina?,
      _,
      final medal?,
    ])
      (mode, point): HeroStage(
        mode: mode,
        point: point,
        chapter: chapter,
        index: index,
        starred: starred == 1,
        stamina: stamina,
        medal: medal,
        items: [
          for (final id in (row.elementAtOrNull(8) ?? '').split(','))
            ?int.tryParse(id),
        ],
        name: row.elementAtOrNull(9) ?? '',
        exp: int.tryParse(row.elementAtOrNull(10) ?? '') ?? 0,
        enemyLevel: int.tryParse(row.elementAtOrNull(11) ?? '') ?? 0,
      ),
};

Future<Map<int, String>> _readHeroChapters(Directory data) async => {
  for (final row in await GameTables._rows(data, 'hero_chapters.tsv'))
    if ((int.tryParse(row[0]), row.elementAtOrNull(2)) case (
      final chapter?,
      final name?,
    ))
      chapter: name,
};

Future<Map<(int, int), List<int>>> _readHeroGear(Directory data) async => {
  for (final row in await GameTables._rows(data, 'hero_enhance.tsv'))
    if (row.map(int.tryParse).toList()
        case [final hero?, final rank?, ...final slots]
        when slots.length == 6 && !slots.contains(null))
      (hero, rank): [for (final item in slots) item!],
};

Future<Map<int, int>> _readHeroPositions(Directory data) async => {
  for (final row in await GameTables._rows(data, 'hero_positions.tsv'))
    if (row.map(int.tryParse).toList() case [final hero?, final pos?])
      hero: pos,
};

Future<Map<int, int>> _readArenaTopics(Directory data) async => {
  for (final row in await GameTables._rows(data, 'arena_hero_topics.tsv'))
    if (row.map(int.tryParse).toList() case [final hero?, final mask?])
      hero: mask,
};

Future<Map<int, int>> _readHeroLevels(Directory data) async => {
  for (final row in await GameTables._rows(data, 'hero_levels.tsv'))
    if (row.map(int.tryParse).toList() case [final level?, final exp?])
      level: exp,
};

Future<Map<int, int>> _readHeroGearLevels(Directory data) async => {
  for (final row in await GameTables._rows(data, 'hero_gear_levels.tsv'))
    if (row.map(int.tryParse).toList() case [final item?, final level?])
      item: level,
};

Future<Map<int, List<(int, int)>>> _readGearRecipes(Directory data) async => {
  for (final row in await GameTables._rows(data, 'gear_recipes.tsv'))
    if ((int.tryParse(row[0]), row.elementAtOrNull(2)) case (
      final item?,
      final parts?,
    ))
      item: [
        for (final part in parts.split(','))
          if (part.split(':').map(int.tryParse).toList() case [
            final id?,
            final count?,
          ])
            (id, count),
      ],
};

Future<Map<int, int>> _readVipEliteRuns(Directory data) async => {
  for (final row in await GameTables._rows(data, 'vip_table.tsv'))
    if ((int.tryParse(row[0]), int.tryParse(row.elementAtOrNull(6) ?? ''))
        case (final level?, final runs?))
      level: runs,
};

Future<Map<int, int>> _readHeroMedals(Directory data) async => {
  for (final row in await GameTables._rows(data, 'hero_medals.tsv'))
    if (row.map(int.tryParse).toList() case [final item?, final hero?])
      item: hero,
};

Future<Map<int, FestMission>> _readFestMissions(Directory data) async => {
  for (final row in await GameTables._rows(data, 'fest_missions.tsv'))
    if (row.take(14).map(int.tryParse).toList()
        case [final key?, final type?, ...final numbers]
        when numbers.length == 12 && !numbers.contains(null))
      key: FestMission(
        key: key,
        type: type,
        targets: [for (final n in numbers.sublist(0, 4)) n!],
        points: [for (final n in numbers.sublist(4, 8)) n!],
        hours: [for (final n in numbers.sublist(8, 12)) n!],
        name: row.elementAtOrNull(14) ?? '',
      ),
};

Future<Map<int, (int kind, int minutes)>> _readSpeedupItems(
  Directory data,
) async => {
  for (final row in await GameTables._rows(data, 'speedup_items.tsv'))
    if (row.map(int.tryParse).toList() case [
      final item?,
      final kind?,
      final minutes?,
    ])
      item: (kind, minutes),
};

Future<Map<int, (int effect, int minutes, int value)>> _readBoostItems(
  Directory data,
) async => {
  for (final row in await GameTables._rows(data, 'boost_items.tsv'))
    if (row.map(int.tryParse).toList() case [
      final item?,
      final effect?,
      final minutes?,
      final value?,
    ])
      item: (effect, minutes, value),
};

Future<Map<int, VipQuests>> _readVipQuests(Directory data) async => {
  for (final row in await GameTables._rows(data, 'vip_quests.tsv'))
    if (row.map(int.tryParse).toList() case [
      final level?,
      final boxes?,
      final admin?,
      final guild?,
    ])
      level: VipQuests(boxes, autoAdmin: admin == 1, autoGuild: guild == 1),
};

Future<Map<int, int>> _readEnergyItems(Directory data) async => {
  for (final row in await GameTables._rows(data, 'energy_items.tsv'))
    if (row.map(int.tryParse).toList() case [final item?, final energy?])
      item: energy,
};

Future<Map<int, (int, int)>> _readGearKinds(Directory data) async => {
  for (final row in await GameTables._rows(data, 'gear_kinds.tsv'))
    if (row.map(int.tryParse).toList() case [
      final item?,
      final kind?,
      final level?,
    ])
      item: (kind, level),
};

Future<Map<(int, int), int>> _readGearEnergy(Directory data) async => {
  for (final row in await GameTables._rows(data, 'energy_gear.tsv'))
    if (row.map(int.tryParse).toList() case [
      final item?,
      final colour?,
      final energy?,
    ])
      (item, colour): energy,
};

Future<Map<int, MonsterKind>> _readMonsterKinds(Directory data) async => {
  for (final row in await GameTables._rows(data, 'monster_kinds.tsv'))
    if (row case [final id, final name, final counter])
      if ((int.tryParse(id), int.tryParse(counter)) case (final i?, final c?))
        i: MonsterKind(name, c),
};

Future<Map<int, int>> _readHeroKinds(Directory data) async => {
  for (final row in await GameTables._rows(data, 'hero_kinds.tsv'))
    if (row.map(int.tryParse).toList() case [final id?, final kind?]) id: kind,
};

Future<Map<int, String>> _readFamiliarNames(Directory data) async => {
  for (final row in await GameTables._rows(data, 'familiars.tsv'))
    if ((int.tryParse(row[0]), row.elementAtOrNull(2)) case (
      final id?,
      final name?,
    ))
      id: name,
};

Future<Map<int, List<int>>> _readFamiliarSkills(Directory data) async => {
  for (final row in await GameTables._rows(data, 'familiars.tsv'))
    if ((int.tryParse(row[0]), row.elementAtOrNull(3)) case (
      final id?,
      final skills?,
    ))
      id: [for (final s in skills.split(',')) int.tryParse(s) ?? 0],
};

Future<Map<int, (int rarity, int soul)>> _readFamiliarSouls(
  Directory data,
) async => {
  for (final row in await GameTables._rows(data, 'familiars.tsv'))
    if ((
          int.tryParse(row[0]),
          int.tryParse(row.elementAtOrNull(1) ?? ''),
          int.tryParse(row.elementAtOrNull(4) ?? ''),
        )
        case (final id?, final rarity?, final soul?))
      id: (rarity, soul),
};

Future<Map<int, List<int>>> _readFamiliarStones(Directory data) async => {
  for (final row in await GameTables._rows(data, 'familiar_stones.tsv'))
    if (row.map(int.tryParse).toList() case [final rarity?, ...final stages]
        when !stages.contains(null))
      rarity: [for (final s in stages) s!],
};

Future<Map<int, PetSkill>> _readPetSkills(Directory data) async => {
  for (final row in await GameTables._rows(data, 'familiar_skills.tsv'))
    if (row.take(4).map(int.tryParse).toList() case [
      final id?,
      final type?,
      final subject?,
      final fatigue?,
    ])
      id: PetSkill(
        type: type,
        subject: subject,
        fatigue: fatigue,
        minutes: [
          for (final m in (row.elementAtOrNull(4) ?? '').split(','))
            ?int.tryParse(m),
        ],
        name: row.elementAtOrNull(5) ?? '',
        group: int.tryParse(row.elementAtOrNull(6) ?? '') ?? 0,
        kind: int.tryParse(row.elementAtOrNull(7) ?? '') ?? 0,
      ),
};

Future<Map<(String, int), String>> _readIcons(Directory data) async => {
  for (final row in await GameTables._rows(data, 'icons.tsv'))
    if ((row.elementAtOrNull(1), row.elementAtOrNull(2)) case (
      final id?,
      final icon?,
    ))
      if (int.tryParse(id) case final number?) (row[0], number): icon,
};

Future<Map<(int, int), String>> _readFamiliarSkillTexts(
  Directory data,
) async => {
  for (final row in await GameTables._rows(data, 'familiar_skill_texts.tsv'))
    if ((
          int.tryParse(row[0]),
          int.tryParse(row.elementAtOrNull(1) ?? ''),
          row.elementAtOrNull(2),
        )
        case (final skill?, final level?, final text?))
      (skill, level): text,
};
