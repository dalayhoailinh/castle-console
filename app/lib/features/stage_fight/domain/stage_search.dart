import '../../../core/tables/game_tables.dart';
import 'entities/fight.dart';
import 'fight_setup.dart';
import 'repositories/stage_fight_gateway.dart';

typedef FightRun = FightResult Function(TeamLine team, int seed, int gap);

typedef TeamLine = List<(int, HeroForm)>;

enum UpgradeKind { gear, star, level, hire }

class SearchStep {
  final int hero;
  final UpgradeKind kind;
  final HeroForm form;
  final int cost;

  const SearchStep(this.hero, this.kind, this.form, this.cost);
}

class Lineup {
  final List<int> team;
  final int wins;
  final int seeds;
  final int score;
  final bool winsWithTimedUltras;
  final List<Lineup> rivals;

  const Lineup(
    this.team,
    this.wins,
    this.seeds,
    this.score, {
    this.winsWithTimedUltras = false,
    this.rivals = const [],
  });
}

class SearchGoal {
  final List<int> team;
  final Map<int, HeroForm> now;
  final List<SearchStep> steps;
  final Map<int, HeroForm> forms;

  const SearchGoal({
    required this.team,
    required this.now,
    required this.steps,
    required this.forms,
  });

  int get cost => steps.fold(0, (sum, s) => sum + s.cost);
}

abstract final class StageSearch {
  static const teamSize = 5;
  static const firstKeep = 400;
  static const keep = 30;
  static const ownedKeep = 10;
  static const secondSeeds = 2;
  static const _gaps = 9;

  static (int, int) seedOf(int i) => (37 + i * 131 % 997, 1 + i % _gaps);

  static int timedWins(
    TeamLine heroes,
    int seeds,
    FightRun fight,
    FightRun solve, {
    int? need,
    int from = 0,
  }) {
    var wins = 0;
    for (var i = 0; i < seeds; i++) {
      final (seed, gap) = seedOf(from + i);
      if (fight(heroes, seed, gap).isWin || solve(heroes, seed, gap).isWin) {
        wins++;
      }
      if (need != null && (wins >= need || wins + seeds - 1 - i < need)) break;
    }
    return wins;
  }

  static List<List<int>> allTeams(List<int> pool) {
    if (pool.length <= teamSize) return [pool];
    final teams = <List<int>>[];
    void pick(int from, List<int> team) {
      if (team.length == teamSize) {
        teams.add(team);
        return;
      }
      for (var i = from; i <= pool.length - teamSize + team.length; i++) {
        pick(i + 1, [...team, pool[i]]);
      }
    }

    pick(0, const []);
    return teams;
  }

  static TeamLine line(
    List<int> team,
    Map<int, HeroForm> forms,
    GameTables tables,
  ) => [for (final h in FightSetup.frontToBack(team, tables)) (h, forms[h]!)];

  static Future<List<List<int>>> candidates({
    required StageFightGateway gateway,
    required Map<int, HeroForm> forms,
    required GameTables tables,
    required int kind,
    required int id,
    Set<int> owned = const {},
    List<List<int>> must = const [],
  }) async {
    final pool = forms.keys.toList()..sort();
    bool ownedOnly(List<int> t) => t.every(owned.contains);
    List<List<int>> top(
      List<List<int>> teams,
      int Function(int a, int b) order,
      int count,
    ) {
      final sorted = [
        for (final i in [for (var i = 0; i < teams.length; i++) i]..sort(order))
          teams[i],
      ];
      return {
        ...sorted.take(count),
        ...sorted.where(ownedOnly).take(ownedKeep),
      }.toList();
    }

    List<TeamLine> lines(List<List<int>> teams) => [
      for (final t in teams) line(t, forms, tables),
    ];
    final all = allTeams(pool);
    final scores = await gateway.scores(
      teams: lines(all),
      kind: kind,
      id: id,
      from: 0,
      seeds: 1,
    );
    final scoreOf = {for (final (i, t) in all.indexed) t: scores[i]};
    final first = top(all, (a, b) => scores[b].compareTo(scores[a]), firstKeep);
    final wins = await gateway.winsOf(
      teams: lines(first),
      kind: kind,
      id: id,
      quick: true,
      seeds: secondSeeds,
    );
    final kept = top(
      first,
      (a, b) => wins[b] != wins[a]
          ? wins[b].compareTo(wins[a])
          : scoreOf[first[b]]!.compareTo(scoreOf[first[a]]!),
      keep,
    );
    String key(List<int> t) => ([...t]..sort()).join(',');
    final seen = {for (final t in kept) key(t)};
    return [
      ...kept,
      for (final t in must)
        if (t.every(forms.containsKey) && seen.add(key(t))) t,
    ];
  }
}
