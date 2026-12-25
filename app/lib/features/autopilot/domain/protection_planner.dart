import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/entities/world.dart';
import '../../settings/domain/entities/account_settings.dart';
import 'auto_planner.dart';
import 'entities/intent.dart';
import 'item_planner.dart';
import 'maintenance_shield.dart';

abstract final class ProtectionPlanner {
  static const threatKey = 'shield:threat';
  static const lastMinute = Duration(minutes: 1);

  static int? protectionMinutes(GameTables tables, int itemId, int effect) {
    final e = tables.itemEffects[itemId];
    if (e == null ||
        e.kind != AutoPlanner.kindProtection ||
        e.effect != effect) {
      return null;
    }
    return e.value;
  }

  static int? pickProtection(
    Map<int, int> bag,
    GameTables tables,
    int effect, {
    required bool longerFirst,
  }) {
    int? best;
    int? bestMinutes;
    for (final MapEntry(key: id, value: count) in bag.entries) {
      final minutes = protectionMinutes(tables, id, effect);
      if (count <= 0 || minutes == null) continue;
      final better =
          bestMinutes == null ||
          (longerFirst ? minutes > bestMinutes : minutes < bestMinutes);
      if (better) {
        best = id;
        bestMinutes = minutes;
      }
    }
    return best;
  }

  static int? pickShield(
    Map<int, int> bag,
    GameTables tables, {
    required int preferred,
    required bool longerFirst,
  }) {
    if (preferred != 0 && (bag[preferred] ?? 0) > 0) return preferred;
    final want = protectionMinutes(tables, preferred, AutoPlanner.effectShield);
    if (want != null) {
      final owned = [
        for (final MapEntry(key: id, value: count) in bag.entries)
          if (protectionMinutes(tables, id, AutoPlanner.effectShield)
              case final minutes?
              when count > 0 && minutes >= AutoPlanner.shortestStandInMinutes)
            (minutes, id, count),
      ]..sort((a, b) => a.$1.compareTo(b.$1));
      final below = owned.where((s) => s.$1 < want).lastOrNull;
      final above = owned.where((s) => s.$1 >= want).firstOrNull;
      if (below != null && above != null) {
        return below.$3 > above.$3 ? below.$2 : above.$2;
      }
      if (below ?? above case final near?) return near.$2;
    }
    return pickProtection(
      bag,
      tables,
      AutoPlanner.effectShield,
      longerFirst: longerFirst || preferred != 0,
    );
  }

  static Protection? shieldCover(
    AccountState state,
    GameTables tables,
    Protection? own,
  ) {
    Protection? cover;
    final log = state.shieldLog;
    if (log != null && log.isNotEmpty) {
      final newest = log.reduce((a, b) => b.begin.isAfter(a.begin) ? b : a);
      final minutes = protectionMinutes(
        tables,
        newest.itemId,
        AutoPlanner.effectShield,
      );
      if (newest.end == null && minutes != null) {
        cover = Protection(
          newest.begin,
          newest.begin.add(Duration(minutes: minutes)),
        );
      }
      final logged =
          own != null &&
          !newest.begin.isBefore(own.begin.subtract(AutoPlanner.logLag));
      if (logged) return cover;
    } else {
      cover = _fromBuffs(state, BuffKind.shield);
    }
    return _withOwn(cover, own);
  }

  static Protection? antiCover(AccountState state, Protection? own) =>
      _withOwn(_fromBuffs(state, BuffKind.antiScout), own);

  static Protection? _fromBuffs(AccountState state, BuffKind kind) {
    Protection? best;
    for (final buff in state.buffs) {
      if (buff.kind != kind) continue;
      if (best == null || buff.endsAt.isAfter(best.end)) {
        best = Protection(buff.endsAt, buff.endsAt);
      }
    }
    return best;
  }

  static Protection? _withOwn(Protection? cover, Protection? own) {
    if (own == null) return cover;
    if (cover == null ||
        own.begin.isAfter(cover.begin.add(AutoPlanner.logLag))) {
      return own;
    }
    return cover;
  }

