import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/entities/hero_stages.dart';
import '../../settings/domain/entities/account_settings.dart';
import 'entities/intent.dart';
import 'hero_goals.dart';

abstract final class StagePlanner {
  static const noLimit = 255;
  static const _tenRuns = 10;

  static List<Intent> decide({
    required AccountState state,
    required AccountSettings settings,
    required GameTables tables,
    required DateTime now,
    Set<String> givenUp = const {},
  }) {
    final stages = state.heroStages;
    if (!settings.flag(BoolSetting.heroStages) || stages == null) {
      return const [];
    }
    final keep = settings.number(IntSetting.stageKeepStamina);
    final stamina = stages.staminaConfirmed(now) - keep;
    final limit = tables.vipEliteRuns[state.vipLevel] ?? noLimit;
    final open = [
      for (final s in tables.heroStages.values)
        if (s.starred &&
            stages.stars(s.mode, s.point) > 0 &&
            (s.mode != HeroStages.eliteMode ||
                limit == noLimit ||
                stages.runs(s.point) < limit) &&
            !givenUp.any((k) => k.startsWith('${_prefix(s)}:')))
          s,
    ]..sort(HeroGoals.bestFirst);
    Intent sweep(HeroStage s, Why why) => Intent(
      key:
          '${_prefix(s)}:${stages.stamina}:${stages.staminaAt.millisecondsSinceEpoch}',
      why: why,
      action: SweepStageAction(
        settings.flag(BoolSetting.stageSweep10) &&
                (keep == 0 || s.stamina * _tenRuns <= stamina)
            ? 2
            : 1,
        s.mode,
        s.point,
      ),
    );

    if (settings.flag(BoolSetting.stagePriority)) {
      for (final hero in settings.list(ListSetting.heroPriority)) {
        final pick = _forHero(hero, state, settings, tables, open);
        if (pick == null) continue;
        return pick.$1.stamina <= stamina
            ? [sweep(pick.$1, pick.$2)]
            : const [];
      }
    }
    if (!settings.flag(BoolSetting.stageSweep)) return const [];
    final mode = settings.number(IntSetting.stageMode);
    final chosen = [
      for (final s in open)
        if (s.stamina <= stamina && s.mode == mode) s,
    ]..sort((a, b) => a.point.compareTo(b.point));
    if (chosen.isEmpty) return const [];
    final last = stages.lastSwept;
    final next =
        chosen.where((s) => last == null || s.point > last.$2).firstOrNull ??
        chosen.first;
    return [sweep(next, const StageChosen())];
  }

  static String _prefix(HeroStage s) => 'stage:${s.mode}:${s.point}';

  static (HeroStage, Why)? _forHero(
    int heroId,
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    List<HeroStage> open,
  ) {
    final bag = state.bag;
    if (bag == null || open.isEmpty) return null;
    final owned = state.heroes?.where((h) => h.heroId == heroId).firstOrNull;
    final goal = HeroGoals.of(heroId, owned, settings, tables);
    (HeroStage, Why)? medal() {
      final item = tables.medalOf(heroId);
      final star = owned?.star ?? 0;
      if (item == null || star >= HeroGoals.medals.length) return null;
      if (owned != null && star >= goal.star) return null;
      final have = bag[item] ?? 0;
      if (have >= HeroGoals.medals[star]) return null;
      final stage = open.where((s) => s.medal == item).firstOrNull;
      return stage == null
          ? null
          : (stage, MedalsWanted(heroId, have, HeroGoals.medals[star]));
    }

    (HeroStage, Why)? trophy() {
      if (owned == null) return null;
      for (final (gear, count) in HeroGoals.missingGear(
        owned,
        goal.rank,
        tables,
      )) {
        final short = count - (bag[gear] ?? 0);
        if (short <= 0) continue;
        if (!HeroGoals.wearable(gear, state.lordLevel, tables)) continue;
        final leaf = HeroGoals.dropFor(gear, short, bag, tables, open);
        if (leaf != null) return (leaf.$2, TrophyWanted(heroId, gear, leaf.$1));
      }
      return null;
    }

    (HeroStage, Why)? exp() {
      if (owned == null || !settings.flag(BoolSetting.heroLevelUp)) return null;
      if (owned.level >= goal.level) return null;
      if (!HeroGoals.canLevel(owned, state.lordLevel)) return null;
      final pool = state.heroExpPool ?? 0;
      final need = HeroGoals.expToNext(owned, tables);
      if (pool >= need) return null;
      return (
        open.reduce((a, b) => b.exp * a.stamina > a.exp * b.stamina ? b : a),
        HeroLevelWanted(heroId, owned.level, goal.level, pool, need),
      );
    }

    final loot = settings.flag(BoolSetting.stageTrophiesFirst)
        ? trophy() ?? medal()
        : medal() ?? trophy();
    return loot ?? exp();
  }
}
