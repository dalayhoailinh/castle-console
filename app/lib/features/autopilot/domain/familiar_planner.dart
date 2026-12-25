import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/entities/hero.dart';
import '../../account_state/domain/entities/world.dart';
import '../../account_state/domain/pact_cap.dart';
import '../../settings/domain/entities/account_settings.dart';
import 'auto_planner.dart';
import 'build_planner.dart';

import 'dart:math';

import 'entities/intent.dart';

abstract final class FamiliarPlanner {
  static const _mostHeroes = 255;
  static const familiarStageCaps = [20, 50, 60]; // level cap by stage

  static List<Intent> familiarPromote(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    Set<String> givenUp,
  ) {
    final chosen = settings.list(ListSetting.promoteFamiliars);
    final owned = state.familiars.list;
    final bag = state.bag;
    if (chosen.isEmpty ||
        owned == null ||
        bag == null ||
        !state.familiars.promotionKnown ||
        state.familiars.promotion != null) {
      return const [];
    }
    for (final f in owned) {
      if (!chosen.contains(f.id)) continue;
      final key = 'familiar:promote:${f.id}:${f.stage}';
      final level = f.stage < 2 ? familiarStageCaps[f.stage] : null;
      final (rarity, soul) = tables.familiarSouls[f.id] ?? (0, 0);
      final need = tables.familiarStones[rarity]?.elementAtOrNull(f.stage);
      if (level == null ||
          f.level < level ||
          need == null ||
          soul == 0 ||
          givenUp.contains(key)) {
        continue;
      }
      final have = bag[soul] ?? 0;
      if (have < need) continue;
      return [
        Intent(
          key: key,
          why: FamiliarPromoteReady(have, need),
          action: FamiliarPromoteAction(f.id),
        ),
      ];
    }
    return const [];
  }

  static List<Intent> familiarSkills(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    DateTime now,
  ) {
    final chosen = settings.list(ListSetting.familiarSkills);
    final owned = state.familiars.list;
    final cooldowns = state.familiars.cooldowns;
    final zone = state.castleZone;
    final point = state.castlePoint;
    if (chosen.isEmpty ||
        owned == null ||
        cooldowns == null ||
        zone == null ||
        point == null) {
      return const [];
    }
    return [
      for (final f in owned)
        if (chosen.contains(f.id))
          for (final (i, skill)
              in (tables.familiarSkills[f.id] ?? const <int>[]).indexed)
            if (f.skillLevels.elementAtOrNull(i) case final level?
                when level > 0 &&
                    i <= f.stage &&
                    (tables.petSkills[skill]?.onOwnCastle ?? false) &&
                    !(cooldowns[skill]?.isAfter(now) ?? false) &&
                    _skillUsable(state, tables, skill, now))
              Intent(
                key:
                    'familiar:skill:$skill:${cooldowns[skill]?.millisecondsSinceEpoch ?? 0}',
                why: const SkillReady(),
                action: FamiliarSkillAction(zone, point, f.id, skill),
              ),
    ];
  }

  // the game's own checks the app can see
  static bool _skillUsable(
    AccountState state,
    GameTables tables,
    int skill,
    DateTime now,
  ) {
    int castleLevel() =>
        [
          for (final b in state.buildings ?? const <Building>[])
            if (b.buildId == AutoPlanner.castle) b.level,
        ].firstOrNull ??
        0;
    final wall = state.army.wall;
    return switch (tables.petSkills[skill]?.kind) {
      PetSkill.cargoShip => castleLevel() > 12,
      PetSkill.arena => castleLevel() >= 10,
      PetSkill.helpBar =>
        skill == AutoPlanner.overtimeSkill
            ? state.buildQueues.any((q) => q.isBusy && q.endsAt.isAfter(now))
            : state.research?.isBusy ?? false,
      PetSkill.transmute => state.familiars.craft?.endsAt.isAfter(now) ?? false,
      PetSkill.wallRepair => wall != null && wall.now < wall.max,
      PetSkill.gatherFinish =>
        state.map.marches?.any((m) => m.kind == March.gathering) ?? false,
      PetSkill.festTime => state.quests.fest?.current != null,
      _ => true,
    };
  }

