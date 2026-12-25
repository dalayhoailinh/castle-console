part of 'intent.dart';

final class BuyItemAction extends AutoAction {
  final int storeId;
  final int item;
  final int count;
  final int price;
  final bool coins;

  const BuyItemAction({
    required this.storeId,
    required this.item,
    required this.count,
    required this.price,
    this.coins = false,
  });

  @override
  List<Object?> get props => [storeId, item, count, price, coins];
}

final class GatherAction extends AutoAction {
  final int zone;
  final int point;
  final SoldierGrid troops;
  final int mineKind;
  final int level;
  final int amount;
  final bool inRealm;

  const GatherAction({
    required this.zone,
    required this.point,
    required this.troops,
    required this.mineKind,
    required this.level,
    required this.amount,
    this.inRealm = false,
  });

  @override
  List<Object?> get props => [
    zone,
    point,
    troops,
    mineKind,
    level,
    amount,
    inRealm,
  ];
}

final class HuntAction extends AutoAction {
  final int zone;
  final int point;
  final List<int> heroes;
  final int level;
  final int monsterId;
  final double health;

  const HuntAction({
    required this.zone,
    required this.point,
    required this.heroes,
    required this.level,
    required this.monsterId,
    required this.health,
  });

  @override
  List<Object?> get props => [zone, point, heroes, level, monsterId, health];
}

final class RealmSummonAction extends AutoAction {
  final int monsterId;
  final int level;

  const RealmSummonAction(this.monsterId, this.level);

  @override
  List<Object?> get props => [monsterId, level];
}

final class RealmHitAction extends AutoAction {
  final List<int> heroes;
  final int monsterId;
  final int level;
  final double health;

  const RealmHitAction({
    required this.heroes,
    required this.monsterId,
    required this.level,
    required this.health,
  });

  @override
  List<Object?> get props => [heroes, monsterId, level, health];
}

final class ScanMapAction extends AutoAction {
  final int zone;
  final int point;
  final int factor; // MapScan.square

  const ScanMapAction(this.zone, this.point, this.factor);

  @override
  List<Object?> get props => [zone, point, factor];
}

final class ChatAction extends AutoAction {
  static const guild = 1;

  final int channel;
  final String text;

  const ChatAction(this.channel, this.text);

  @override
  List<Object?> get props => [channel, text];
}

final class WearGearAction extends AutoAction {
  final int slot;
  final int serial;
  final int item;

  const WearGearAction(this.slot, this.serial, {required this.item});

  @override
  List<Object?> get props => [slot, serial, item];
}

final class QuestAction extends AutoAction {
  final int kind;
  final int index;
  final bool start; // false = take the reward

  const QuestAction(this.kind, this.index, {required this.start});

  @override
  List<Object?> get props => [kind, index, start];
}

final class LoadQuestsAction extends AutoAction {
  final int kind;

  const LoadQuestsAction(this.kind);

  @override
  List<Object?> get props => [kind];
}

final class VipBoxAction extends AutoAction {
  final int box;

  const VipBoxAction(this.box);

  @override
  List<Object?> get props => [box];
}

final class AdventureStartAction extends AutoAction {
  final int sn;
  final int point;
  final int choice;
  final AdventureKind kind;

  const AdventureStartAction(this.sn, this.point, this.choice, this.kind);

  @override
  List<Object?> get props => [sn, point, choice, kind];
}

final class AdventureAttackAction extends AutoAction {
  final int sn;
  final SoldierGrid soldiers;

  const AdventureAttackAction(this.sn, this.soldiers);

  @override
  List<Object?> get props => [sn, soldiers];
}

final class AdventureHuntAction extends AutoAction {
  final int sn;
  final List<int> heroes;

  const AdventureHuntAction(this.sn, this.heroes);

  @override
  List<Object?> get props => [sn, heroes];
}

final class AdventureRewardAction extends AutoAction {
  final int sn;
  final int point;
  final AdventureKind kind;

  const AdventureRewardAction(this.sn, this.point, this.kind);

  @override
  List<Object?> get props => [sn, point, kind];
}

final class AdventureLevelAction extends AutoAction {
  final int level;

  const AdventureLevelAction(this.level);

  @override
  List<Object?> get props => [level];
}

final class AdventureRefillAction extends AutoAction {
  const AdventureRefillAction();

  @override
  List<Object?> get props => [];
}

final class MysteryBoxAction extends AutoAction {
  const MysteryBoxAction();

  @override
  List<Object?> get props => [];
}

final class FreeGiftAction extends AutoAction {
  final FreeGift gift;

  const FreeGiftAction(this.gift);

  @override
  List<Object?> get props => [gift];
}

final class ArenaRefreshAction extends AutoAction {
  const ArenaRefreshAction();

  @override
  List<Object?> get props => [];
}

final class ArenaPrizeAction extends AutoAction {
  const ArenaPrizeAction();

  @override
  List<Object?> get props => [];
}

final class ArenaDefenseAction extends AutoAction {
  final List<int> heroes;

  const ArenaDefenseAction(this.heroes);

  @override
  List<Object?> get props => [heroes];
}

final class ArenaFightAction extends AutoAction {
  final int slot;
  final int place;
  final String name;
  final List<int> heroes;

  const ArenaFightAction({
    required this.slot,
    required this.place,
    required this.name,
    required this.heroes,
  });

  @override
  List<Object?> get props => [slot, place, name, heroes];
}

final class SignInAction extends AutoAction {
  final int total;

  const SignInAction(this.total);

  @override
  List<Object?> get props => [total];
}

// Treasury deposit; gems 0 = take back
final class TreasuryAction extends AutoAction {
  final int gems;

  const TreasuryAction(this.gems);

  @override
  List<Object?> get props => [gems];
}

final class LabyrinthAction extends AutoAction {
  final int mode; // DailyPlays.elite / normal
  final bool run;

  const LabyrinthAction(this.mode, {required this.run});

  @override
  List<Object?> get props => [mode, run];
}

final class TycoonAction extends AutoAction {
  final bool roll;

  const TycoonAction({required this.roll});

  @override
  List<Object?> get props => [roll];
}

final class TycoonChestAction extends AutoAction {
  final int chest;

  const TycoonChestAction(this.chest);

  @override
  List<Object?> get props => [chest];
}

// Lord and one troop in; slot null = out
final class ShelterAction extends AutoAction {
  final int? slot;

  const ShelterAction(this.slot);

  @override
  List<Object?> get props => [slot];
}

final class SpeedupAction extends AutoAction {
  final int type;
  final int queue;
  final Map<int, int> items;

  const SpeedupAction(this.type, this.queue, this.items);

  @override
  List<Object?> get props => [type, queue, items];
}

final class EmojiAction extends AutoAction {
  const EmojiAction();

  @override
  List<Object?> get props => [];
}

final class MarkMailsReadAction extends AutoAction {
  final List<int> ids;

  const MarkMailsReadAction(this.ids);

  @override
  List<Object?> get props => [ids];
}

final class DailyPointsAction extends AutoAction {
  const DailyPointsAction();

  @override
  List<Object?> get props => [];
}
