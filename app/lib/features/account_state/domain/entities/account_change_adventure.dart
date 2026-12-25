part of 'account_change.dart';

final class AdventureInfoLoaded extends AdventureChange {
  final int level;
  final int done;
  final int rewardedLevel;
  final DateTime? nextQuestsAt;

  const AdventureInfoLoaded({
    required this.level,
    required this.done,
    required this.rewardedLevel,
    this.nextQuestsAt,
  });
}

final class AdventureListStarted extends AdventureChange {
  final AdventureQuest quest;

  const AdventureListStarted(this.quest);
}

final class AdventureQuestSeen extends AdventureChange {
  final AdventureQuest quest;

  const AdventureQuestSeen(this.quest);
}

final class AdventureCleared extends AdventureChange {
  const AdventureCleared();
}

final class AdventureRewarded extends AdventureChange {
  final int sn;
  final int done;
  final Map<int, int> gainedItems;

  const AdventureRewarded(this.sn, this.done, {this.gainedItems = const {}});
}

final class AdventureLevelChanged extends AdventureChange {
  final int level;
  final int done;
  final int rewardedLevel;

  const AdventureLevelChanged(this.level, this.done, this.rewardedLevel);
}

final class AdventureStageChanged extends AdventureChange {
  final int sn;
  final int point;
  final int stage;

  const AdventureStageChanged(
    this.sn, {
    required this.point,
    required this.stage,
  });
}

final class AdventureGrowthSet extends AdventureChange {
  final int sn;
  final DateTime until;

  const AdventureGrowthSet(this.sn, this.until);
}

final class AdventureConchAsked extends AdventureChange {
  final int sn;
  final int answer;

  const AdventureConchAsked(this.sn, this.answer);
}

final class AdventureRaidSet extends AdventureChange {
  final int sn;
  final DateTime at;

  const AdventureRaidSet(this.sn, this.at);
}

final class AdventureRefillSet extends AdventureChange {
  final DateTime? at;

  const AdventureRefillSet(this.at);
}
