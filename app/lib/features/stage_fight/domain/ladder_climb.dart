import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/entities/account_state.dart';
import 'entities/fight.dart';
import 'fight_setup.dart';
import 'hero_ladder.dart';
import 'repositories/stage_fight_gateway.dart';
import 'stage_search.dart';

// A rated team; days null when out of reach
typedef PricedTeam = ({Lineup lineup, double? days});

class RungTry {
  final HeroStage stage;
  final int rung;
  final Lineup? best;
  final Lineup? passed;
  final double days;
  final Map<int, HeroForm> forms;
  final List<PricedTeam> teams;

  const RungTry(
    this.stage,
    this.rung,
    this.best,
    this.passed,
    this.days, {
    this.forms = const {},
    this.teams = const [],
  });
}

class LadderPick {
  final int rung;
  final int wins;
  final double days;
  final SearchGoal goal;
  final List<(int, HeroPart)> dropped;
  final List<HeroStage> through;

  const LadderPick({
    required this.rung,
    required this.wins,
    required this.days,
    required this.goal,
    required this.dropped,
    this.through = const [],
  });
}

sealed class LadderRoute {
  final HeroStage aim;

  const LadderRoute(this.aim);
}

final class FightAim extends LadderRoute {
  final LadderPick pick;

  const FightAim(super.aim, this.pick);
}

final class FightOnTheWay extends LadderRoute {
  final LadderPick aimPick;
  final HeroStage stage;
  final LadderPick pick;

  const FightOnTheWay(super.aim, this.aimPick, this.stage, this.pick);
}

final class LordShort extends LadderRoute {
  final HeroStage? other;

  const LordShort(super.aim, {this.other});
}

class LadderClimb {
  static const trimmed = 3;

  final StageFightGateway gateway;
  final GameTables tables;
  final bool Function(HeroStage stage, List<int> team, Map<int, HeroForm> f)
  lost;
  final void Function(RungTry tried) onRung;
  final Set<int> keepStars;
  final Map<String, List<List<int>>>? memory;

  const LadderClimb({
    required this.gateway,
    required this.tables,
    required this.lost,
    required this.onRung,
    this.keepStars = const {},
    this.memory,
  });

  Future<LadderRoute> route(HeroStage aim, AccountState state) async {
    final ahead = HeroLadder.ahead(state, tables, {aim.mode: aim.point});
    final far = await climb(aim, state, ahead: ahead);
    if (far == null) return LordShort(aim);
    if (far.through.isEmpty) return FightAim(aim, far);
    final next = far.through.first;
    final step = await climb(next, state);
    if (step != null) return FightOnTheWay(aim, far, next, step);
    final near = await climb(aim, state);
    return near == null ? LordShort(aim, other: next) : FightAim(aim, near);
  }

  Future<LadderPick?> climb(
    HeroStage stage,
    AccountState state, {
    List<HeroStage> ahead = const [],
  }) async {
    final (kind, id) = FightSetup.simStage(stage.mode, stage.point);
    final rungs = HeroLadder.rungs(
      state,
      tables,
      ahead: ahead,
      keepStars: keepStars,
    );
    final top = rungs.length - 1;
    final full = rungs[top];
    final now = HeroLadder.owned(state);
    Future<List<int>> winsAt(
      List<List<int>> teams,
      Map<int, HeroForm> forms, {
      bool quick = false,
      int? need,
    }) => gateway.winsOf(
      teams: [for (final t in teams) StageSearch.line(t, forms, tables)],
      kind: kind,
      id: id,
      quick: quick,
      need: need,
    );
    Map<int, HeroForm> formsOf(List<int> team, Map<int, HeroForm> forms) => {
      for (final h in team) h: forms[h]!,
    };
    LadderPrice? priceOf(List<int> team, Map<int, HeroForm> forms) =>
        HeroLadder.price(
          team,
          formsOf(team, forms),
          state,
          tables,
          ahead: ahead,
        );

    final candidates = await _candidates(
      stage,
      full,
      now.keys.toSet(),
      kind,
      id,
    );
    final quick = await winsAt(candidates, full, quick: true);
    final alive = [
      for (final (i, t) in candidates.indexed)
        if (quick[i] > 0) t,
    ];
    final atTop = await winsAt(alive, full, need: HeroLadder.winsNeededOfTen);
    final ranked = [for (final (i, t) in alive.indexed) (t, atTop[i])]
      ..sort((a, b) => b.$2.compareTo(a.$2));
    final passing = [
      for (final (t, w) in ranked)
        if (w >= HeroLadder.winsNeededOfTen &&
            !lost(stage, t, formsOf(t, full)))
          t,
    ];
    _report(stage, top, ranked, passing, full, priceOf);
    if (passing.isEmpty) return null;

    final options = <_Option>[];
    final placed = <String>{};
    for (var rung = 0; rung < top; rung++) {
      final forms = rungs[rung];
      final here = [
        for (final t in _without(passing, forms))
          if (!placed.contains(t.join(','))) t,
      ];
      final hope = await winsAt(here, forms, quick: true, need: 1);
      final likely = [
        for (final (i, t) in here.indexed)
          if (hope[i] > 0) t,
      ];
      final wins = likely.isEmpty
          ? const <int>[]
          : await winsAt(likely, forms, need: HeroLadder.winsNeededOfTen);
      final rated = [for (final (i, t) in likely.indexed) (t, wins[i])]
        ..sort((a, b) => b.$2.compareTo(a.$2));
      final ok = [
        for (final (t, w) in rated)
          if (w >= HeroLadder.winsNeededOfTen &&
              !lost(stage, t, formsOf(t, forms)))
            t,
      ];
      _report(stage, rung, rated, ok, forms, priceOf);
      for (final t in ok) {
        placed.add(t.join(','));
        if (priceOf(t, forms) case final price?) {
          options.add(_Option(rung, t, formsOf(t, forms), price));
        }
      }
      if (options.any((o) => o.price.days == 0)) break;
    }
    final free = options.any((o) => o.price.days == 0);
    final starts = free
        ? const <_Option>[]
        : ([
            ...options,
            for (final t in passing)
              if (priceOf(t, full) case final price?)
                _Option(top, t, formsOf(t, full), price),
          ]..sort((a, b) => a.price.days.compareTo(b.price.days)));
    final cuts = await Future.wait([
      for (final o in starts.take(trimmed))
        _trim(
          stage,
          o.team,
          o.forms,
          now,
          winsAt,
          (f) => priceOf(o.team, f)?.days ?? double.infinity,
        ),
    ]);
    for (final (i, o) in starts.take(trimmed).indexed) {
      final (kept, dropped) = cuts[i];
      if (priceOf(o.team, kept) case final price?) {
        options.add(_Option(o.rung, o.team, kept, price, dropped: dropped));
      }
    }
    if (options.isEmpty) return null;
    options.sort(
      (a, b) => a.price.days != b.price.days
          ? a.price.days.compareTo(b.price.days)
          : a.rung.compareTo(b.rung),
    );
    final pick = options.first;
    final wins = (await winsAt([pick.team], pick.forms)).single;
    return LadderPick(
      rung: pick.rung,
      wins: wins,
      days: pick.price.days,
      dropped: pick.dropped,
      through: pick.price.stagesToPassFirst,
      goal: SearchGoal(
        team: FightSetup.frontToBack(pick.team, tables),
        now: {for (final id in pick.team) id: ?now[id]},
        steps: pick.price.steps,
        forms: pick.forms,
      ),
    );
  }

