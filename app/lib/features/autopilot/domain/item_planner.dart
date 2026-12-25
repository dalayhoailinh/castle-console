import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../settings/domain/entities/account_settings.dart';
import 'auto_planner.dart';
import 'entities/intent.dart';
import 'speedup_planner.dart';

abstract final class ItemPlanner {
  static const _anySpeedup = 1;

  static const _boostEffects = {
    BoolSetting.foodBoost: 242,
    BoolSetting.stoneBoost: 243,
    BoolSetting.woodBoost: 244,
    BoolSetting.oreBoost: 245,
    BoolSetting.goldBoost: 246,
    BoolSetting.gatherBoost: 254,
  };

  static const _coinBoosts = {
    242: BoolSetting.coinFoodBoost,
    243: BoolSetting.coinStoneBoost,
    244: BoolSetting.coinWoodBoost,
    245: BoolSetting.coinOreBoost,
    246: BoolSetting.coinGoldBoost,
    254: BoolSetting.coinGatherBoost,
  };

  static Intent useItem(
    String key,
    int? itemId,
    Cover cover,
    Why why,
    bool urgent, {
    BuyItemAction? buy,
    bool insist = false,
  }) {
    if (itemId != null) {
      return Intent(
        key: key,
        why: why,
        action: UseItemAction(itemId, 1),
        urgent: urgent,
        neverGivesUp: insist,
      );
    }
    if (buy == null) {
      return Intent(key: key, why: why, blocked: NoneInBag(cover));
    }
    return Intent(
      key: '$key:buy:${buy.item}',
      why: why,
      action: buy,
      urgent: urgent,
      neverGivesUp: insist,
    );
  }

  static BuyItemAction? byCoins(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    int item, {
    bool pressed = false,
  }) {
    final coins = state.social.guildCoins;
    if (!settings.flag(BoolSetting.spendCoins) || coins == null) return null;
    final pack = _cheapestPack(tables, item, (p) => p.coins);
    if (pack == null) return null;
    final reserve = pressed ? 0 : settings.number(IntSetting.coinReserve);
    if (coins - pack.coins < reserve) return null;
    return BuyItemAction(
      storeId: pack.id,
      item: item,
      count: pack.count,
      price: pack.coins,
      coins: true,
    );
  }

  static BuyItemAction? byGems(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    int item, {
    bool pressed = false,
  }) {
    final gems = state.gems;
    if (!settings.flag(BoolSetting.spendGems) || gems == null) return null;
    final pack = _cheapestPack(tables, item, (p) => p.gems);
    if (pack == null) return null;
    final reserve = pressed ? 0 : settings.number(IntSetting.gemReserve);
    if (gems - pack.gems < reserve) return null;
    return BuyItemAction(
      storeId: pack.id,
      item: item,
      count: pack.count,
      price: pack.gems,
    );
  }

  // By hand: no switch, no reserve; null = not sold
  static BuyItemAction? gemOffer(GameTables tables, int item) {
    final pack = _cheapestPack(tables, item, (p) => p.gems);
    if (pack == null) return null;
    return BuyItemAction(
      storeId: pack.id,
      item: item,
      count: pack.count,
      price: pack.gems,
    );
  }

  // Lowest price per item; 0 = not sold that way
  static StoreItem? _cheapestPack(
    GameTables tables,
    int item,
    int Function(StoreItem) price,
  ) {
    StoreItem? best;
    for (final p in tables.storeItems) {
      if (p.item != item || price(p) <= 0 || p.count <= 0) continue;
      if (best == null || price(p) * best.count < price(best) * p.count) {
        best = p;
      }
    }
    return best;
  }

  static List<Intent> boosts(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    DateTime now,
    Map<int, DateTime> used,
  ) {
    final bag = state.bag;
    if (bag == null || !state.buffsKnown) return const [];
    bool running(int effect) =>
        (used[effect]?.isAfter(now) ?? false) ||
        state.buffs.any(
          (b) =>
              tables.boostItems[b.itemId]?.$1 == effect &&
              b.endsAt.isAfter(now),
        );
    Intent? use(int effect, {int? value}) {
      if (running(effect)) return null;
      final items = [
        for (final MapEntry(key: item, value: count) in bag.entries)
          if (count > 0)
            if (tables.boostItems[item] case (final e, final minutes, final v)
                when e == effect && (value == null || v == value))
              (item, minutes),
      ]..sort((a, b) => a.$2.compareTo(b.$2));
      if (items.isEmpty) {
        final buy = value == null
            ? _coinBoost(state, settings, tables, effect)
            : null;
        if (buy == null) return null;
        return Intent(
          key: 'boost:$effect:buy:${buy.item}',
          why: BoostOver(effect),
          action: buy,
        );
      }
      return Intent(
        key: 'boost:$effect:${items.first.$1}',
        why: BoostOver(effect),
        action: UseItemAction(items.first.$1, 1),
      );
    }

    final upkeep50 = settings.flag(BoolSetting.upkeep50)
        ? use(AutoPlanner.upkeepEffect, value: 5000)
        : null;
    return [
      for (final MapEntry(key: setting, value: effect) in _boostEffects.entries)
        if (settings.flag(setting)) ?use(effect),
      ?upkeep50,
      if (upkeep50 == null && settings.flag(BoolSetting.upkeep25))
        ?use(AutoPlanner.upkeepEffect, value: 2500),
    ];
  }

