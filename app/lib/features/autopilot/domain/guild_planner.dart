import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/entities/quests.dart';
import '../../account_state/domain/entities/social.dart';
import '../../settings/domain/entities/account_settings.dart';
import 'auto_planner.dart';
import 'entities/intent.dart';

abstract final class GuildPlanner {
  static const boughtClearGap = Duration(seconds: 30);

  static List<Intent> help(
    AccountState state,
    AccountSettings settings,
    DateTime now,
    String? lordName,
  ) {
    final guild = state.social.guildId;
    if (!settings.flag(BoolSetting.requestHelp) ||
        guild == null ||
        guild == 0) {
      return const [];
    }
    final running = <(int, int, DateTime)>[];
    final queues = state.buildQueues;
    for (
      var i = 0;
      i < queues.length && i < AutoPlanner.helpBuilding.length;
      i++
    ) {
      final q = queues[i];
      if (q.isBusy && q.endsAt.isAfter(now)) {
        running.add((AutoPlanner.helpBuilding[i], q.buildId, q.endsAt));
      }
    }
    final research = state.research;
    final researchEnd = research?.endsAt;
    if (research != null &&
        research.isBusy &&
        researchEnd != null &&
        researchEnd.isAfter(now)) {
      running.add((AutoPlanner.helpResearch, research.runningId, researchEnd));
    }
    final asked = {
      for (final h in state.social.helps ?? const <HelpRequest>[])
        if (lordName != null && h.player == lordName) (h.kind, h.eventId),
    };
    return [
      for (final (kind, eventId, end) in running)
        if (!asked.contains((kind, eventId)))
          Intent(
            key: 'help:$kind:${end.millisecondsSinceEpoch}',
            why: QueueRunning(kind),
            action: AskHelpAction(kind),
            oncePerSession: true,
          ),
    ];
  }

  static List<Intent> helpOthers(
    AccountState state,
    AccountSettings settings,
    Set<int> sent,
  ) {
    final waiting = [
      for (final h in state.social.helps ?? const <HelpRequest>[])
        if (!sent.contains(h.serial)) h.serial,
    ];
    if (!settings.flag(BoolSetting.helpOthers) ||
        !inGuild(state) ||
        waiting.isEmpty) {
      return const [];
    }
    final slow =
        settings.flag(BoolSetting.slowHelp) && state.social.helpBarFull;
    final wait = settings.number(IntSetting.helpCheckSeconds);
    return [
      Intent(
        key: 'helpOthers:${waiting.first}',
        why: OthersAsking(waiting.length, slow: slow),
        action: HelpOthersAction(waiting),
        delay: Duration(
          seconds: slow ? wait * AutoPlanner.slowHelpFactor : wait,
        ),
      ),
    ];
  }

  static List<Intent> gifts(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    Set<String> givenUp,
  ) {
    if (!settings.flag(BoolSetting.openGuildGifts) || !inGuild(state)) {
      return const [];
    }
    final gifts = state.social.gifts;
    if (gifts == null) {
      return const [
        Intent(
          key: 'gifts:load',
          why: GiftsUnknown(),
          action: LoadGiftsAction(),
          oncePerSession: true,
        ),
      ];
    }
    // "Open all" and "delete all" skip bought boxes
    bool bought(GuildGift g) => tables.buyGiftBoxes.contains(g.boxId);
    final done = gifts.where((g) => !g.isUnopened && !bought(g)).length;
    final waiting = gifts.where((g) => g.isUnopened && !bought(g)).length;
    final openAll = (state.vipLevel ?? 0) >= GuildGift.openAllFromVip;
    final check = Duration(
      seconds: settings.number(IntSetting.giftCheckSeconds),
    );
    final clear = gifts.reversed
        .where((g) => !g.isUnopened && bought(g))
        .where((g) => !givenUp.contains(_clearKey(g)))
        .firstOrNull;
    return [
      if (openAll && waiting > 0)
        Intent(
          key: 'gifts:openAll',
          why: GiftsWaiting(waiting),
          action: const OpenAllGiftsAction(),
          delay: check,
        ),
      for (final g in gifts.reversed)
        if (g.isUnopened && (!openAll || bought(g)))
          Intent(
            key: 'gift:${_id(g)}',
            why: GiftWaiting(g.sender),
            action: OpenGiftAction(g.serial),
            oncePerSession: true,
            delay: check,
          ),
      if (done > 0)
        Intent(
          key: 'gifts:clear',
          why: GiftsDone(done),
          action: const DeleteGiftsAction(),
        ),
      if (clear != null)
        Intent(
          key: _clearKey(clear),
          why: const GiftsDone(1),
          action: DeleteBoughtGiftAction(clear.serial),
          delay: boughtClearGap,
        ),
    ];
  }

