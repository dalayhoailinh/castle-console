import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/entities/quests.dart';
import '../../account_state/domain/entities/social.dart';
import '../../account_state/domain/treasury_cap.dart';
import '../../settings/domain/entities/account_settings.dart';
import 'auto_planner.dart';

import 'dart:math';

import 'entities/intent.dart';
import 'guild_planner.dart';

abstract final class DailyPlanner {
  static List<Intent> timedQuests(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    DateTime now,
    int kind,
  ) {
    final admin = kind == TimedQuests.admin;
    final list = state.quests.of(kind);
    if (list == null ||
        !settings.flag(
          admin ? BoolSetting.adminQuests : BoolSetting.guildQuests,
        ) ||
        (!admin && !GuildPlanner.inGuild(state))) {
      return const [];
    }
    final refresh = list.refreshAt;
    if (refresh != null && !now.isBefore(refresh)) {
      return [
        Intent(
          key: 'quests:$kind:${refresh.millisecondsSinceEpoch}',
          why: QuestsRefresh(kind),
          action: LoadQuestsAction(kind),
          oncePerSession: true,
          sentInDryRun: true,
        ),
        ..._timedQuest(state, tables, now, list),
      ];
    }
    return _timedQuest(state, tables, now, list);
  }

  static List<Intent> _timedQuest(
    AccountState state,
    GameTables tables,
    DateTime now,
    TimedQuests list,
  ) {
    final kind = list.kind;
    final admin = kind == TimedQuests.admin;
    final vip = tables.vipQuests[state.vipLevel ?? 0];
    final byVip = (admin ? vip?.autoAdmin : vip?.autoGuild) ?? false;
    final endsAt = list.endsAt;
    for (final q in list.quests) {
      final over =
          q.state == TimedQuest.running &&
          endsAt != null &&
          !now.isBefore(endsAt);
      final open =
          q.state == TimedQuest.waiting || q.state == TimedQuest.running;
      if (q.state == TimedQuest.ready || over || (byVip && open)) {
        return [
          Intent(
            key: 'quest:$kind:${q.index}:take',
            why: QuestDone(kind, byVip: byVip && !over),
            action: QuestAction(kind, q.index, start: false),
          ),
        ];
      }
    }
    if (byVip || list.running != null) return const [];
    final next = list.quests
        .where((q) => q.state == TimedQuest.waiting)
        .firstOrNull;
    if (next == null) return const [];
    return [
      Intent(
        key: 'quest:$kind:${next.index}:start',
        why: QuestWaiting(kind, list.left),
        action: QuestAction(kind, next.index, start: true),
      ),
    ];
  }

  static List<Intent> vipBox(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    DateTime now,
  ) {
    final vip = state.quests.vip;
    final boxes = tables.vipQuests[state.vipLevel ?? 0]?.boxes ?? 0;
    final last = vip?.lastAt;
    if (vip == null ||
        !settings.flag(BoolSetting.vipQuests) ||
        (last != null && now.difference(last) < VipQuest.every)) {
      return const [];
    }
    for (var box = 0; box < boxes; box++) {
      if (vip.collected & (1 << box) == 0) {
        return [
          Intent(
            key: 'vipBox:$box:${last?.millisecondsSinceEpoch ?? 0}',
            why: VipBoxReady(box + 1, boxes),
            action: VipBoxAction(box),
          ),
        ];
      }
    }
    return const [];
  }

  static List<Intent> mysteryBox(
    AccountState state,
    AccountSettings settings,
    DateTime now,
  ) {
    final box = state.quests.mysteryBox;
    final next = box?.nextAt;
    if (box == null ||
        !settings.flag(BoolSetting.mysteryBox) ||
        (next != null && now.isBefore(next))) {
      return const [];
    }
    return [
      Intent(
        key: 'mysteryBox:${box.openedToday}',
        why: MysteryBoxReady(box.openedToday),
        action: const MysteryBoxAction(),
      ),
    ];
  }

  static const forgeShopLordLevel = 35;

  static bool _opened(FreeGift gift, int? lordLevel) =>
      gift != FreeGift.forge || (lordLevel ?? 0) >= forgeShopLordLevel;

  static List<Intent> freeGifts(
    AccountState state,
    AccountSettings settings,
    DateTime now,
  ) {
    if (!settings.flag(BoolSetting.freeGifts)) return const [];
    return [
      for (final MapEntry(key: gift, value: day) in state.quests.gifts.entries)
        if (FreeGift.ready(day, now) && _opened(gift, state.lordLevel))
          Intent(
            key: 'freeGift:${gift.name}:${day.millisecondsSinceEpoch}',
            why: const FreeGiftReady(),
            action: FreeGiftAction(gift),
          ),
    ];
  }

  static List<Intent> treasury(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    DateTime now,
  ) {
    final crypt = state.social.crypt;
    final gems = state.gems;
    if (crypt == null || gems == null || !settings.flag(BoolSetting.treasury)) {
      return const [];
    }
    if (!crypt.isEmpty) {
      final ends = crypt.endsAt;
      if (ends == null || now.isBefore(ends)) return const [];
      return [
        Intent(
          key: 'treasury:back:${crypt.depositedAt!.millisecondsSinceEpoch}',
          why: TreasuryReady(gems, matured: true),
          action: const TreasuryAction(0),
        ),
      ];
    }
    final cap = TreasuryCap.of(state, tables);
    if (cap == null) return const [];
    final spare = gems - settings.number(IntSetting.treasuryReserve);
    final amount = min(spare, min(cap, Crypt.maximum));
    if (amount < Crypt.minimum) return const [];
    return [
      Intent(
        key: 'treasury:in:$amount',
        why: TreasuryReady(gems, matured: false),
        action: TreasuryAction(amount),
      ),
    ];
  }

