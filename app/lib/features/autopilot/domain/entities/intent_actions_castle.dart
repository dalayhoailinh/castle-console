part of 'intent.dart';

final class UseItemAction extends AutoAction {
  final int itemId;
  final int quantity;

  const UseItemAction(this.itemId, this.quantity);

  @override
  List<Object?> get props => [itemId, quantity];
}

final class RecallAction extends AutoAction {
  final int slot;
  final bool camping;

  const RecallAction(this.slot, {this.camping = false});

  @override
  List<Object?> get props => [slot, camping];
}

final class WithdrawAction extends AutoAction {
  final int slot;

  const WithdrawAction(this.slot);

  @override
  List<Object?> get props => [slot];
}

final class AskHelpAction extends AutoAction {
  final int kind;

  const AskHelpAction(this.kind);

  @override
  List<Object?> get props => [kind];
}

final class HelpOthersAction extends AutoAction {
  final List<int> serials;

  const HelpOthersAction(this.serials);

  @override
  List<Object?> get props => [serials];
}

final class LoadGiftsAction extends AutoAction {
  const LoadGiftsAction();

  @override
  List<Object?> get props => [];
}

final class OpenGiftAction extends AutoAction {
  final int serial;

  const OpenGiftAction(this.serial);

  @override
  List<Object?> get props => [serial];
}

final class OpenAllGiftsAction extends AutoAction {
  const OpenAllGiftsAction();

  @override
  List<Object?> get props => [];
}

final class DeleteGiftsAction extends AutoAction {
  const DeleteGiftsAction();

  @override
  List<Object?> get props => [];
}

final class DeleteBoughtGiftAction extends AutoAction {
  final int serial;

  const DeleteBoughtGiftAction(this.serial);

  @override
  List<Object?> get props => [serial];
}

final class UpgradeBuildingAction extends AutoAction {
  final int x;
  final int y;
  final int buildId;
  final int toLevel;
  final List<(int, int)> boxes;

  const UpgradeBuildingAction({
    required this.x,
    required this.y,
    required this.buildId,
    required this.toLevel,
    this.boxes = const [],
  });

  @override
  List<Object?> get props => [x, y, buildId, toLevel, boxes];
}

final class RentQueueAction extends AutoAction {
  final int times;
  final int gems;

  const RentQueueAction({required this.times, required this.gems});

  @override
  List<Object?> get props => [times, gems];
}

final class UpgradeFurnitureAction extends AutoAction {
  final int x;
  final int y;
  final int buildId;
  final int level;

  const UpgradeFurnitureAction({
    required this.x,
    required this.y,
    required this.buildId,
    required this.level,
  });

  @override
  List<Object?> get props => [x, y, buildId, level];
}

final class TrainAction extends AutoAction {
  final int kind;
  final int tier;
  final int count;
  final List<(int, int)> boxes;

  const TrainAction(this.kind, this.tier, this.count, {this.boxes = const []});

  @override
  List<Object?> get props => [kind, tier, count, boxes];
}

final class SanctuaryReviveAction extends AutoAction {
  final int serverSeconds; // the game sends its server clock

  const SanctuaryReviveAction(this.serverSeconds);

  @override
  List<Object?> get props => [serverSeconds];
}

final class SanctuaryHealAction extends AutoAction {
  final SoldierGrid troops;

  const SanctuaryHealAction(this.troops);

  @override
  List<Object?> get props => [troops];
}

final class TakeAidAction extends AutoAction {
  const TakeAidAction();

  @override
  List<Object?> get props => [];
}

final class HealAction extends AutoAction {
  final SoldierGrid troops;
  final List<(int, int)> boxes;

  const HealAction(this.troops, {this.boxes = const []});

  @override
  List<Object?> get props => [troops, boxes];
}

final class ResearchAction extends AutoAction {
  final int id;
  final int level;
  final List<(int, int)> boxes;

  const ResearchAction(this.id, this.level, {this.boxes = const []});

  @override
  List<Object?> get props => [id, level, boxes];
}

final class TechnolabeAction extends AutoAction {
  final int id;
  final int level;

  const TechnolabeAction(this.id, this.level);

  @override
  List<Object?> get props => [id, level];
}

final class CargoTradeAction extends AutoAction {
  final int slot;
  final CargoOffer offer;
  final List<(int, int)> boxes;

  const CargoTradeAction(this.slot, this.offer, {this.boxes = const []});

  @override
  List<Object?> get props => [slot, offer, boxes];
}

final class TalentAction extends AutoAction {
  final Map<int, int> adds;

  const TalentAction(this.adds);

  @override
  List<Object?> get props => [adds];
}