  static BuyItemAction? _coinBoost(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    int effect,
  ) {
    final flag = _coinBoosts[effect];
    if (flag == null || !settings.flag(flag)) return null;
    BuyItemAction? best;
    var bestMinutes = 0;
    for (final p in tables.storeItems) {
      if (tables.boostItems[p.item] case (final e, final minutes, _)
          when e == effect && p.coins > 0) {
        final buy = byCoins(state, settings, tables, p.item);
        if (buy == null) continue;
        if (best == null || buy.price * bestMinutes < best.price * minutes) {
          best = buy;
          bestMinutes = minutes;
        }
      }
    }
    return best;
  }

  static List<Intent> coinVip(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
  ) {
    final level = state.vipLevel;
    final target = settings.number(IntSetting.coinVipLevel);
    final bag = state.bag;
    if (level == null || level >= target || bag == null) return const [];
    if (!settings.flag(BoolSetting.useVip)) return const [];
    if (bag.entries.any(
      (e) =>
          e.value > 0 && tables.itemEffects[e.key]?.kind == AutoPlanner.kindVip,
    )) {
      return const [];
    }
    final buy = byCoins(state, settings, tables, AutoPlanner.vipPointsItem);
    if (buy == null) return const [];
    return [
      Intent(
        key: 'vip:buy:${state.social.guildCoins}',
        why: VipWanted(level, target),
        action: buy,
      ),
    ];
  }

  static List<Intent> coinExtra(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
  ) {
    final coins = state.social.guildCoins;
    final max = settings.number(IntSetting.coinMax);
    if (!settings.flag(BoolSetting.coinExtraBuy) || coins == null) {
      return const [];
    }
    if (coins <= max) return const [];
    final buy = byCoins(
      state,
      settings,
      tables,
      settings.number(IntSetting.coinExtraItem),
    );
    if (buy == null) return const [];
    return [
      Intent(key: 'coins:buy:$coins', why: CoinsOver(coins, max), action: buy),
    ];
  }

  static List<Intent> speedups(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    DateTime now,
  ) {
    final bag = state.bag;
    if (bag == null || !settings.flag(BoolSetting.useSpeedups)) {
      return const [];
    }
    final research = state.research;
    final training = state.army.training;
    final queues = <(int, int, DateTime, int)>[
      if (settings.flag(BoolSetting.speedBuild))
        for (var i = 0; i < state.buildQueues.length; i++)
          if (state.buildQueues[i].kind != BuildQueueKind.none)
            (AutoPlanner.speedBuilding, i, state.buildQueues[i].endsAt, 0),
      if (settings.flag(BoolSetting.speedResearch) &&
          research != null &&
          research.isBusy)
        (AutoPlanner.speedResearch, 0, research.endsAt!, 12),
      if (settings.flag(BoolSetting.speedTraining) &&
          training != null &&
          training.isBusy)
        (AutoPlanner.speedTraining, 0, training.endsAt!, 21),
    ];
    final generalBuildOnly = settings.flag(BoolSetting.speedGeneralBuildOnly);
    final wait = settings.flag(BoolSetting.speedWaitHelp)
        ? Duration(minutes: settings.number(IntSetting.speedWaitMinutes))
        : null;
    final intents = <Intent>[];
    for (final (type, queue, ends, own) in queues) {
      final left = ends.difference(now).inSeconds;
      if (left <= 0) continue;
      final general = type == AutoPlanner.speedBuilding || !generalBuildOnly;
      final picks = SpeedupPlanner.pick(
        secondsLeft: left,
        items: {
          for (final MapEntry(key: item, value: count) in bag.entries)
            if (tables.speedupItems[item] case (final kind, final minutes)
                when kind == own || (kind == _anySpeedup && general))
              item: (minutes, count),
        },
        excessSeconds: settings.number(IntSetting.speedExcessMinutes) * 60,
        maxItemMinutes: settings.number(IntSetting.speedMaxItemMinutes),
      );
      if (picks.isEmpty) continue;
      intents.add(
        Intent(
          key: 'speed:$type:$queue:${ends.millisecondsSinceEpoch}',
          why: QueueSlow(type, Duration(seconds: left)),
          action: SpeedupAction(type, queue, picks),
          oncePerSession: true,
          delay: wait,
        ),
      );
    }
    return intents;
  }

  static List<Intent> bagItems(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
  ) {
    final useVip = settings.flag(BoolSetting.useVip);
    final openChests = settings.flag(BoolSetting.openChests);
    final ids = (state.bag ?? const <int, int>{}).keys.toList()..sort();
    return [
      for (final id in ids)
        if ((state.bag![id] ?? 0) > 0)
          if (_bagWhy(tables, id, useVip, openChests) case final why?)
            Intent(
              key: 'use:$id:${state.bag![id]}',
              why: why,
              action: UseItemAction(
                id,
                state.bag![id]!.clamp(1, AutoPlanner.mostAtOnce),
              ),
            ),
    ];
  }

  static Why? _bagWhy(GameTables tables, int id, bool useVip, bool openChests) {
    final e = tables.itemEffects[id];
    if (e == null) return null;
    if (useVip && e.kind == AutoPlanner.kindVip) {
      return const BagItem(vip: true);
    }
    final chest =
        (e.kind == AutoPlanner.kindChestMaterial &&
            e.effect != AutoPlanner.pactEffect) ||
        (e.kind == AutoPlanner.kindChest &&
            e.effect != AutoPlanner.chestEffectUnclear);
    if (openChests && chest) return const BagItem(vip: false);
    return null;
  }
}

class WatchLineView {
  final int kind;
  final DateTime arrivesAt;

  const WatchLineView(this.kind, this.arrivesAt);
}
