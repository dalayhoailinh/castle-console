import 'dart:math';

import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/entities/adventure.dart';
import '../../account_state/domain/entities/army.dart';
import '../../account_state/domain/entities/world.dart';
import '../../account_state/domain/march_size.dart';
import '../../settings/domain/entities/account_settings.dart';
import 'auto_planner.dart';
import 'entities/intent.dart';

typedef FightPlan = ({List<Intent> intents, bool holdsTroops});

abstract final class AdventureFights {
  static const maxLosses = 2;
  static const recallMargin = Duration(seconds: 30);

  static const _nothing = (intents: <Intent>[], holdsTroops: false);

  static FightPlan plan(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    DateTime now,
    Set<String> givenUp, {
    bool canRecall = true,
  }) {
    if (!settings.flag(BoolSetting.adventureLog)) return _nothing;
    final quests = state.adventure.quests;
    final server = state.adventure.serverTime(now);
    final fights = quests
        .where(
          (q) =>
              (q.kind == AdventureKind.fortress ||
                  q.kind == AdventureKind.raid) &&
              q.statusAt(server) is AdventureReady,
        )
        .toList();
    final lost = [
      for (final q in fights)
        if (q.lossesSinceLogin >= maxLosses) _lostTooOften(q),
    ];
    AdventureQuest? ready(AdventureKind kind) => fights
        .where(
          (q) =>
              q.kind == kind &&
              q.lossesSinceLogin < maxLosses &&
              !givenUp.contains(_key(q)),
        )
        .firstOrNull;
    final fortress = ready(AdventureKind.fortress);
    final raid = ready(AdventureKind.raid);
    final raidRunning = quests.any((q) => q.isRaidRunning);
    final soldiers = state.army.soldiers;
    final marches = state.map.marches;
    final slots = state.map.marchSlots;
    final size = MarchSize.attack(state, tables);
    if (soldiers == null ||
        marches == null ||
        slots == null ||
        size == null ||
        size == 0 ||
        (fortress == null && raid == null && !raidRunning)) {
      return (intents: lost, holdsTroops: false);
    }
    if (AutoPlanner.danger(state, settings, now)) {
      return (intents: lost, holdsTroops: true);
    }
    final away = [
      for (final m in marches)
        if (m.bringsTroopsBack && !givenUp.contains(_recallKey(m))) m,
    ];
    final home = soldiers.values.fold(0, (a, b) => a + b);
    final armies =
        (fortress == null ? 0 : 1) + (raid == null && !raidRunning ? 0 : 1);
    final needed = size * armies;
    final out = marches.where((m) => m.slot != March.huntSlot).length;
    final attack = fortress != null && out < slots && home > 0
        ? _attack(fortress, soldiers, size)
        : null;
    final start = raid != null && !raidRunning && home > 0
        ? _start(raid)
        : null;
    final List<Intent> steps;
    if (home >= needed) {
      steps = [?attack, ?start];
    } else if (away.isNotEmpty) {
      steps = [
        for (final m in away)
          if (canRecall &&
              m.isGathering &&
              m.endsAt.isAfter(now.add(recallMargin)))
            _recall(m, needed, home),
      ];
    } else {
      steps = raidRunning ? const [] : [?(attack ?? start)];
    }
    final waits = raidRunning || steps.isNotEmpty || away.isNotEmpty;
    return (intents: [...lost, ...steps], holdsTroops: waits);
  }

  static Intent _attack(AdventureQuest quest, SoldierGrid soldiers, int size) =>
      Intent(
        key: _key(quest),
        why: AdventureQuestReady(quest.kind),
        action: AdventureAttackAction(
          quest.serverSerial,
          strongest(soldiers, size),
        ),
      );

  static Intent _start(AdventureQuest quest) => Intent(
    key: _key(quest),
    why: AdventureQuestReady(quest.kind),
    action: AdventureStartAction(quest.serverSerial, 0, 0, quest.kind),
  );

  static Intent _recall(March march, int needed, int home) => Intent(
    key: _recallKey(march),
    why: AdventureNeedsTroops(needed, home),
    action: RecallAction(march.slot),
  );

  static Intent _lostTooOften(AdventureQuest quest) => Intent(
    key: 'adventure:lost:${quest.serverSerial}',
    why: AdventureQuestReady(quest.kind),
    blocked: LostTooOften(quest.kind, quest.lossesSinceLogin),
  );

  static SoldierGrid strongest(SoldierGrid home, int size) {
    final cells =
        [
          for (final MapEntry(:key, :value) in home.entries)
            if (value > 0) (key, value),
        ]..sort((a, b) {
          final byTier = b.$1.$2.compareTo(a.$1.$2);
          return byTier != 0 ? byTier : b.$2.compareTo(a.$2);
        });
    final picked = <(int, int), int>{};
    var left = size;
    for (final (cell, count) in cells) {
      if (left == 0) break;
      picked[cell] = min(count, left);
      left -= picked[cell]!;
    }
    return picked;
  }

  static String _key(AdventureQuest quest) =>
      'adventure:${quest.kind.name}:${quest.serverSerial}:${quest.lossesSinceLogin}';

  static String _recallKey(March march) =>
      'adventure:recall:${march.slot}:${march.endsAt.millisecondsSinceEpoch}';
}