  // Serials restart at 1 once the list empties
  static String _id(GuildGift g) =>
      '${g.serial}:${g.receivedAt.millisecondsSinceEpoch}';

  static String _clearKey(GuildGift g) => 'gift:clear:${_id(g)}';

  static bool inGuild(AccountState state) => (state.social.guildId ?? 0) != 0;

  static List<Intent> fest(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    Set<String> givenUp,
  ) {
    if (!settings.flag(BoolSetting.festMissions)) return const [];
    final fest = state.quests.fest;
    final current = fest?.current;
    if (fest != null && current != null) {
      final target =
          tables.festMissions[current.key]?.target(current.difficulty) ?? 0;
      if (!fest.done && (target <= 0 || fest.progress < target)) {
        return const [];
      }
      return [
        Intent(
          key: 'fest:finish:${current.key}:${fest.pos}:${fest.kind}',
          why: FestMissionDone(current.key),
          action: FestFinishAction(fest.pos, fest.kind, current.key),
        ),
      ];
    }
    if (fest != null && fest.turns <= 0) return const [];
    final first = fest?.cells == null;
    final load = Intent(
      key: first ? 'fest:load:first' : 'fest:load:${fest?.boardsReceived}',
      why: FestBoardDue(first: first),
      action: const FestLoadAction(),
      sentInDryRun: true,
      delay: first ? null : AutoPlanner.festReload,
    );
    if (fest == null || first || fest.error != 0) return [load];
    final pick = _festPick(fest, settings, tables, givenUp);
    if (pick == null) return [load];
    final (pos, kind, slot, points) = pick;
    return [
      load,
      Intent(
        key: _festTakeKey(pos, kind, slot),
        why: FestTurnFree(fest.turns, points),
        action: FestTakeAction(pos, kind, slot),
      ),
    ];
  }

  static String _festTakeKey(int pos, int kind, FestSlot slot) =>
      'fest:take:$kind:$pos:${slot.key}';

  static (int, int, FestSlot, int)? _festPick(
    GuildFest fest,
    AccountSettings settings,
    GameTables tables,
    Set<String> givenUp,
  ) {
    final caps = settings.targets(TargetSetting.festTypes);
    final soloFirst = settings.flag(BoolSetting.festSoloFirst);
    (int, int, FestSlot, int)? best;
    var bestRank = -1;
    void consider(int pos, int kind, FestSlot? slot) {
      if (slot == null || givenUp.contains(_festTakeKey(pos, kind, slot))) {
        return;
      }
      final mission = tables.festMissions[slot.key];
      if (mission == null) return;
      final points = mission.pointsAt(slot.difficulty);
      if (points <= 0 || points > (caps[mission.type] ?? 0)) return;
      final rank = (soloFirst && kind == GuildFest.solo ? 100000 : 0) + points;
      if (rank <= bestRank) return;
      best = (pos, kind, slot, points);
      bestRank = rank;
    }

    for (var i = 0; i < fest.solos.length; i++) {
      consider(i, GuildFest.solo, fest.solos[i]);
    }
    final cells = fest.cells ?? const <FestSlot?>[];
    for (var i = 0; i < cells.length; i++) {
      consider(i, GuildFest.board, cells[i]);
    }
    return best;
  }
}
