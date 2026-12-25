part of 'intent.dart';

final class VipBoxReady extends Why {
  final int box;
  final int boxes;

  const VipBoxReady(this.box, this.boxes);

  @override
  List<Object?> get props => [box, boxes];
}

final class AdventureQuestReady extends Why {
  final AdventureKind kind;

  const AdventureQuestReady(this.kind);

  @override
  List<Object?> get props => [kind];
}

final class AdventureNeedsTroops extends Why {
  final int needed;
  final int home;

  const AdventureNeedsTroops(this.needed, this.home);

  @override
  List<Object?> get props => [needed, home];
}

final class AdventureQuestDone extends Why {
  final AdventureKind kind;

  const AdventureQuestDone(this.kind);

  @override
  List<Object?> get props => [kind];
}

final class AdventureLevelReady extends Why {
  final int done;
  final int needed;

  const AdventureLevelReady(this.done, this.needed);

  @override
  List<Object?> get props => [done, needed];
}

final class AdventureRefillDue extends Why {
  final DateTime at;

  const AdventureRefillDue(this.at);

  @override
  List<Object?> get props => [at];
}

final class MysteryBoxReady extends Why {
  final int opened;

  const MysteryBoxReady(this.opened);

  @override
  List<Object?> get props => [opened];
}

final class FreeGiftReady extends Why {
  const FreeGiftReady();
}

final class ArenaGemsWaiting extends Why {
  final int gems;

  const ArenaGemsWaiting(this.gems);

  @override
  List<Object?> get props => [gems];
}

final class ArenaNotOpened extends Why {
  const ArenaNotOpened();
}

final class ArenaDefenseOutdated extends Why {
  const ArenaDefenseOutdated();
}

final class ArenaLostLast extends Why {
  const ArenaLostLast();
}

final class ArenaTargetsStronger extends Why {
  final int ours;

  const ArenaTargetsStronger(this.ours);

  @override
  List<Object?> get props => [ours];
}

final class ArenaFightReady extends Why {
  final int fought;
  final int ours;
  final int theirs;

  const ArenaFightReady(this.fought, this.ours, this.theirs);

  @override
  List<Object?> get props => [fought, ours, theirs];
}

final class SignInReady extends Why {
  final int total;

  const SignInReady(this.total);

  @override
  List<Object?> get props => [total];
}

final class TreasuryReady extends Why {
  final int gems;
  final bool matured;

  const TreasuryReady(this.gems, {required this.matured});

  @override
  List<Object?> get props => [gems, matured];
}

final class FreePlay extends Why {
  final bool forQuest;

  const FreePlay({this.forQuest = false});

  @override
  List<Object?> get props => [forQuest];
}

final class LabyrinthBlessing extends Why {
  final int left;

  const LabyrinthBlessing(this.left);

  @override
  List<Object?> get props => [left];
}

final class TycoonChestWaiting extends Why {
  const TycoonChestWaiting();
}

final class DailyQuestOpen extends Why {
  final String quest;

  const DailyQuestOpen(this.quest);

  @override
  List<Object?> get props => [quest];
}

final class DailyQuestOver extends Why {
  final String quest;

  const DailyQuestOver(this.quest);

  @override
  List<Object?> get props => [quest];
}

final class BoostOver extends Why {
  final int effect;

  const BoostOver(this.effect);

  @override
  List<Object?> get props => [effect];
}