  static List<Intent> familiarTraining(
    AccountState state,
    AccountSettings settings,
    DateTime now,
    Set<String> givenUp,
  ) {
    final chosen = settings.list(ListSetting.trainFamiliars);
    final owned = state.familiars.list;
    if (chosen.isEmpty || owned == null) return const [];
    final training = state.familiars.training;
    if (training != null) {
      if (training.endsAt.isAfter(now)) return const [];
      return [
        Intent(
          key:
              'familiar:done:${training.familiar}:${training.begin.millisecondsSinceEpoch}',
          why: const FamiliarTrainingOver(),
          action: FamiliarDoneAction(training.familiar),
        ),
      ];
    }
    final heroes = [
      for (final h in state.heroes ?? const <OwnedHero>[]) h.heroId,
    ]..sort();
    if (heroes.isEmpty || heroes.length > _mostHeroes) return const [];
    final ids = {
      for (final f in owned)
        if (f.level < (familiarStageCaps.elementAtOrNull(f.stage) ?? 0)) f.id,
    };
    final pick = chosen
        .where(
          (id) => ids.contains(id) && !givenUp.contains('familiar:train:$id'),
        )
        .firstOrNull;
    if (pick == null) return const [];
    return [
      Intent(
        key: 'familiar:train:$pick',
        why: const FamiliarIdle(),
        action: FamiliarTrainAction(0, pick, heroes),
      ),
    ];
  }

  static List<Intent> mergePacts(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    Set<String> givenUp,
  ) {
    final f = state.familiars;
    if (!settings.flag(BoolSetting.mergePacts) || !f.craftKnown) {
      return const [];
    }
    final cap = PactCap.of(state, tables);
    if (f.craft != null || state.bag == null || cap == null) return const [];
    final stopAt = settings.number(IntSetting.pactStopAt);
    (PactRecipe, int, List<(int, int)>)? best;
    for (final MapEntry(key: item, value: flag)
        in AutoPlanner.mergeFlags.entries) {
      final recipe = tables.pactRecipes[item];
      if (!settings.flag(flag) || recipe == null) continue;
      if (recipe.research != 0 &&
          (state.research?.levels[recipe.research] ?? 0) < 1) {
        continue;
      }
      final have = state.bag![item] ?? 0;
      final want = stopAt > 0 ? min(cap, stopAt - have) : cap;
      final cost = recipe.cost;
      final each = {
        ResourceKind.food: cost.food,
        ResourceKind.stone: cost.stone,
        ResourceKind.wood: cost.wood,
        ResourceKind.ore: cost.ore,
        ResourceKind.gold: cost.gold,
        ResourceKind.anima: recipe.anima,
      };
      var n = want;
      var boxes = want < 1
          ? null
          : BuildPlanner.bagFor(state, settings, tables, {
              for (final MapEntry(:key, :value) in each.entries)
                if (value > 0) key: value * want,
            });
      if (boxes == null) {
        boxes = const [];
        for (final MapEntry(key: kind, value: price) in each.entries) {
          if (price > 0) {
            n = min(n, (state.resources[kind]?.stock ?? 0) ~/ price);
          }
        }
      }
      if (n < 1 || givenUp.contains('pact:craft:${recipe.id}:$n')) continue;
      if (best == null || have < (state.bag![best.$1.item] ?? 0)) {
        best = (recipe, n, boxes);
      }
    }
    if (best == null) return const [];
    final (recipe, n, boxes) = best;
    return [
      Intent(
        key: 'pact:craft:${recipe.id}:$n',
        why: const PactWorkshopIdle(),
        action: PactCraftAction(recipe.id, recipe.item, n, boxes: boxes),
      ),
    ];
  }

  static List<Intent> pacts(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    Set<String> givenUp,
  ) {
    if (!settings.flag(BoolSetting.openPacts)) return const [];
    final bag = state.bag ?? const <int, int>{};
    final ids = bag.keys.toList()..sort();
    for (final id in ids) {
      final count = bag[id] ?? 0;
      final e = tables.itemEffects[id];
      if (count <= 0 || e == null) continue;
      if (e.kind != AutoPlanner.kindChestMaterial ||
          e.effect != AutoPlanner.pactEffect) {
        continue;
      }
      if (givenUp.contains('pact:$id:$count')) continue;
      return [
        Intent(
          key: 'pact:$id:$count',
          why: const PactInBag(),
          action: OpenPactAction(id, count.clamp(1, AutoPlanner.mostAtOnce)),
        ),
      ];
    }
    return const [];
  }
}
