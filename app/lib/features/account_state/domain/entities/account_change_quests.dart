part of 'account_change.dart';

final class GearWornLoaded extends QuestChange {
  final List<LordGear?> worn;

  const GearWornLoaded(this.worn);
}

final class GearOwnedLoaded extends QuestChange {
  final bool first;
  final List<LordGear> pieces;

  const GearOwnedLoaded({required this.first, required this.pieces});
}

// a slot changed; serial 0 = empty
final class GearSwapped extends QuestChange {
  final int slot;
  final int serial;

  const GearSwapped(this.slot, this.serial);
}

final class TimedQuestsLoaded extends QuestChange {
  final TimedQuests list;

  const TimedQuestsLoaded(this.list);
}

final class TimedQuestStarted extends QuestChange {
  final int kind;
  final int index;
  final DateTime endsAt;

  const TimedQuestStarted(this.kind, this.index, this.endsAt);
}

final class TimedQuestCollected extends QuestChange {
  final int kind;
  final int index;
  final Map<ResourceKind, int> stocks;

  const TimedQuestCollected(this.kind, this.index, this.stocks);
}

final class TimedQuestsCollected extends QuestChange {
  final int kind;

  const TimedQuestsCollected(this.kind);
}

final class VipQuestLoaded extends QuestChange {
  final VipQuest vip;

  const VipQuestLoaded(this.vip);
}

final class MysteryBoxLoaded extends QuestChange {
  final MysteryBox box;
  final int gems;
  final Map<int, int> items;

  const MysteryBoxLoaded(this.box, {this.gems = 0, this.items = const {}});
}

final class DailyQuestsLoaded extends QuestChange {
  final DailyQuests daily;

  const DailyQuestsLoaded(this.daily);
}

final class DailyQuestProgress extends QuestChange {
  final int id;
  final int progress;

  const DailyQuestProgress(this.id, this.progress);
}

final class DailyPointsCollected extends QuestChange {
  final int points;
  final Map<ResourceKind, int> stocks;

  const DailyPointsCollected(this.points, this.stocks);
}

final class SignInLoaded extends QuestChange {
  final SignIn signIn;

  const SignInLoaded(this.signIn);
}

enum LabyrinthHit {
  hit,
  killed,
  gemMonsterCame,
  gemMonsterLeft,
  gemMonsterDied,
}

final class LabyrinthPlayed extends QuestChange {
  final int state;
  final int mode;
  final LabyrinthHit hit;
  final int gems;
  final int item;
  final int count;
  final int blessed;

  const LabyrinthPlayed(
    this.state, {
    this.mode = DailyPlays.normal,
    this.hit = LabyrinthHit.hit,
    this.gems = 0,
    this.item = 0,
    this.count = 0,
    this.blessed = 0,
  });
}

final class LabyrinthBoardLoaded extends QuestChange {
  final Map<int, int> blessed;

  const LabyrinthBoardLoaded({this.blessed = const {}});
}

final class TycoonBoardLoaded extends QuestChange {
  final List<int> chests;

  const TycoonBoardLoaded({this.chests = const []});
}

final class TycoonPlayed extends QuestChange {
  final List<int> chests;

  const TycoonPlayed({this.chests = const []});
}

final class TycoonChestOpened extends QuestChange {
  final int chest;
  final int item;
  final int count;
  final int gems;

  const TycoonChestOpened(
    this.chest, {
    required this.item,
    required this.count,
    required this.gems,
  });
}

final class DailyReset extends QuestChange {
  const DailyReset();
}

final class MailsMarkedRead extends QuestChange {
  final List<int> ids;

  const MailsMarkedRead(this.ids);
}

final class ItemsCounted extends QuestChange {
  final Map<int, int> items;

  const ItemsCounted(this.items);
}

final class HeroGearWorn extends QuestChange {
  final int hero;
  final int mask;
  final Map<int, int> items;

  const HeroGearWorn({
    required this.hero,
    required this.mask,
    required this.items,
  });
}

final class HeroQueueStarted extends QuestChange {
  final bool star;
  final int hero;
  final DateTime begin;
  final int seconds;
  final Map<int, int> items;

  const HeroQueueStarted({
    required this.star,
    required this.hero,
    required this.begin,
    required this.seconds,
    this.items = const {},
  });
}

final class HeroRanked extends QuestChange {
  final int hero;
  final int rank;
  final int mask;

  const HeroRanked({
    required this.hero,
    required this.rank,
    required this.mask,
  });
}

final class HeroExpPoolChanged extends QuestChange {
  final int pool;

  const HeroExpPoolChanged(this.pool);
}

final class HeroLevelled extends QuestChange {
  final int hero;
  final int level;
  final int exp;
  final int pool;

  const HeroLevelled({
    required this.hero,
    required this.level,
    required this.exp,
    required this.pool,
  });
}

final class HeroStarred extends QuestChange {
  final int hero;
  final int star;
  final Map<int, int> items;

  const HeroStarred({
    required this.hero,
    required this.star,
    required this.items,
  });
}

final class ArenaLoaded extends QuestChange {
  final ArenaState arena;

  const ArenaLoaded(this.arena);
}

final class ArenaTargetsLoaded extends QuestChange {
  final List<ArenaTarget> targets;
  final bool refreshed;

  const ArenaTargetsLoaded(this.targets, {this.refreshed = false});
}

final class ArenaFought extends QuestChange {
  final int stars; // 0 lost, 1..3 won
  final int place;
  final int foughtToday;
  final DateTime at;

  const ArenaFought({
    required this.stars,
    required this.place,
    required this.foughtToday,
    required this.at,
  });

  bool get won => stars > 0;
}

final class ArenaRefused extends QuestChange {
  final bool fight;
  final int code;

  const ArenaRefused(this.fight, this.code);
}

final class ArenaDefenseSet extends QuestChange {
  final List<int> heroes;

  const ArenaDefenseSet(this.heroes);
}

final class ArenaPrizeTaken extends QuestChange {
  final int gems;

  const ArenaPrizeTaken(this.gems);
}

final class HeroGachaLoaded extends QuestChange {
  final HeroGacha gacha;
  final Map<int, int> drawn;

  const HeroGachaLoaded(this.gacha, {this.drawn = const {}});
}

final class HeroCreated extends QuestChange {
  final OwnedHero hero;
  final Map<int, int> items;

  const HeroCreated({required this.hero, required this.items});
}

final class StageSwept extends QuestChange {
  final int mode;
  final int point;
  final int runs;
  final int stamina;
  final DateTime staminaAt;
  final Map<int, int> drops;
  final int? lordLevel;

  const StageSwept({
    required this.mode,
    required this.point,
    required this.runs,
    required this.stamina,
    required this.staminaAt,
    required this.drops,
    this.lordLevel,
  });
}

final class StageFought extends QuestChange {
  final int stars; // 0 = lost
  final int mode;
  final int record;
  final int stamina;
  final DateTime staminaAt;
  final int? lordLevel;

  const StageFought({
    required this.stars,
    required this.mode,
    required this.record,
    required this.stamina,
    required this.staminaAt,
    this.lordLevel,
  });
}

final class ItemBought extends QuestChange {
  final int item;
  final int count;
  final int? gems;
  final int? guildCoins;

  const ItemBought({
    required this.item,
    required this.count,
    this.gems,
    this.guildCoins,
  });
}
