part of 'game_tables.dart';

// item_effects.tsv: 13 VIP, 14 shield, 18 / 19 chests
class ItemEffect {
  final int kind;
  final int effect;
  final int value;

  const ItemEffect(this.kind, this.effect, this.value);
}

class LevelCost {
  final int seconds;
  final int food;
  final int stone;
  final int wood;
  final int ore;
  final int gold;

  const LevelCost({
    required this.seconds,
    required this.food,
    required this.stone,
    required this.wood,
    required this.ore,
    required this.gold,
  });
}

class BuildingLevel {
  final LevelCost cost;
  final int group;
  final int power;

  const BuildingLevel({
    required this.cost,
    required this.group,
    required this.power,
  });
}

// monster_kinds.tsv; counter: 0 mixed, 1 PDEF, 2 MDEF
class MonsterKind {
  final String name;
  final int counter;

  const MonsterKind(this.name, this.counter);
}

class HeroEnergy {
  final int hero;
  final int minRank;
  final int perStarStep;
  final int base;
  final int kind;

  const HeroEnergy({
    required this.hero,
    required this.minRank,
    required this.perStarStep,
    required this.base,
    required this.kind,
  });
}

class ResearchLevel {
  final LevelCost cost;
  final int academyLevel;
  final List<(int id, int level)> requires;
  final int power;
  final int effect;
  final int value;
  final int anima;
  final int item;
  final int itemCount;
  final int technolabesNeeded;
  final int mana;

  const ResearchLevel({
    required this.cost,
    required this.academyLevel,
    required this.requires,
    required this.power,
    required this.effect,
    required this.value,
    this.anima = 0,
    this.item = 0,
    this.itemCount = 0,
    this.technolabesNeeded = 1,
    this.mana = 0,
  });
}

class BuildingNeed {
  static const buildingLevel = 1;
  static const item = 2;

  final int kind;
  final int condition;
  final int amount;

  const BuildingNeed(this.kind, this.condition, this.amount);
}

class DailyMission {
  final int kind;
  final int requirement;
  final int points;
  final String name;

  const DailyMission(this.kind, this.requirement, this.points, this.name);
}

class VipQuests {
  final int boxes;
  final bool autoAdmin;
  final bool autoGuild;

  const VipQuests(
    this.boxes, {
    required this.autoAdmin,
    required this.autoGuild,
  });
}

// pact_recipes.tsv: one Khế Ước; research 0 = none needed
class PactRecipe {
  final int id;
  final int item;
  final LevelCost cost; // seconds = each pact
  final int anima;
  final int research;

  const PactRecipe({
    required this.id,
    required this.item,
    required this.cost,
    required this.anima,
    required this.research,
  });
}

class FestMission {
  final int key;
  final int type;
  final List<int> targets;
  final List<int> points;
  final List<int> hours;
  final String name;

  const FestMission({
    required this.key,
    required this.type,
    required this.targets,
    required this.points,
    required this.hours,
    required this.name,
  });

  int target(int difficulty) => targets.elementAtOrNull(difficulty) ?? 0;

  int pointsAt(int difficulty) => points.elementAtOrNull(difficulty) ?? 0;
}

class HeroStage {
  final int mode;
  final int point;
  final int chapter;
  final int index;
  final bool starred;
  final int stamina;
  final int medal;
  final List<int> items;
  final String name;
  final int exp;
  final int enemyLevel;

  const HeroStage({
    required this.mode,
    required this.point,
    required this.chapter,
    required this.index,
    required this.starred,
    required this.stamina,
    required this.medal,
    required this.items,
    required this.name,
    this.exp = 0,
    this.enemyLevel = 0,
  });
}

class PetSkill {
  static const combat = 2;
  static const cargoShip = 4;
  static const helpBar = 8;
  static const arena = 15;
  static const transmute = 17;
  static const wallRepair = 22;
  static const gatherFinish = 23;
  static const festTime = 26;

  final int type;
  final int subject;
  final int fatigue;
  final List<int> minutes;
  final String name;
  final int group;
  final int kind;

  const PetSkill({
    required this.type,
    required this.subject,
    required this.fatigue,
    required this.minutes,
    required this.name,
    this.group = 0,
    this.kind = 0,
  });

  bool get onOwnCastle =>
      type == 1 && subject == 1 && fatigue == 0 && group != combat;
}

// store_items.tsv: one pack; price 0 = not sold
class StoreItem {
  final int id;
  final int item;
  final int count;
  final int gems;
  final int coins;

  const StoreItem({
    required this.id,
    required this.item,
    required this.count,
    required this.gems,
    required this.coins,
  });
}
