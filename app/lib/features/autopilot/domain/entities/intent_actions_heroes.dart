part of 'intent.dart';

final class FamiliarTrainAction extends AutoAction {
  final int slot;
  final int familiar;
  final List<int> heroes;

  const FamiliarTrainAction(this.slot, this.familiar, this.heroes);

  @override
  List<Object?> get props => [slot, familiar, heroes];
}

final class FamiliarDoneAction extends AutoAction {
  final int familiar;

  const FamiliarDoneAction(this.familiar);

  @override
  List<Object?> get props => [familiar];
}

final class PactCraftAction extends AutoAction {
  final int recipe;
  final int item;
  final int count;
  final List<(int, int)> boxes;

  const PactCraftAction(
    this.recipe,
    this.item,
    this.count, {
    this.boxes = const [],
  });

  @override
  List<Object?> get props => [recipe, item, count, boxes];
}

final class HeroWearAction extends AutoAction {
  final int hero;
  final int slot;
  final int item;

  const HeroWearAction(this.hero, this.slot, this.item);

  @override
  List<Object?> get props => [hero, slot, item];
}

final class GearCombineAction extends AutoAction {
  final int item;

  const GearCombineAction(this.item);

  @override
  List<Object?> get props => [item];
}

final class HeroUpAction extends AutoAction {
  final HeroUp kind;
  final int hero;

  const HeroUpAction(this.kind, this.hero);

  @override
  List<Object?> get props => [kind, hero];
}

enum HeroUp { rank, star, hire, freeRank, freeStar }

final class HeroLevelUpAction extends AutoAction {
  final int hero;
  final int exp;

  const HeroLevelUpAction(this.hero, this.exp);

  @override
  List<Object?> get props => [hero, exp];
}

final class HeroFreeDrawAction extends AutoAction {
  const HeroFreeDrawAction();

  @override
  List<Object?> get props => [];
}

final class FamiliarPromoteAction extends AutoAction {
  final int familiar;

  const FamiliarPromoteAction(this.familiar);

  @override
  List<Object?> get props => [familiar];
}

final class FamiliarSkillAction extends AutoAction {
  final int zone;
  final int point;
  final int familiar;
  final int skill;

  const FamiliarSkillAction(this.zone, this.point, this.familiar, this.skill);

  @override
  List<Object?> get props => [zone, point, familiar, skill];
}

final class SweepStageAction extends AutoAction {
  final int kind;
  final int mode;
  final int point;

  const SweepStageAction(this.kind, this.mode, this.point);

  @override
  List<Object?> get props => [kind, mode, point];
}

final class OpenPactAction extends AutoAction {
  final int item;
  final int count;

  const OpenPactAction(this.item, this.count);

  @override
  List<Object?> get props => [item, count];
}

final class FestLoadAction extends AutoAction {
  const FestLoadAction();

  @override
  List<Object?> get props => [];
}

final class FestTakeAction extends AutoAction {
  final int pos;
  final int kind; // GuildFest.board / solo
  final FestSlot slot;

  const FestTakeAction(this.pos, this.kind, this.slot);

  @override
  List<Object?> get props => [pos, kind, slot];
}

final class FestFinishAction extends AutoAction {
  final int pos;
  final int kind;
  final int key;

  const FestFinishAction(this.pos, this.kind, this.key);

  @override
  List<Object?> get props => [pos, kind, key];
}
