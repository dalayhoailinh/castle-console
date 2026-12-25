import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/entities/arena.dart';
import '../../account_state/domain/entities/hero.dart';
import '../../settings/domain/entities/account_settings.dart';
import 'entities/intent.dart';

abstract final class ArenaPlanner {
  static const teamSize = 5;
  static const hopelessStrengthGap = 50;
  static const lookAgain = Duration(hours: 2);
  static const anyTargetWindow = Duration(hours: 2);

  static List<Intent> decide({
    required AccountState state,
    required AccountSettings settings,
    required GameTables tables,
    required DateTime now,
    Set<String> givenUp = const {},
  }) {
    final arena = state.arena;
    final heroes = state.heroes;
    if (arena == null || heroes == null || heroes.isEmpty) return const [];
    final team = lineUp(
      bestTeam(heroes, (id) => fitsTopic(tables, arena, id)),
      tables,
    );
    final fights =
        settings.flag(BoolSetting.arenaFight) &&
        arena.foughtToday < ArenaState.fightsPerDay;
    final defends = settings.flag(BoolSetting.arenaDefense);
    final gems = settings.flag(BoolSetting.arenaGems) && arena.prizeGems > 0;
    // the game opens the list before fights or team changes
    if ((fights || defends) && !arena.opened) {
      return [
        const Intent(
          key: 'arena:open',
          why: ArenaNotOpened(),
          action: ArenaRefreshAction(),
          sentInDryRun: true,
        ),
        if (gems) _gems(arena),
      ];
    }
    return [
      if (defends) ?_defense(arena, team),
      if (gems) _gems(arena),
      if (fights) ?_fight(arena, team, givenUp, now, state.heroGacha?.resetAt),
    ];
  }

  static Intent _gems(ArenaState arena) => Intent(
    key: 'arena:gems:${arena.prizeGems}',
    why: ArenaGemsWaiting(arena.prizeGems),
    action: const ArenaPrizeAction(),
  );

  static bool fitsTopic(GameTables tables, ArenaState arena, int hero) {
    final mask = tables.arenaTopicBits[hero] ?? 0;
    return arena.topics.any((t) => t > 0 && mask >> (t - 1) & 1 == 1);
  }

  static List<OwnedHero> bestTeam(
    List<OwnedHero> heroes,
    bool Function(int hero) fits,
  ) {
    int order(OwnedHero a, OwnedHero b) {
      final byTopic = (fits(b.heroId) ? 1 : 0) - (fits(a.heroId) ? 1 : 0);
      if (byTopic != 0) return byTopic;
      final byStar = b.star.compareTo(a.star);
      if (byStar != 0) return byStar;
      final byRank = b.enhance.compareTo(a.enhance);
      if (byRank != 0) return byRank;
      final byLevel = b.level.compareTo(a.level);
      return byLevel != 0 ? byLevel : a.heroId.compareTo(b.heroId);
    }

    return ([...heroes]..sort(order)).take(teamSize).toList();
  }

  // Front to back, the only order the game takes
  static List<OwnedHero> lineUp(List<OwnedHero> team, GameTables tables) {
    int pos(OwnedHero h) => tables.heroPositions[h.heroId] ?? 0;
    return [...team]..sort((a, b) {
      final byPos = pos(a).compareTo(pos(b));
      return byPos != 0 ? byPos : a.heroId.compareTo(b.heroId);
    });
  }

  // An estimate: the game sums fight scores
  static int strength(int level, int rank, int star) =>
      level + 5 * rank + 10 * star;

  static int ownStrength(List<OwnedHero> team) =>
      [for (final h in team) strength(h.level, h.enhance, h.star)]
          .fold(0, (a, b) => a + b);

  static int targetStrength(ArenaTarget t) =>
      [for (final h in t.heroes) strength(h.level, h.rank, h.star)]
          .fold(0, (a, b) => a + b);

  static Duration _untilReset(DateTime resetAt, DateTime now) {
    const day = Duration.secondsPerDay;
    return Duration(seconds: resetAt.difference(now).inSeconds % day);
  }

  static Intent? _defense(ArenaState arena, List<OwnedHero> team) {
    final ids = [for (final h in team) h.heroId];
    final now = arena.defense.where((id) => id != 0).toSet();
    if (ids.isEmpty || (now.length == ids.length && now.containsAll(ids))) {
      return null;
    }
    return Intent(
      key: 'arena:defense:${ids.join(',')}',
      why: const ArenaDefenseOutdated(),
      action: ArenaDefenseAction(ids),
    );
  }

  static Intent? _fight(
    ArenaState arena,
    List<OwnedHero> team,
    Set<String> givenUp,
    DateTime now,
    DateTime? resetAt,
  ) {
    final ours = ownStrength(team);
    final indexed = [...arena.targets.indexed];
    final weaker = [
      for (final (i, t) in indexed)
        if (targetStrength(t) <= ours) (i, t),
    ]..sort((a, b) => a.$2.place.compareTo(b.$2.place));
    final refresh = 'arena:refresh:${arena.foughtToday}';
    if ((weaker.isEmpty || arena.lostLastFight) &&
        !arena.refreshed &&
        !givenUp.contains(refresh)) {
      return Intent(
        key: refresh,
        why: arena.lostLastFight
            ? const ArenaLostLast()
            : ArenaTargetsStronger(ours),
        action: const ArenaRefreshAction(),
      );
    }
    final weakest = [...indexed]
      ..sort((a, b) => targetStrength(a.$2).compareTo(targetStrength(b.$2)));
    final pick = weaker.firstOrNull ?? weakest.firstOrNull;
    if (pick == null) return null;
    final (slot, target) = pick;
    final waits =
        resetAt != null && _untilReset(resetAt, now) > anyTargetWindow;
    if (waits && targetStrength(target) - ours >= hopelessStrengthGap) {
      final period = now.millisecondsSinceEpoch ~/ lookAgain.inMilliseconds;
      return Intent(
        key: '$refresh:$period',
        why: ArenaTargetsStronger(ours),
        action: const ArenaRefreshAction(),
        oncePerSession: true,
      );
    }
    final key = 'arena:fight:${arena.foughtToday}:${target.place}';
    if (givenUp.contains(key)) return null;
    return Intent(
      key: key,
      why: ArenaFightReady(arena.foughtToday, ours, targetStrength(target)),
      action: ArenaFightAction(
        slot: slot,
        place: target.place,
        name: target.name,
        heroes: [for (final h in team) h.heroId],
      ),
    );
  }
}
