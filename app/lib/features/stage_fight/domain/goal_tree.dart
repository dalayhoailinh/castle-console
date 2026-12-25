import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/entities/hero_stages.dart';
import '../../autopilot/domain/hero_goals.dart';
import 'campaign.dart';
import 'stage_search.dart';

enum GoalKind { fight, sweep, stuck }

class GoalNeed {
  final int item;
  final int count;
  final List<int> heroes;

  const GoalNeed(this.item, this.count, this.heroes);
}

class GoalNode {
  final GoalKind kind;
  final HeroStage? stage;
  final HeroStage? from;
  final int stagesToPassFirst;
  final List<GoalNeed> needs;
  final SearchGoal? plan;
  final List<GoalNode> children;
  final bool active;
  final bool fought;
  final List<(int, int)> foldedStages;
  final List<((int, int), (int, int))> links;
  final List<int> best;

  const GoalNode({
    required this.kind,
    this.stage,
    this.from,
    this.stagesToPassFirst = 0,
    this.needs = const [],
    this.plan,
    this.children = const [],
    this.active = false,
    this.fought = false,
    this.foldedStages = const [],
    this.links = const [],
    this.best = const [],
  });

  GoalNode withBest(List<int> team) => GoalNode(
    kind: kind,
    stage: stage,
    from: from,
    stagesToPassFirst: stagesToPassFirst,
    needs: needs,
    plan: plan,
    children: children,
    active: active,
    fought: fought,
    foldedStages: foldedStages,
    links: links,
    best: team,
  );

  int get size => 1 + children.fold(0, (sum, c) => sum + c.size);
}

abstract final class GoalTree {
  static const sliceMs = 6;

