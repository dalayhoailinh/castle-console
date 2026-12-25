import 'dart:async';

import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/hero.dart';
import 'package:app/features/account_state/domain/entities/hero_stages.dart';
import 'package:app/features/session/domain/entities/session_status.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:app/features/stage_fight/domain/hero_ladder.dart';
import 'package:app/features/stage_fight/domain/entities/fight.dart';
import 'package:app/features/stage_fight/domain/entities/ladder_record.dart';
import 'package:app/features/stage_fight/domain/fight_setup.dart';
import 'package:app/features/stage_fight/domain/ladder_climb.dart';
import 'package:app/features/stage_fight/domain/repositories/stage_fight_gateway.dart';
import 'package:app/features/stage_fight/domain/stage_search.dart';
import 'package:app/features/stage_fight/presentation/stage_fighter.dart';
import 'package:flutter_test/flutter_test.dart';

HeroStage stage(int mode, int point) => HeroStage(
  mode: mode,
  point: point,
  chapter: mode == 2 ? (point - 1) ~/ 6 + 1 : (point - 1) ~/ 18 + 1,
  index: mode == 2 ? (point - 1) % 6 + 1 : (point - 1) % 18 + 1,
  starred: mode == 2 || point % 3 == 0,
  stamina: mode == 2 ? 12 : 6,
  medal: 0,
  items: const [],
  name: 'Ải $point',
);

final tables = GameTables(
  heroStages: {
    for (var p = 103; p <= 108; p++) (1, p): stage(1, p),
    for (var p = 34; p <= 36; p++) (2, p): stage(2, p),
  },
);

AccountState reached(int normal) => const AccountState()
    .apply(const BagPartLoaded(first: true, items: {}))
    .apply(
      const HeroesPartLoaded(
        first: true,
        heroes: [
          OwnedHero(
            heroId: 1,
            level: 20,
            exp: 0,
            enhance: 3,
            star: 1,
            equipMask: 0,
            skills: [],
          ),
        ],
      ),
    )
    .apply(
      RoleLoaded(
        gems: 0,
        stamina: 0,
        lordLevel: 20,
        stages: HeroStages(
          normalStars: List.filled(48, 3),
          eliteStars: List.filled(48, 3),
          normalReached: normal,
          eliteReached: 34,
          stamina: 0,
          staminaAt: DateTime(2026, 12, 17),
        ),
      ),
    );

class _Gateway implements StageFightGateway {
  final Set<(int, int)> beatable;
  final asked = <(int, int)>[];
  final entered = <(int, int)>[];

  _Gateway(this.beatable);

  @override
  bool get canSimulate => true;

  @override
  Future<int> simVersion() async => StageFighter.simVersion;

  @override
  Future<List<int>> scores({
    required List<TeamLine> teams,
    required int kind,
    required int id,
    required int from,
    required int seeds,
  }) async {
    asked.add((kind, id));
    return [for (final _ in teams) 0];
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
    return [for (final _ in teams) beatable.contains((kind, id)) ? 10 : 0];
  }

  @override
  Future<(FightResult, bool)> replay(FightStart start) =>
      throw UnimplementedError();

  @override
  bool enter(int mode, int point, List<int> team) {
    entered.add((mode, point));
    return true;
  }

  @override
  bool finish(int battleId, FightResult result) => false;
}

var state = reached(105);
final records = <LadderRecord>[];

Future<(StageFighter, _Gateway)> start(
  Set<(int, int)> beatable, {
  bool sending = false,
  bool Function()? hold,
}) async {
  state = reached(105);
  records.clear();
  final settings = const AccountSettings()
      .withFlag(BoolSetting.stageFight, true)
      .withFlag(BoolSetting.sendActions, sending)
      .withNumber(IntSetting.stageMode, HeroStages.eliteMode);
  final gateway = _Gateway({
    for (final (mode, point) in beatable) FightSetup.simStage(mode, point),
  });
  final fighter = StageFighter(
    settings: () => settings,
    numbers: () => state,
    status: () => SessionInGame(since: DateTime(2026, 12, 17)),
    log: (level, text) {},
    record: records.add,
    tables: tables,
    gateway: gateway,
    holdsNewFight: hold ?? () => false,
    now: () => DateTime(2026, 12, 18),
    replies: const Stream.empty(),
    statuses: const Stream.empty(),
    clock: const Stream.empty(),
  );
  await settle(fighter);
  return (fighter, gateway);
}

Future<void> settle(StageFighter fighter) async {
  for (var i = 0; i < 50; i++) {
    fighter.tick();
    await Future<void>.delayed(Duration.zero);
    if (fighter.state.target != null && !fighter.state.searching) return;
  }
}

void main() {
  test('elite stuck, normal beatable: fight normal', () async {
    final (fighter, _) = await start({(1, 106)});
    expect((fighter.state.target?.mode, fighter.state.target?.point), (1, 106));
    expect(fighter.state.note, contains('kẹt'));
    final searched = records.single as LadderSearched;
    expect({for (final r in searched.rungs) r.stage.mode}, {1, 2});
    expect(searched.route, isA<FightAim>());
    await fighter.close();
  });

  test('held while an enemy comes: no new fight', () async {
    var held = true;
    final (fighter, gateway) = await start(
      {(1, 106)},
      sending: true,
      hold: () => held,
    );
    fighter.tick();
    expect(gateway.entered, isEmpty);
    held = false;
    fighter.tick();
    expect(gateway.entered, [(1, 106)]);
    expect(fighter.inBattle, isTrue);
    await fighter.close();
  });

  test('both stuck: stay on the chosen mode', () async {
    final (fighter, _) = await start({});
    expect((fighter.state.target?.mode, fighter.state.target?.point), (2, 35));
    expect(fighter.state.goal, isNull);
    await fighter.close();
  });

  test('normal won, heroes same: elite not tried again', () async {
    final (fighter, gateway) = await start({(1, 106), (1, 107)});
    final elite = FightSetup.simStage(HeroStages.eliteMode, 35);
    final before = gateway.asked.where((k) => k == elite).length;
    expect(before, greaterThan(0));
    state = reached(106);
    fighter.tick();
    await Future<void>.delayed(Duration.zero);
    await settle(fighter);
    expect((fighter.state.target?.mode, fighter.state.target?.point), (1, 107));
    expect(gateway.asked.where((k) => k == elite).length, before);
    await fighter.close();
  });
}
