part of 'account_state.dart';

extension on AccountState {
  AccountState _adventure(AdventureChange change) => _copy(
    bag: change is AdventureRewarded ? _gain(change.gainedItems) : null,
    adventure: switch (change) {
      AdventureInfoLoaded(
        :final level,
        :final done,
        :final rewardedLevel,
        :final nextQuestsAt,
      ) =>
        adventure
            .withLevel(level, done, rewardedLevel: rewardedLevel)
            .withNextQuestsAt(nextQuestsAt),
      AdventureLevelChanged(:final level, :final done, :final rewardedLevel) =>
        adventure.withLevel(level, done, rewardedLevel: rewardedLevel),
      AdventureListStarted(:final quest) => adventure.withQuests([quest]),
      AdventureQuestSeen(:final quest) => adventure.withQuest(quest),
      AdventureCleared() => adventure.withQuests(const []),
      AdventureRewarded(:final sn, :final done) => adventure.rewarded(sn, done),
      AdventureStageChanged(:final sn, :final point, :final stage) =>
        adventure.changed(sn, (q) => q.withStage(point, stage)),
      AdventureGrowthSet(:final sn, :final until) => adventure.changed(
        sn,
        (q) => q.withGrowsUntil(until),
      ),
      AdventureConchAsked(:final sn, :final answer) => adventure.changed(
        sn,
        (q) => q.withAnswer(answer),
      ),
      AdventureRaidSet(:final sn, :final at) => adventure.changed(
        sn,
        (q) => q.withRaidAt(at),
      ),
      AdventureRefillSet(:final at) => adventure.withNextQuestsAt(at),
    },
  );
}