  static List<Intent> freePlays(AccountState state, AccountSettings settings) {
    final plays = state.quests.plays;
    if (plays == null) return const [];
    final blessed = plays.blessedLabyrinth;
    final mode = blessed ?? plays.freeLabyrinth;
    final chest = plays.tycoonChests.firstOrNull;
    final roll = plays.tycoonBoard;
    return [
      if (settings.flag(BoolSetting.labyrinth) && mode != null)
        Intent(
          key:
              'labyrinth:${plays.gameDaysSinceLogin}:${plays.labyrinthBoard}:${plays.labyrinthRuns}',
          why: blessed == null
              ? const FreePlay()
              : LabyrinthBlessing(plays.blessed[blessed]!),
          action: LabyrinthAction(mode, run: plays.labyrinthBoard),
          oncePerSession: true,
          sentInDryRun: !plays.labyrinthBoard,
        ),
      if (settings.flag(BoolSetting.tycoon) && chest != null)
        Intent(
          key:
              'tycoon:chest:${plays.gameDaysSinceLogin}:${plays.tycoonUsed}:$chest',
          why: const TycoonChestWaiting(),
          action: TycoonChestAction(chest),
          oncePerSession: true,
        )
      else if (settings.flag(BoolSetting.tycoon) && !plays.tycoonUsed)
        Intent(
          key: 'tycoon:${plays.gameDaysSinceLogin}:$roll',
          why: const FreePlay(),
          action: TycoonAction(roll: roll),
          oncePerSession: true,
          sentInDryRun: !roll,
        ),
    ];
  }

  static List<Intent> dailyShelter(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    DateTime now,
    bool byApp,
  ) {
    final daily = state.quests.daily;
    final sheltered = state.army.sheltered;
    final soldiers = state.army.soldiers;
    if (settings.shelterMode == ShelterMode.always ||
        daily == null ||
        sheltered == null ||
        soldiers == null ||
        !settings.flag(BoolSetting.dailyShelter)) {
      return const [];
    }
    final id = daily.progress.keys
        .where(
          (id) =>
              tables.dailyMissions[id]?.kind == AutoPlanner.dailyShelterKind,
        )
        .firstOrNull;
    if (id == null) return const [];
    final name = tables.dailyMissions[id]!.name;
    final open = daily.isOpen(id) && !daily.done.contains(id);
    if (!open) {
      return [
        if (sheltered == 1 && byApp)
          Intent(
            key: 'shelter:out:$id',
            why: DailyQuestOver(name),
            action: const ShelterAction(null),
          ),
      ];
    }
    if (sheltered > 0 || state.map.lord.isAway(now)) return const [];
    final cell = [
      for (var tier = 1; tier <= 5; tier++)
        for (var kind = 0; kind < 4; kind++)
          if ((soldiers[(kind, tier)] ?? 0) > 0) (kind, tier),
    ].firstOrNull;
    if (cell == null) return const [];
    final (kind, tier) = cell;
    return [
      Intent(
        key: 'shelter:in:$id',
        why: DailyQuestOpen(name),
        action: ShelterAction((tier - 1) * 4 + kind),
      ),
    ];
  }

  static List<Intent> dailyEmoji(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
  ) {
    final daily = state.quests.daily;
    if (daily == null ||
        !GuildPlanner.inGuild(state) ||
        !settings.flag(BoolSetting.dailyEmoji)) {
      return const [];
    }
    final id = daily.progress.keys
        .where(
          (id) => tables.dailyMissions[id]?.kind == AutoPlanner.dailyEmojiKind,
        )
        .firstOrNull;
    if (id == null || !daily.isOpen(id) || daily.done.contains(id)) {
      return const [];
    }
    return [
      Intent(
        key: 'emoji:$id',
        why: DailyQuestOpen(tables.dailyMissions[id]!.name),
        action: const EmojiAction(),
        oncePerSession: true,
      ),
    ];
  }

  static List<Intent> markMailsRead(
    AccountState state,
    AccountSettings settings,
  ) {
    final unread = [
      for (final m in state.social.mails ?? const <MailMeta>[])
        if (!m.isRead) m.id,
    ];
    if (unread.isEmpty || !settings.flag(BoolSetting.mailMarkRead)) {
      return const [];
    }
    final ids = unread.take(AutoPlanner.mailsPerRequest).toList();
    return [
      Intent(
        key: 'mailsRead:${ids.first}',
        why: MailsUnread(unread.length),
        action: MarkMailsReadAction(ids),
      ),
    ];
  }

  static List<Intent> signIn(
    AccountState state,
    AccountSettings settings,
    DateTime now,
  ) {
    final signIn = state.quests.signIn;
    if (signIn == null ||
        !settings.flag(BoolSetting.loginGift) ||
        !signIn.canSign(now)) {
      return const [];
    }
    return [
      Intent(
        key: 'signIn:${signIn.total}',
        why: SignInReady(signIn.total),
        action: SignInAction(signIn.total),
      ),
    ];
  }

  // every done quest at once, like the bot
  static List<Intent> dailyPoints(
    AccountState state,
    AccountSettings settings,
  ) {
    final daily = state.quests.daily;
    final done = daily?.done ?? const <int>[];
    if (daily == null ||
        !settings.flag(BoolSetting.dailyQuests) ||
        done.isEmpty) {
      return const [];
    }
    return [
      Intent(
        key: 'daily:${done.join(',')}',
        why: DailyDone(done.length, daily.points),
        action: const DailyPointsAction(),
      ),
    ];
  }
}
