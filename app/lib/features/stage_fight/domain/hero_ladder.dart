import 'dart:math';

import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/entities/hero.dart';
import '../../account_state/domain/entities/hero_stages.dart';
import '../../autopilot/domain/hero_goals.dart';
import 'campaign.dart';
import 'entities/fight.dart';
import 'stage_search.dart';

enum HeroPart { star, gear, level }

class LadderPrice {
  final double days;
  final List<SearchStep> steps;
  final List<HeroStage> stagesToPassFirst;

  const LadderPrice(this.days, this.steps, {this.stagesToPassFirst = const []});
}

typedef _Where = ({List<HeroStage> open, List<HeroStage> ahead});

abstract final class HeroLadder {
  static const seeds = 10;
  static const winsNeededOfTen = 3;
  static const staminaPerDay = 240;
  static const gearDropsPerFight = 0.27;
  static const medalRate = 0.35;
  static const noLimit = 255;
  static const maxEnemyLevelsOverLord = 9;
  static const _maxRecipeDepth = 3;

  static Map<int, HeroForm> owned(AccountState state) => {
    for (final h in state.heroes ?? const <OwnedHero>[])
      h.heroId: HeroForm.of(h),
  };

  static List<Map<int, HeroForm>> rungs(
    AccountState state,
    GameTables tables, {
    List<HeroStage> ahead = const [],
    Set<int> keepStars = const {},
  }) {
    final cap = HeroGoals.levelCap(state.lordLevel);
    final open = (open: _open(state, tables), ahead: ahead);
    final bag = {...?state.bag};
    final now = owned(state);
    final leveled = {
      for (final MapEntry(key: id, value: f) in now.entries)
        id: HeroForm(max(f.level, cap), f.rank, f.star, f.mask),
    };
    final geared = {
      for (final MapEntry(key: id, value: f) in leveled.entries)
        id: _geared(id, f, bag, open, tables),
    };
    final starred = {
      for (final MapEntry(key: id, value: f) in geared.entries)
        id:
            f.star < HeroGoals.maxStar &&
                !keepStars.contains(id) &&
                _medalCost(id, f.star, f.star + 1, bag, open, tables, {}) !=
                    null
            ? HeroForm(f.level, f.rank, f.star + 1, f.mask)
            : f,
    };
    final hired = {
      ...starred,
      for (final hero in {...tables.heroMedals.values})
        if (!now.containsKey(hero) &&
            _medalCost(hero, 0, 1, bag, open, tables, {}) != null)
          hero: _geared(
            hero,
            HeroForm(
              max(Campaign.hired.level, cap),
              Campaign.hired.rank,
              Campaign.hired.star,
              Campaign.hired.mask,
            ),
            bag,
            open,
            tables,
          ),
    };
    return [now, leveled, geared, starred, hired];
  }

  static LadderPrice? price(
    List<int> team,
    Map<int, HeroForm> forms,
    AccountState state,
    GameTables tables, {
    List<HeroStage> ahead = const [],
  }) {
    final now = owned(state);
    final exps = {
      for (final h in state.heroes ?? const <OwnedHero>[]) h.heroId: h.exp,
    };
    final open = (open: _open(state, tables), ahead: ahead);
    final bag = {...?state.bag};
    final fights = <HeroStage, double>{};
    final steps = <SearchStep>[];
    var pool = state.heroExpPool ?? 0;
    var stamina = 0.0;
    for (final id in team) {
      final want = forms[id];
      if (want == null) return null;
      final have = now[id];
      var form = have ?? Campaign.hired;
      if (have == null) {
        final cost = _medalCost(id, 0, 1, bag, open, tables, fights);
        if (cost == null) return null;
        stamina += cost;
        steps.add(SearchStep(id, UpgradeKind.hire, form, cost.round()));
      }
      if (want.level > form.level) {
        final exp = _exp(form.level, want.level, exps[id] ?? 0, tables);
        final fromPool = min(pool, exp);
        pool -= fromPool;
        final cost = _expCost(exp - fromPool, open.open, fights);
        if (cost == null) return null;
        stamina += cost;
        form = HeroForm(want.level, form.rank, form.star, form.mask);
        steps.add(SearchStep(id, UpgradeKind.level, form, cost.round()));
      }
      final pieces = newPieces(id, form, want, tables);
      if (pieces.isNotEmpty || want.rank > form.rank) {
        var cost = 0.0;
        for (final gear in pieces) {
          final one = _staminaFor(gear, 1, bag, open, tables, fights);
          if (one == null) return null;
          cost += one;
        }
        stamina += cost;
        form = HeroForm(form.level, want.rank, form.star, want.mask);
        steps.add(SearchStep(id, UpgradeKind.gear, form, cost.round()));
      }
      if (want.star > form.star) {
        final cost = _medalCost(
          id,
          form.star,
          want.star,
          bag,
          open,
          tables,
          fights,
        );
        if (cost == null) return null;
        stamina += cost;
        form = HeroForm(form.level, form.rank, want.star, form.mask);
        steps.add(SearchStep(id, UpgradeKind.star, form, cost.round()));
      }
    }
    final through = _path(fights.keys.toSet(), ahead);
    for (final stage in through) {
      stamina += stage.stamina;
    }
    final limit = tables.vipEliteRuns[state.vipLevel] ?? noLimit;
    var days = stamina / staminaPerDay;
    for (final MapEntry(key: stage, value: runs) in fights.entries) {
      if (stage.mode != HeroStages.eliteMode || limit == noLimit) continue;
      days = max(days, runs / limit);
    }
    return LadderPrice(days, steps, stagesToPassFirst: through);
  }

