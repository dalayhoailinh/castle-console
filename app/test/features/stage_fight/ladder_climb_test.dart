import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/hero.dart';
import 'package:app/features/stage_fight/domain/entities/fight.dart';
import 'package:app/features/stage_fight/domain/fight_setup.dart';
import 'package:app/features/stage_fight/domain/hero_ladder.dart';
import 'package:app/features/stage_fight/domain/ladder_climb.dart';
import 'package:app/features/stage_fight/domain/repositories/stage_fight_gateway.dart';
import 'package:app/features/stage_fight/domain/stage_search.dart';
import 'package:flutter_test/flutter_test.dart';

import 'hero_ladder_test.dart' show account, knight, stage, tables;

typedef Rule = int Function(Map<int, HeroForm> team, (int, int) at);

class RuleGateway implements StageFightGateway {
  final Rule rule;
  final Rule? quickRule;
  final rated = <Map<int, HeroForm>>[];
  final asked = <(int, int)>{};
  var scored = 0;

  RuleGateway(this.rule, {this.quickRule});

  Map<int, HeroForm> _forms(TeamLine team) => {
    for (final (h, form) in team) h: form,
  };

  @override
  Future<List<int>> scores({
    required List<TeamLine> teams,
    required int kind,
    required int id,
    required int from,
    required int seeds,
  }) async {
    asked.add((kind, id));
    scored += teams.length;
    return [for (final t in teams) rule(_forms(t), (kind, id))];
  }

  @override
  Future<List<int>> winsOf({
    required List<TeamLine> teams,
    required int kind,
    required int id,
    bool quick = false,
    int? need,
    int seeds = HeroLadder.seeds,
  }) async {
    asked.add((kind, id));
    return [
      for (final t in teams)
        () {
          final forms = _forms(t);
          rated.add(forms);
          return (quick ? quickRule ?? rule : rule)(forms, (kind, id));
        }(),
    ];
  }

  @override
  bool get canSimulate => true;

  @override
  Future<int> simVersion() async => 0;

  @override
  Future<(FightResult, bool)> replay(FightStart start) =>
      throw UnimplementedError();

  @override
  bool enter(int mode, int point, List<int> team) => false;

  @override
  bool finish(int battleId, FightResult result) => false;
}

Future<(LadderPick?, List<RungTry>)> climb(
  RuleGateway gateway, {
  bool Function(HeroStage, List<int>, Map<int, HeroForm>)? lost,
}) async {
  final tries = <RungTry>[];
  final pick = await LadderClimb(
    gateway: gateway,
    tables: tables,
    lost: lost ?? (stage, team, forms) => false,
    onRung: tries.add,
  ).climb(stage(1, 9), account());
  return (pick, tries);
}

