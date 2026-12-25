import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/entities/adventure.dart';
import '../../settings/domain/entities/account_settings.dart';
import 'auto_planner.dart';
import 'hunt_planner.dart';
import 'entities/intent.dart';

abstract final class AdventurePlanner {
  static const flowerEnergy = 1;

  static List<Intent> starts(
    AccountState state,
    AccountSettings settings,
    DateTime now,
  ) {
    if (!settings.flag(BoolSetting.adventureLog)) return const [];
    final adventure = state.adventure;
    final server = adventure.serverTime(now);
    for (final quest in adventure.quests) {
      if (quest.kind == AdventureKind.raid) continue;
      final start = quest.startAt(server);
      if (start == null) continue;
      return [
        Intent(
          key:
              'adventure:start:${quest.serverSerial}:${quest.stages.join('-')}',
          why: AdventureQuestReady(quest.kind),
          action: AdventureStartAction(
            quest.serverSerial,
            start.point,
            start.choice,
            quest.kind,
          ),
        ),
      ];
    }
    return const [];
  }

  static List<Intent> flower(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    DateTime now,
  ) {
    if (!settings.flag(BoolSetting.adventureLog)) return const [];
    final server = state.adventure.serverTime(now);
    final quest = state.adventure.quests
        .where((q) => q.canHunt(server))
        .firstOrNull;
    final energy = state.energy;
    final marches = state.map.marches;
    if (quest == null ||
        energy == null ||
        marches == null ||
        energy.at(now) < flowerEnergy ||
        marches.any((m) => m.usesHeroes) ||
        AutoPlanner.danger(state, settings, now)) {
      return const [];
    }
    final heroes = HuntPlanner.team(
      counter: 0,
      chosen: settings.flag(BoolSetting.huntChosenHeroes),
      agiHeroes: settings.list(ListSetting.huntAgiHeroes),
      intHeroes: settings.list(ListSetting.huntIntHeroes),
      lastTeam: state.map.huntHeroes,
      owned: state.heroes,
      heroKinds: tables.heroKinds,
      away: state.awayHeroes(now),
    );
    if (heroes.every((id) => id == 0)) return const [];
    return [
      Intent(
        key: 'adventure:flower:${quest.serverSerial}:${quest.stages.join('-')}',
        why: AdventureQuestReady(quest.kind),
        action: AdventureHuntAction(quest.serverSerial, heroes),
      ),
    ];
  }

  static List<Intent> refill(
    AccountState state,
    AccountSettings settings,
    DateTime now,
  ) {
    if (!settings.flag(BoolSetting.adventureLog)) return const [];
    final adventure = state.adventure;
    final due = adventure.nextQuestsAt;
    if (due == null) return const [];
    if (!adventure.serverTime(now).isAfter(due)) return const [];
    return [
      Intent(
        key: 'adventure:refill:${due.millisecondsSinceEpoch}',
        why: AdventureRefillDue(due),
        action: const AdventureRefillAction(),
        oncePerSession: true,
      ),
    ];
  }

  static List<Intent> rewards(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
  ) {
    final adventure = state.adventure;
    final level = adventure.level;
    final needed = tables.adventureQuests[level];
    if (level == null ||
        needed == null ||
        !settings.flag(BoolSetting.adventureLog)) {
      return const [];
    }
    if (adventure.mustTakeLevel(needed)) {
      if (!adventure.canTakeLevel(needed)) return const [];
      return [
        Intent(
          key: 'adventure:level:$level',
          why: AdventureLevelReady(adventure.done, needed),
          action: AdventureLevelAction(level),
        ),
      ];
    }
    final quest = adventure.quests.where((q) => q.isDone).firstOrNull;
    if (quest == null) return const [];
    return [
      Intent(
        key: 'adventure:reward:${quest.serverSerial}',
        why: AdventureQuestDone(quest.kind),
        action: AdventureRewardAction(
          quest.serverSerial,
          quest.rewardPoint,
          quest.kind,
        ),
      ),
    ];
  }
}