  static List<HeroStage> ahead(
    AccountState state,
    GameTables tables,
    Map<int, int> walls,
  ) {
    final stages = state.heroStages;
    if (stages == null) return const [];
    final cap = HeroGoals.levelCap(state.lordLevel);
    final wall = {...walls};
    final out = <HeroStage>[];
    for (final s in Campaign.inOrder(tables)) {
      final elite = s.mode == HeroStages.eliteMode;
      final reached = elite ? stages.eliteReached : stages.normalReached;
      if (s.point <= reached) continue;
      final own = wall[s.mode];
      final gate = wall[HeroStages.normalMode];
      if (own != null && s.point >= own) continue;
      if (elite &&
          gate != null &&
          Campaign.eliteNeedsNormal * s.point >= gate) {
        continue;
      }
      if (s.enemyLevel > cap + maxEnemyLevelsOverLord) {
        wall[s.mode] = s.point;
        continue;
      }
      out.add(s);
    }
    return out;
  }

  static List<HeroStage> _path(Set<HeroStage> used, List<HeroStage> ahead) {
    final targets = used.where(ahead.contains);
    bool before(HeroStage step, HeroStage target) => step.mode == target.mode
        ? step.point <= target.point
        : target.mode == HeroStages.eliteMode &&
              step.point <= Campaign.eliteNeedsNormal * target.point;
    return [
      for (final step in ahead)
        if (targets.any((t) => before(step, t))) step,
    ];
  }

  static Map<int, HeroForm>? without(
    int hero,
    HeroPart part,
    Map<int, HeroForm> forms,
    Map<int, HeroForm> now,
    GameTables tables,
  ) {
    final want = forms[hero];
    if (want == null) return null;
    final base = now[hero] ?? Campaign.hired;
    final HeroForm? less = switch (part) {
      HeroPart.star when want.star > base.star => HeroForm(
        want.level,
        want.rank,
        base.star,
        want.mask,
      ),
      HeroPart.gear when want.rank != base.rank || want.mask != base.mask =>
        HeroForm(want.level, base.rank, want.star, base.mask),
      HeroPart.level
          when want.level > base.level &&
              newPieces(
                hero,
                base,
                want,
                tables,
              ).every((g) => (tables.heroGearLevels[g] ?? 0) <= base.level) =>
        HeroForm(base.level, want.rank, want.star, want.mask),
      _ => null,
    };
    if (less == null) return null;
    return {...forms, hero: less};
  }

  static List<int> newPieces(
    int hero,
    HeroForm from,
    HeroForm to,
    GameTables tables,
  ) {
    final out = <int>[];
    for (var rank = from.rank; rank <= to.rank; rank++) {
      final slots = tables.heroGear[(hero, rank)] ?? const <int>[];
      final worn = rank == from.rank ? from.mask : 0;
      final needed = rank == to.rank ? to.mask : HeroForm.fullGear;
      for (var i = 0; i < slots.length; i++) {
        if (slots[i] == 0 || worn >> i & 1 == 1 || needed >> i & 1 == 0) {
          continue;
        }
        out.add(slots[i]);
      }
    }
    return out;
  }

  static bool canStar(
    int hero,
    int star,
    AccountState state,
    GameTables tables,
  ) =>
      star < HeroGoals.maxStar &&
      _medalCost(
            hero,
            star,
            star + 1,
            {...?state.bag},
            (open: _open(state, tables), ahead: const []),
            tables,
            {},
          ) !=
          null;

  static List<HeroStage> _open(AccountState state, GameTables tables) {
    final stages = state.heroStages;
    return stages == null ? const [] : HeroGoals.passed(stages, tables);
  }