void main() {
  test('wins as it is: fought at rung 0, nothing trimmed', () async {
    final (pick, tries) = await climb(RuleGateway((team, _) => 3));
    expect(pick!.rung, 0);
    expect(pick.goal.steps, isEmpty);
    expect([for (final t in tries) t.rung], [4, 0]);
  });

  test('a lost team at these forms climbs a rung', () async {
    final (pick, _) = await climb(
      RuleGateway((team, _) => 3),
      lost: (stage, team, forms) => forms[knight]!.level == 10,
    );
    expect(pick!.rung, 1);
    expect(pick.goal.forms[knight]!.level, 20);
  });

  test('nothing wins 3 / 10 at rung 4: the lord must level', () async {
    final (pick, tries) = await climb(
      RuleGateway((team, _) => team[knight]!.level == 10 ? 0 : 2),
    );
    expect(pick, isNull, reason: 'the lord must level');
    expect([for (final t in tries) t.rung], [4]);
  });

  test('no quick win: dropped before the full count', () async {
    final gateway = RuleGateway((team, _) => 9, quickRule: (team, _) => 0);
    final (pick, _) = await climb(gateway);
    expect(pick, isNull);
    expect(gateway.rated, hasLength(2), reason: 'two quick counts only');
  });

  test('the cheapest start, trimmed: one star is enough', () async {
    final gateway = RuleGateway((team, _) => team[knight]!.star >= 2 ? 5 : 0);
    final (pick, tries) = await climb(gateway);
    expect([for (final t in tries) t.rung], [4, 0, 1, 2, 3]);
    expect(tries.last.passed, isNotNull, reason: 'rung 3 wins untrimmed');
    expect(pick!.rung, 3, reason: 'rung 4 hires a monk too');
    expect(pick.goal.forms[knight], const HeroForm(10, 1, 2, 3));
    expect(pick.dropped.toSet(), {
      (knight, HeroPart.gear),
      (knight, HeroPart.level),
    });
    expect([for (final s in pick.goal.steps) s.kind], [UpgradeKind.star]);
    expect(pick.days, closeTo(20 / 0.35 * 12 / 240, 0.01));
  });

  test('each rung keeps every team rated, with its days', () async {
    final (_, tries) = await climb(
      RuleGateway((team, _) => team[knight]!.star >= 2 ? 5 : 0),
    );
    expect([for (final t in tries) t.teams.length], [1, 0, 0, 0, 1]);
    expect(tries.last.teams.single.days, greaterThan(0));
    expect(tries.first.forms[knight]!.star, 2);
  });

  test('candidates are kept for the next search of the stage', () async {
    final gateway = RuleGateway((team, _) => 3);
    final memory = <String, List<List<int>>>{};
    for (var i = 0; i < 2; i++) {
      await LadderClimb(
        gateway: gateway,
        tables: tables,
        lost: (stage, team, forms) => false,
        onRung: (tried) {},
        memory: memory,
      ).climb(stage(1, 9), account());
    }
    expect(gateway.scored, 1, reason: 'scored once for two searches');
    expect(memory, hasLength(1));
  });

  group('route', () {
    final aim = tables.heroStages[(2, 3)]!;
    final way = tables.heroStages[(1, 9)]!;
    final wayAt = FightSetup.simStage(1, 9);
    final strong = account(
      heroes: const [
        OwnedHero(
          heroId: knight,
          level: 30,
          exp: 0,
          enhance: 1,
          star: 1,
          equipMask: 63,
          skills: [],
        ),
      ],
    );
    bool geared(Map<int, HeroForm> team) =>
        team[knight]?.rank == 2 && team[knight]!.mask & 1 == 1;

    Future<LadderRoute> routeBy(Rule rule) => LadderClimb(
      gateway: RuleGateway(rule),
      tables: tables,
      lost: (stage, team, forms) => false,
      onRung: (tried) {},
    ).route(aim, strong);

    test('wins as it is: no stage on the way is searched', () async {
      final gateway = RuleGateway((team, at) => 5);
      final route = await LadderClimb(
        gateway: gateway,
        tables: tables,
        lost: (stage, team, forms) => false,
        onRung: (tried) {},
      ).route(aim, strong);
      expect(route, isA<FightAim>());
      expect(gateway.asked, hasLength(1));
    });

    test('gear past the other wall: fight the way first', () async {
      final got = await routeBy((team, at) {
        if (at == wayAt) return 5;
        return geared(team) ? 5 : 0;
      });
      final on = got as FightOnTheWay;
      expect(on.stage, way);
      expect([for (final s in on.aimPick.through) s.point], [9, 12]);
      expect(on.aimPick.goal.forms[knight], const HeroForm(30, 2, 1, 1));
    });

    test('the way stuck too: the aim without it, if it wins', () async {
      final got = await routeBy((team, at) {
        if (at == wayAt) return 0;
        return geared(team) || team[knight]!.star >= 2 ? 5 : 0;
      });
      final fight = got as FightAim;
      expect(fight.pick.through, isEmpty);
      expect(fight.pick.goal.forms[knight]!.star, 2);
    });

    test('elite and normal need each other: wait for the lord', () async {
      final got = await routeBy((team, at) {
        if (at == wayAt) return 0;
        return geared(team) ? 5 : 0;
      });
      expect((got as LordShort).other, way);
    });
  });
}