  static List<List<int>> _without(
    List<List<int>> teams,
    Map<int, HeroForm> forms,
  ) {
    final seen = <String>{};
    return [
      for (final t in teams)
        if ([
              for (final h in t)
                if (forms.containsKey(h)) h,
            ]
            case final kept when kept.isNotEmpty && seen.add(kept.join(',')))
          kept,
    ];
  }

  Future<List<List<int>>> _candidates(
    HeroStage stage,
    Map<int, HeroForm> forms,
    Set<int> owned,
    int kind,
    int id,
  ) async {
    final pool = forms.keys.toList()..sort();
    final key = '${stage.mode}:${stage.point}:${pool.join(',')}';
    if (memory?[key] case final kept?) return kept;
    final found = await StageSearch.candidates(
      gateway: gateway,
      forms: forms,
      owned: owned,
      tables: tables,
      kind: kind,
      id: id,
      must: tables.guideTeams[(stage.mode, stage.point)] ?? const [],
    );
    memory?[key] = found;
    return found;
  }

  void _report(
    HeroStage stage,
    int rung,
    List<(List<int>, int)> rated,
    List<List<int>> passed,
    Map<int, HeroForm> forms,
    LadderPrice? Function(List<int>, Map<int, HeroForm>) priceOf,
  ) {
    Lineup lineup((List<int>, int) r) => Lineup(
      FightSetup.frontToBack(r.$1, tables),
      r.$2,
      HeroLadder.seeds,
      0,
      winsWithTimedUltras: true,
    );
    final best = rated.isEmpty ? null : lineup(rated.first);
    final first = passed.isEmpty
        ? null
        : rated.firstWhere((r) => r.$1 == passed.first);
    onRung(
      RungTry(
        stage,
        rung,
        best,
        first == null ? null : lineup(first),
        first == null ? 0 : priceOf(first.$1, forms)?.days ?? 0,
        forms: forms,
        teams: [
          for (final r in rated)
            (lineup: lineup(r), days: priceOf(r.$1, forms)?.days),
        ],
      ),
    );
  }

  Future<(Map<int, HeroForm>, List<(int, HeroPart)>)> _trim(
    HeroStage stage,
    List<int> team,
    Map<int, HeroForm> forms,
    Map<int, HeroForm> now,
    Future<List<int>> Function(
      List<List<int>> teams,
      Map<int, HeroForm> forms, {
      bool quick,
      int? need,
    })
    winsAt,
    double Function(Map<int, HeroForm> forms) daysOf,
  ) async {
    var kept = forms;
    final dropped = <(int, HeroPart)>[];
    for (var pass = 0; pass < 2; pass++) {
      final parts = [
        for (final hero in team)
          for (final part in HeroPart.values)
            if (HeroLadder.without(hero, part, kept, now, tables)
                case final less?)
              (hero, part, daysOf(kept) - daysOf(less)),
      ]..sort((a, b) => b.$3.compareTo(a.$3));
      var changed = false;
      for (final (hero, part, saved) in parts) {
        if (saved <= 0) break;
        final less = HeroLadder.without(hero, part, kept, now, tables);
        if (less == null || lost(stage, team, less)) continue;
        final hope = await winsAt([team], less, quick: true, need: 1);
        if (hope.single == 0) continue;
        final wins = await winsAt(
          [team],
          less,
          need: HeroLadder.winsNeededOfTen,
        );
        if (wins.single < HeroLadder.winsNeededOfTen) continue;
        kept = less;
        changed = true;
        dropped.add((hero, part));
      }
      if (!changed) break;
    }
    return (kept, dropped);
  }
}

class _Option {
  final int rung;
  final List<int> team;
  final Map<int, HeroForm> forms;
  final LadderPrice price;
  final List<(int, HeroPart)> dropped;

  const _Option(
    this.rung,
    this.team,
    this.forms,
    this.price, {
    this.dropped = const [],
  });
}