  static HeroForm _geared(
    int hero,
    HeroForm form,
    Map<int, int> bag,
    _Where open,
    GameTables tables,
  ) {
    var rank = form.rank;
    var mask = form.mask;
    while (true) {
      final slots = tables.heroGear[(hero, rank)];
      if (slots == null) break;
      for (var i = 0; i < slots.length; i++) {
        if (mask >> i & 1 == 1) continue;
        final gear = slots[i];
        final wearable = (tables.heroGearLevels[gear] ?? 0) <= form.level;
        if (gear == 0 ||
            wearable && _staminaFor(gear, 1, bag, open, tables, {}) != null) {
          mask |= 1 << i;
        }
      }
      if (mask != HeroForm.fullGear ||
          rank >= HeroGoals.topRank ||
          !tables.heroGear.containsKey((hero, rank + 1))) {
        break;
      }
      rank++;
      mask = 0;
    }
    return HeroForm(form.level, rank, form.star, mask);
  }

  static double? _staminaFor(
    int item,
    int count,
    Map<int, int> bag,
    _Where open,
    GameTables tables,
    Map<HeroStage, double> fights,
  ) {
    final trialBag = {...bag};
    final trialFights = {...fights};
    final cost = _cost(item, count, trialBag, open, tables, trialFights, 0);
    if (cost == null) return null;
    bag
      ..clear()
      ..addAll(trialBag);
    fights
      ..clear()
      ..addAll(trialFights);
    return cost;
  }

  static double? _cost(
    int item,
    int count,
    Map<int, int> bag,
    _Where open,
    GameTables tables,
    Map<HeroStage, double> fights,
    int depth,
  ) {
    final have = min(bag[item] ?? 0, count);
    if (have > 0) bag[item] = bag[item]! - have;
    final short = count - have;
    if (short == 0) return 0;
    bool drops(HeroStage s) => s.starred && s.items.contains(item);
    final passed = open.open.where(drops).firstOrNull;
    if (passed != null) return _farm(passed, short / gearDropsPerFight, fights);
    final recipe = tables.gearRecipes[item];
    if (recipe != null && recipe.isNotEmpty && depth < _maxRecipeDepth) {
      final trialBag = {...bag};
      final trialFights = {...fights};
      double? total = 0;
      for (final (part, each) in recipe) {
        final cost = _cost(
          part,
          each * short,
          trialBag,
          open,
          tables,
          trialFights,
          depth + 1,
        );
        if (cost == null) {
          total = null;
          break;
        }
        total = total! + cost;
      }
      if (total != null) {
        bag
          ..clear()
          ..addAll(trialBag);
        fights
          ..clear()
          ..addAll(trialFights);
        return total;
      }
    }
    final later = open.ahead.where(drops).firstOrNull;
    if (later == null) return null;
    return _farm(later, short / gearDropsPerFight, fights);
  }

  static double _farm(
    HeroStage stage,
    double runs,
    Map<HeroStage, double> fights,
  ) {
    fights[stage] = (fights[stage] ?? 0) + runs;
    return runs * stage.stamina;
  }

  static double? _medalCost(
    int hero,
    int from,
    int to,
    Map<int, int> bag,
    _Where open,
    GameTables tables,
    Map<HeroStage, double> fights,
  ) {
    final medal = tables.medalOf(hero);
    if (medal == null) return null;
    var need = 0;
    for (var s = from; s < to; s++) {
      need += HeroGoals.medals[s];
    }
    final have = min(bag[medal] ?? 0, need);
    final short = need - have;
    bool drops(HeroStage s) => s.medal == medal;
    final stage =
        open.open.where(drops).firstOrNull ??
        open.ahead.where(drops).firstOrNull;
    if (short > 0 && stage == null) return null;
    bag[medal] = (bag[medal] ?? 0) - have;
    if (short == 0) return 0;
    return _farm(stage!, short / medalRate, fights);
  }

  static int _exp(int from, int to, int has, GameTables tables) {
    var exp = -has;
    for (var level = from; level < to; level++) {
      exp += tables.heroLevels[level] ?? 0;
    }
    return max(0, exp);
  }

  static double? _expCost(
    int exp,
    List<HeroStage> open,
    Map<HeroStage, double> fights,
  ) {
    if (exp == 0) return 0;
    final paying = open.where((s) => s.exp > 0 && s.stamina > 0);
    if (paying.isEmpty) return null;
    final best = paying.reduce(
      (a, b) => b.exp * a.stamina > a.exp * b.stamina ? b : a,
    );
    final runs = exp / best.exp;
    fights[best] = (fights[best] ?? 0) + runs;
    return runs * best.stamina;
  }
}
