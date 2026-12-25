import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/energy_cap.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/research.dart';
import 'package:app/features/account_state/domain/entities/lord_gear.dart';
import 'package:app/features/account_state/domain/entities/hero.dart';
import 'package:flutter_test/flutter_test.dart';

DateTime at(int seconds) => DateTime.fromMillisecondsSinceEpoch(seconds * 1000);

void main() {
  test('energy counts one point per ms-per-point since the last recovery', () {
    final energy = Energy(
      points: 46178,
      recoveredAt: at(1000),
      msPerPoint: 1215,
    );
    expect(energy.at(at(1000)), 46178);
    expect(energy.at(at(1000 + 12)), 46178 + 12000 ~/ 1215);
    expect(energy.at(at(900)), 46178, reason: 'a clock behind the server');
  });

  // the bot account's numbers; the bot showed 42,250 / 42,250
  test('cap = 15000 + research + gear worn + hero group skills', () {
    const cost = LevelCost(
      seconds: 0,
      food: 0,
      stone: 0,
      wood: 0,
      ore: 0,
      gold: 0,
    );
    ResearchLevel row(int effect, int value) => ResearchLevel(
      cost: cost,
      academyLevel: 0,
      requires: const [],
      power: 0,
      effect: effect,
      value: value,
    );
    final tables = GameTables(
      researchLevels: {
        (83, 9): row(EnergyCap.effect, 7650),
        (84, 9): row(EnergyCap.effect, 10800),
        (155, 8): row(EnergyCap.effect, 2600),
        (1, 3): row(219, 300),
      },
      gearEnergyCaps: {(4718, 1): 80, (4217, 1): 40},
      heroEnergy: const [
        HeroEnergy(hero: 13, minRank: 7, perStarStep: 150, base: 0, kind: 1),
        HeroEnergy(hero: 15, minRank: 4, perStarStep: 150, base: 0, kind: 1),
      ],
    );
    var state = const AccountState().apply(
      const ResearchLoaded(
        ResearchState(
          levels: {83: 9, 84: 9, 155: 8, 1: 3},
          runningId: 0,
          targetLevel: 0,
        ),
      ),
    );
    expect(EnergyCap.of(const AccountState(), tables), isNull);
    expect(EnergyCap.of(state, tables), (value: 36050, exact: false));
    OwnedHero hero(int id, int rank) => OwnedHero(
      heroId: id,
      level: 60,
      exp: 0,
      enhance: rank,
      star: 5,
      equipMask: 0,
      skills: const [1, 1, 1, 1],
    );
    state = state
        .apply(
          HeroesPartLoaded(first: true, heroes: [hero(13, 7), hero(15, 7)]),
        )
        .apply(
          const GearWornLoaded([
            LordGear(serial: 14, item: 4718, colour: 1, gems: [(4217, 1)]),
            LordGear(serial: 15, item: 4718, colour: 1),
            null,
            null,
            null,
            null,
            null,
            null,
          ]),
        );
    expect(EnergyCap.of(state, tables), (value: 42250, exact: true));
    expect(EnergyCap.steady(state, tables), 42250 - 200);
    expect(
      EnergyCap.steady(state.apply(const GearSwapped(0, 0)), tables),
      42250 - 200,
    );
    final lower = state.apply(
      HeroesPartLoaded(first: true, heroes: [hero(13, 6), hero(15, 7)]),
    );
    expect(EnergyCap.of(lower, tables)!.value, 42250 - 3000);
    expect(
      EnergyCap.of(lower.apply(const GearSwapped(0, 0)), tables)!.value,
      42250 - 3000 - 120,
    );
  });
}