  static List<WatchLineView> _shieldThreats(
    AccountState state,
    AccountSettings settings,
    DateTime now,
  ) => threats(state, now, {
    if (settings.flag(BoolSetting.shieldOnAttack)) AutoPlanner.lineAttack,
    if (settings.flag(BoolSetting.shieldOnScout)) AutoPlanner.lineScout,
    if (settings.flag(BoolSetting.shieldOnRally)) ...AutoPlanner.lineRally,
  });

  static bool _covers(
    Protection? cover,
    List<WatchLineView> threat,
    DateTime now,
  ) {
    if (cover == null || !cover.end.isAfter(now)) return false;
    return cover.end.difference(now) > lastMinute ||
        threat.every((l) => l.arrivesAt.isBefore(cover.end));
  }

  static bool exposed(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    DateTime now,
  ) {
    if (!state.map.watchKnown) return true;
    final threat = _shieldThreats(state, settings, now);
    return threat.isNotEmpty &&
        !_covers(shieldCover(state, tables, null), threat, now);
  }

  static List<Intent> shield(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    DateTime now,
    Protection? own,
    Duration Function(String, int) extra,
  ) {
    final cover = shieldCover(state, tables, own);
    final threat = _shieldThreats(state, settings, now);
    if (threat.isNotEmpty && (!state.buffsKnown || state.bag == null)) {
      return [
        Intent(
          key: threatKey,
          why: _nearest(threat, now),
          blocked: const CoverUnknown(),
          urgent: true,
        ),
      ];
    }
    final always = settings.flag(BoolSetting.alwaysShield);
    final why =
        _coverReason(
          state: state,
          name: 'shield',
          cover: cover,
          threat: threat,
          always: always,
          redeployMinutes: settings.number(IntSetting.shieldRedeployMinutes),
          randomMinutes: settings.number(IntSetting.shieldRandomMinutes),
          now: now,
          extra: extra,
        ) ??
        (always ? MaintenanceShield.gap(state, cover, now) : null);
    if (why == null) return const [];
    final insist = why is ThreatComing;
    final key = insist ? threatKey : 'shield';
    final attacked =
        insist && threat.any((l) => l.kind != AutoPlanner.lineScout);
    final prisoners = state.map.prison?.prisoners ?? 0;
    if (settings.flag(BoolSetting.noShieldWithPrisoner) &&
        prisoners > 0 &&
        !attacked) {
      return [Intent(key: key, why: why, blocked: HoldingPrisoners(prisoners))];
    }
    final bare = cover == null || !cover.end.isAfter(now);
    if (why is MaintenanceComing) {
      return MaintenanceShield.shield(state, settings, tables, why, cover, now);
    }
    final item = pickShield(
      state.bag ?? const {},
      tables,
      preferred: settings.number(IntSetting.preferredShield),
      longerFirst: settings.flag(BoolSetting.longerShield),
    );
    final buy = item != null
        ? null
        : buyShield(state, settings, tables) ??
              (attacked
                  ? buyShield(state, settings, tables, pressed: true)
                  : null);
    return [
      ItemPlanner.useItem(
        key,
        item,
        Cover.shield,
        why,
        threat.isNotEmpty || bare,
        buy: buy,
        insist: insist,
      ),
    ];
  }

  static BuyItemAction? buyShield(
    AccountState state,
    AccountSettings settings,
    GameTables tables, {
    bool pressed = false,
  }) {
    if (settings.flag(BoolSetting.coinShield)) {
      final buy = ItemPlanner.byCoins(
        state,
        settings,
        tables,
        AutoPlanner.coinShieldItem,
        pressed: pressed,
      );
      if (buy != null) return buy;
    }
    if (!settings.flag(BoolSetting.gemShield)) return null;
    for (final item in [
      settings.number(IntSetting.gemShieldItem),
      if (pressed) ..._soldShields(tables),
    ]) {
      final buy = ItemPlanner.byGems(
        state,
        settings,
        tables,
        item,
        pressed: pressed,
      );
      if (buy != null) return buy;
    }
    return null;
  }

  static List<int> _soldShields(GameTables tables) {
    int minutes(int item) =>
        protectionMinutes(tables, item, AutoPlanner.effectShield) ?? 0;
    return {
      for (final p in tables.storeItems)
        if (minutes(p.item) >= AutoPlanner.shortestStandInMinutes) p.item,
    }.toList()..sort((a, b) => minutes(a).compareTo(minutes(b)));
  }