  static Future<GoalNode> build({
    required HeroStage aim,
    required AccountState state,
    required GameTables tables,
    HeroStage? fought,
    Map<(int, int), SearchGoal> chosen = const {},
  }) async {
    final breathe = breather();
    final stages = state.heroStages;
    final seen = <(int, int)>{};
    final sweeps = <HeroStage?, List<GoalNeed>>{};
    final links = <((int, int), (int, int))>{};
    (int, int) keyOf(HeroStage? s) => s == null ? (0, 0) : (s.mode, s.point);
    final open = stages == null
        ? const <HeroStage>[]
        : HeroGoals.passed(stages, tables);
    final order = Campaign.inOrder(tables);
    final done = open.toSet();

    bool passed(HeroStage s) => done.contains(s);

    late Future<GoalNode?> Function(HeroStage, List<GoalNeed>, (int, int)?)
    fight;

    GoalNode? sweep(HeroStage? stage, Map<int, GoalNeed> at, (int, int) by) {
      final had = sweeps[stage];
      if (had != null) {
        links.add((by, keyOf(stage)));
        for (final need in at.values) {
          final i = had.indexWhere((n) => n.item == need.item);
          if (i < 0) {
            had.add(need);
          } else {
            had[i] = GoalNeed(need.item, had[i].count + need.count, [
              ...had[i].heroes,
              for (final h in need.heroes)
                if (!had[i].heroes.contains(h)) h,
            ]);
          }
        }
        return null;
      }
      final needs = sweeps[stage] = [...at.values];
      return GoalNode(
        kind: stage == null ? GoalKind.stuck : GoalKind.sweep,
        stage: stage,
        needs: needs,
      );
    }

    Future<List<GoalNode>> needsOf(SearchGoal plan, (int, int) by) async {
      final bag = {...?state.bag};
      final byStage = <HeroStage?, Map<int, GoalNeed>>{};
      for (final (hero, item, count) in Campaign.needs(plan, state, tables)) {
        await breathe();
        if (HeroGoals.dropFor(item, 1, bag, tables, open) == null &&
            HeroGoals.craftable(item, count, bag, tables)) {
          continue;
        }
        final medal = tables.heroMedals.containsKey(item);
        final stage = medal
            ? open.where((s) => s.medal == item).firstOrNull ??
                  order.where((s) => s.medal == item).firstOrNull
            : HeroGoals.dropFor(item, 1, bag, tables, open)?.$2 ??
                  Campaign.dropStage(item, state, tables);
        final at = byStage[stage] ??= {};
        final had = at[item];
        at[item] = GoalNeed(item, (had?.count ?? 0) + count, [
          ...?had?.heroes,
          if (!(had?.heroes.contains(hero) ?? false)) hero,
        ]);
      }
      final farm = [
        for (final MapEntry(key: stage, value: at) in byStage.entries)
          if (stage == null || passed(stage)) ?sweep(stage, at, by),
      ]..sort((a, b) => b.needs.length.compareTo(a.needs.length));
      return [
        for (final MapEntry(key: stage, value: at) in byStage.entries)
          if (stage != null && !passed(stage))
            ?await fight(stage, [...at.values], by),
        ...farm,
      ];
    }

    List<HeroStage> before(HeroStage stage) {
      if (stages == null) return const [];
      final reached = stage.mode == HeroStages.eliteMode
          ? stages.eliteReached
          : stages.normalReached;
      return [
        if (stage.mode == HeroStages.eliteMode)
          for (
            var p = stages.normalReached + 1;
            p <= stage.point * Campaign.eliteNeedsNormal;
            p++
          )
            ?tables.heroStages[(HeroStages.normalMode, p)],
        for (var p = reached + 1; p < stage.point; p++)
          ?tables.heroStages[(stage.mode, p)],
      ];
    }

    fight = (stage, needs, by) async {
      final key = (stage.mode, stage.point);
      if (!seen.add(key)) {
        if (by != null) links.add((by, key));
        return null;
      }
      final lead = fought != null && key == (fought.mode, fought.point);
      await breathe();
      final plan = chosen[key];
      final way = before(stage);
      for (final s in way.skip(1)) {
        seen.add((s.mode, s.point));
      }
      final kids = [
        if (way.isNotEmpty) ?await fight(way.first, const [], null),
        if (plan != null) ...await needsOf(plan, key),
      ];
      return GoalNode(
        kind: GoalKind.fight,
        stage: stage,
        from: way.firstOrNull,
        stagesToPassFirst: way.length,
        needs: needs,
        plan: plan,
        children: kids,
        active: lead || kids.any((k) => k.active),
        fought: lead,
        foldedStages: [for (final s in way.skip(1)) keyOf(s)],
      );
    };

    final root = (await fight(aim, const [], null))!;
    return GoalNode(
      kind: root.kind,
      stage: root.stage,
      from: root.from,
      stagesToPassFirst: root.stagesToPassFirst,
      needs: root.needs,
      plan: root.plan,
      children: root.children,
      active: root.active,
      fought: root.fought,
      foldedStages: root.foldedStages,
      links: [...links],
    );
  }

  static Future<void> Function() breather() {
    final clock = Stopwatch()..start();
    return () async {
      if (clock.elapsedMilliseconds < sliceMs) return;
      await Future<void>.delayed(Duration.zero);
      clock.reset();
    };
  }

  static List<String> changes(int hero, SearchGoal plan) {
    final want = plan.forms[hero];
    if (want == null) return const [];
    final have = plan.now[hero];
    if (have == null) {
      return [
        'chưa có: thuê',
        'cấp ${want.level}, bậc ${want.rank}, ${want.star} sao',
      ];
    }
    return [
      if (want.level > have.level) 'cấp ${have.level} → ${want.level}',
      if (want.rank > have.rank || want.mask & ~have.mask != 0)
        'bậc ${have.rank} → ${want.rank} '
            '(${_pieces(want.mask)} / 6 món)',
      if (want.star > have.star) 'sao ${have.star} → ${want.star}',
    ];
  }

  static int _pieces(int mask) =>
      [for (var i = 0; i < 6; i++) mask >> i & 1].reduce((a, b) => a + b);
}
