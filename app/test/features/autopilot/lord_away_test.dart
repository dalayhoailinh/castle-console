import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/adventure.dart';
import 'package:app/features/account_state/domain/entities/hero.dart';
import 'package:app/features/account_state/domain/entities/lord_fate.dart';
import 'package:app/features/account_state/domain/entities/lord_gear.dart';
import 'package:app/features/account_state/domain/entities/quests.dart';
import 'package:app/features/account_state/domain/entities/world.dart';
import 'package:app/features/autopilot/domain/adventure_planner.dart';
import 'package:app/features/autopilot/domain/auto_planner.dart';
import 'package:app/features/autopilot/domain/daily_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/autopilot/domain/gear_planner.dart';
import 'package:app/features/autopilot/domain/hunt_march_planner.dart';
import 'package:app/features/autopilot/domain/hunt_planner.dart';
import 'package:app/features/autopilot/domain/realm_hunt_planner.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

import 'hunt_test.dart' show at, monster, readyToHunt;
import 'realm_hunt_test.dart' show realmReady;

const tables = GameTables(
  gearKinds: {100: (21, 1), 101: (21, 1)},
  gearEffects: {
    (101, 3): {248: 500},
  },
);

LordGear piece(int serial, int item) =>
    LordGear(serial: serial, item: item, colour: 3);

final now = DateTime(2026, 12, 22, 12);

final held = LordCaptive(
  captor: 'Foe',
  captorTag: 'Abc',
  kingdom: 7,
  endsAt: now.add(const Duration(days: 1)),
);

AccountState home(LordFate lord) => const AccountState()
    .apply(GearOwnedLoaded(first: true, pieces: [piece(1, 100), piece(2, 101)]))
    .apply(
      GearWornLoaded([piece(1, 100), null, null, null, null, null, null, null]),
    )
    .apply(const SoldiersLoaded({(3, 1): 9}))
    .apply(const ShelterLoaded(0))
    .apply(LordMoved(lord));

List<AutoAction?> actions(LordFate lord) => [
  for (final i in AutoPlanner.decide(
    state: home(lord),
    settings: const AccountSettings()
        .withNumber(IntSetting.idleGearSet, 4)
        .withNumber(IntSetting.shelterMode, ShelterMode.always.index),
    tables: tables,
    now: now,
    lordLevel: 60,
  ))
    if (i.action is WearGearAction || i.action is ShelterAction) i.action,
];

void main() {
  test('lord at home: gear changes and shelter run', () {
    expect(actions(const LordAtHome()), hasLength(2));
  });

  test('lord held, walking back or dead: neither', () {
    expect(actions(held), isEmpty);
    expect(actions(LordReturning(now.add(const Duration(hours: 1)))), isEmpty);
    expect(actions(LordDead(now.add(const Duration(days: 7)))), isEmpty);
    expect(actions(LordDead(now)), hasLength(2), reason: 'revived');
  });

  group('the lord hero held: no team takes it', () {
    AccountState captive(AccountState s) => s
        .apply(const RoleLoaded(gems: 0, stamina: 0, leaderHero: 13))
        .apply(LordMoved(held));
    final hunting = const AccountSettings().withFlag(
      BoolSetting.autoHunt,
      true,
    );
    const without = [18, 23, 15, 2, 0];

    test('map hunt', () {
      final hit = HuntMarchPlanner.hunt(
        captive(readyToHunt(tiles: [monster(4, 0)])),
        hunting,
        const GameTables(),
        at(1000),
        true,
        const {},
        null,
        null,
        null,
        const {},
      ).single;
      expect((hit.action! as HuntAction).heroes, without);
    });

    test('realm hunt', () {
      final hit = RealmHuntPlanner.hunt(
        captive(realmReady()),
        hunting,
        const GameTables(),
        at(1000),
        null,
        const {},
      ).single;
      expect((hit.action! as RealmHitAction).heroes, without);
    });

    test('monster flower', () {
      final flower = AdventureQuest(
        serverSerial: 15,
        kind: AdventureKind.seed,
        hours: AdventureHours.allDay,
        stages: const [2],
        growsUntil: now.subtract(const Duration(minutes: 1)),
        quality: AdventureQuest.monsterQuality,
      );
      final state = AccountState(
        adventure: const AdventureState().withLevel(18, 0).withQuests([flower]),
        energy: Energy(points: 1, recoveredAt: now, msPerPoint: 1305),
        map: const MapState(marches: [], huntHeroes: [18, 13, 23, 15, 2]),
      );
      final hit = AdventurePlanner.flower(
        captive(state),
        const AccountSettings().withFlag(BoolSetting.adventureLog, true),
        const GameTables(),
        now,
      ).single;
      expect((hit.action! as AdventureHuntAction).heroes, without);
    });
  });

  test('no gear is put on a lord who is away', () {
    List<Intent> wear(LordFate lord) => GearPlanner.gearFor(
      home(lord),
      tables,
      now,
      60,
      const {},
      const [248],
      const BeforeHunting(),
    );
    expect(wear(const LordAtHome()), isNotEmpty);
    expect(wear(held), isEmpty);
  });

  test('the daily shelter quest waits for the lord', () {
    const names = GameTables(
      dailyMissions: {
        121: DailyMission(AutoPlanner.dailyShelterKind, 1, 10, 'Trú ẩn'),
      },
    );
    List<Intent> shelter(LordFate lord) => DailyPlanner.dailyShelter(
      home(lord).apply(
        const DailyQuestsLoaded(
          DailyQuests(points: 0, chests: 0, progress: {121: 0}),
        ),
      ),
      const AccountSettings().withFlag(BoolSetting.dailyShelter, true),
      names,
      now,
      false,
    );
    expect(shelter(const LordAtHome()), hasLength(1));
    expect(shelter(held), isEmpty);
  });

  test('the hunt team leaves the lord hero out', () {
    List<int> team({bool chosen = false, List<int>? last}) => HuntPlanner.team(
      counter: 0,
      chosen: chosen,
      agiHeroes: const [13, 2, 0, 0, 0],
      intHeroes: const [0, 0, 0, 0, 0],
      lastTeam: last,
      owned: const [
        OwnedHero(
          heroId: 13,
          level: 60,
          star: 5,
          enhance: 8,
          exp: 0,
          equipMask: 0,
          skills: [],
        ),
        OwnedHero(
          heroId: 2,
          level: 50,
          star: 3,
          enhance: 4,
          exp: 0,
          equipMask: 0,
          skills: [],
        ),
      ],
      heroKinds: const {},
      away: const {13},
    );
    expect(team(chosen: true), [2, 0, 0, 0, 0]);
    expect(team(last: [13, 2, 0, 0, 0]), [2, 0, 0, 0, 0]);
    expect(team(), [2, 0, 0, 0, 0]);
  });
}