  static List<Intent> antiScout(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    DateTime now,
    Protection? own,
    Duration Function(String, int) extra,
  ) {
    final threat = settings.flag(BoolSetting.antiOnScout)
        ? threats(state, now, {AutoPlanner.lineScout})
        : const <WatchLineView>[];
    final why = _coverReason(
      state: state,
      name: 'anti',
      cover: antiCover(state, own),
      threat: threat,
      always: settings.flag(BoolSetting.alwaysAnti),
      redeployMinutes: settings.number(IntSetting.antiRedeployMinutes),
      randomMinutes: 0,
      now: now,
      extra: extra,
    );
    if (why == null) return const [];
    final item = pickProtection(
      state.bag ?? const {},
      tables,
      AutoPlanner.effectAntiScout,
      longerFirst: settings.flag(BoolSetting.longerAnti),
    );
    return [
      ItemPlanner.useItem(
        'anti',
        item,
        Cover.antiScout,
        why,
        threat.isNotEmpty,
      ),
    ];
  }

  static Why? _coverReason({
    required AccountState state,
    required String name,
    required Protection? cover,
    required List<WatchLineView> threat,
    required bool always,
    required int redeployMinutes,
    required int randomMinutes,
    required DateTime now,
    required Duration Function(String, int) extra,
  }) {
    if (!state.buffsKnown || state.bag == null) return null;
    if (threat.isNotEmpty && !_covers(cover, threat, now)) {
      return _nearest(threat, now);
    }
    if (!always) return null;
    if (cover == null || !cover.end.isAfter(now)) {
      return const AlwaysOnMissing();
    }
    final left = cover.end.difference(now);
    final margin =
        Duration(minutes: redeployMinutes) +
        extra('$name:${cover.begin.millisecondsSinceEpoch}', randomMinutes);
    return left <= margin ? EndingSoon(left, redeployMinutes) : null;
  }

  static ThreatComing _nearest(List<WatchLineView> threat, DateTime now) {
    final nearest = threat.reduce(
      (a, b) => b.arrivesAt.isBefore(a.arrivesAt) ? b : a,
    );
    return ThreatComing(nearest.kind, nearest.arrivesAt.difference(now));
  }

  static List<WatchLineView> threats(
    AccountState state,
    DateTime now,
    Set<int> kinds,
  ) => [
    for (final line in incoming(state, now, kinds))
      if (line.slot == null) WatchLineView(line.kind, line.arrivesAt),
  ];

  static Iterable<WatchLine> incoming(
    AccountState state,
    DateTime now,
    Set<int> kinds,
  ) => state.map.watchLines.where(
    (l) => kinds.contains(l.kind) && !l.arrivesAt.isBefore(now),
  );

  static List<Intent> shelter(
    AccountState state,
    AccountSettings settings,
    DateTime now,
    bool byApp,
  ) {
    final mode = settings.shelterMode;
    final sheltered = state.army.sheltered;
    final soldiers = state.army.soldiers;
    if (mode == ShelterMode.never || sheltered == null || soldiers == null) {
      return const [];
    }
    final attack = threats(state, now, {
      AutoPlanner.lineAttack,
      ...AutoPlanner.lineRally,
    }).isNotEmpty;
    final want = mode == ShelterMode.always || attack;
    if (!want) {
      return [
        if (sheltered > 0 && byApp && settings.flag(BoolSetting.shelterRecall))
          const Intent(
            key: 'shelter:out:attack',
            why: AttackOver(),
            action: ShelterAction(null),
          ),
      ];
    }
    if (sheltered > 0 || state.map.lord.isAway(now)) return const [];
    final noSiege = settings.flag(BoolSetting.shelterNoSiege);
    final cell = [
      for (var tier = 1; tier <= 5; tier++)
        for (var kind = 0; kind < 4; kind++)
          if ((soldiers[(kind, tier)] ?? 0) > 0 &&
              !(noSiege && kind == AutoPlanner.siege))
            (kind, tier),
    ].firstOrNull;
    if (cell == null) return const [];
    final (kind, tier) = cell;
    return [
      Intent(
        key: 'shelter:in:${mode.name}',
        why: ShelterWanted(always: mode == ShelterMode.always),
        action: ShelterAction((tier - 1) * 4 + kind),
        urgent: attack,
      ),
    ];
  }
}
