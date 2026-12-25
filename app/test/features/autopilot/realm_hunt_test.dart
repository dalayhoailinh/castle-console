import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/realm.dart';
import 'package:app/features/account_state/domain/entities/research.dart';
import 'package:app/features/account_state/domain/entities/world.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/autopilot/domain/hunt_march_planner.dart';
import 'package:app/features/autopilot/domain/realm_hunt_planner.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

DateTime at(int seconds) => DateTime.fromMillisecondsSinceEpoch(seconds * 1000);

const _team = [18, 13, 23, 15, 2];
const _huntLevel1 = 76;

AccountState realmReady({
  RealmMonster? monster,
  int energy = 15000,
  Map<int, int> research = const {_huntLevel1: 1},
}) => const AccountState()
    .apply(
      RoleLoaded(
        gems: 0,
        stamina: 0,
        castleZone: 581,
        castlePoint: 136,
        energy: Energy(
          points: energy,
          recoveredAt: at(1000),
          msPerPoint: 1000000,
        ),
      ),
    )
    .apply(const MarchesLoaded([], slots: 5))
    .apply(
      ResearchLoaded(
        ResearchState(levels: research, runningId: 0, targetLevel: 0),
      ),
    )
    .apply(RealmAccessLoaded(at(90000)))
    .apply(
      RealmLoaded(
        monster ??
            const RealmMonster(id: 2, level: 1, hpPercent: 100, serial: 3),
        _team,
      ),
    );

void main() {
  final hunt = const AccountSettings().withFlag(BoolSetting.autoHunt, true);
  const tables = GameTables();

  List<Intent> decide(AccountState state, {AccountSettings? s}) =>
      RealmHuntPlanner.hunt(state, s ?? hunt, tables, at(1000), null, const {});

  test('the chosen monster at full hp: hit it with the realm team', () {
    final hit = decide(realmReady()).single.action as RealmHitAction;

    expect(hit.heroes, _team);
    expect((hit.monsterId, hit.level), (2, 1));
  });

  test('dead or never summoned: summon the chosen one', () {
    for (final gone in const [
      RealmMonster(id: 2, level: 1, hpPercent: 0, serial: 3),
      RealmMonster(id: 0, level: 0, hpPercent: 0, serial: 0),
    ]) {
      final intent = decide(realmReady(monster: gone)).single;
      expect(intent.action, const RealmSummonAction(2, 1));
    }
  });

  test('another monster untouched: replaced; hit already: finished first', () {
    const other = RealmMonster(id: 27, level: 1, hpPercent: 100, serial: 3);
    expect(
      decide(realmReady(monster: other)).single.action,
      const RealmSummonAction(2, 1),
    );
    const hurt = RealmMonster(id: 27, level: 1, hpPercent: 37, serial: 3);
    final hit = decide(realmReady(monster: hurt)).single.action;
    expect((hit as RealmHitAction).monsterId, 27);
  });

  test('no Săn Quái vật research for the level: blocked, nothing sent', () {
    final level2 = hunt.withNumber(IntSetting.realmMonsterLevel, 2);
    const dead = RealmMonster(id: 2, level: 1, hpPercent: 0, serial: 3);
    final intent = decide(realmReady(monster: dead), s: level2).single;

    expect(intent.action, isNull);
    expect(intent.blocked, const HuntResearchMissing(2));
  });

  test('server auto hunt still running: no summon', () {
    const auto = RealmMonster(
      id: 2,
      level: 1,
      hpPercent: 0,
      serial: 3,
      autoHits: 2,
    );
    expect(decide(realmReady(monster: auto)), isEmpty);
  });

  test('energy: wait for the start mark, then hit until short', () {
    const hurt = RealmMonster(id: 2, level: 1, hpPercent: 50, serial: 3);
    // 90 % of the 15 000 cap
    expect(decide(realmReady(energy: 13499)), isEmpty);
    expect(decide(realmReady(monster: hurt, energy: 13499)), isEmpty);
    expect(decide(realmReady(monster: hurt, energy: 13500)), hasLength(1));
    AccountState afterHit(int left) => realmReady(monster: hurt)
        .apply(
          EnergyHunted(
            left,
            at(990),
            march: March(
              slot: March.huntSlot,
              kind: March.realmHuntMarching,
              troops: 0,
              zone: 1,
              point: 7,
              endsAt: at(994),
            ),
          ),
        )
        .apply(const MarchHome(March.huntSlot));
    expect(decide(afterHit(3000)), hasLength(1));
    expect(decide(afterHit(2999)), isEmpty);
    final next = afterHit(9000)
        .apply(const RealmSummoned(id: 2, level: 1, serial: 4));
    expect(decide(next), hasLength(1));
    final stop = hunt.withFlag(BoolSetting.huntStopAfterKill, true);
    expect(decide(next, s: stop), isEmpty);
  });

  test('the hunt slot busy: wait for the heroes', () {
    final out = realmReady().apply(
      MarchStarted(
        March(
          slot: March.huntSlot,
          kind: March.realmHuntMarching,
          troops: 0,
          zone: 1,
          point: 7,
          endsAt: at(1004),
        ),
      ),
    );
    expect(decide(out), isEmpty);
  });

  test('realm closed or off: the map hunt as before', () {
    List<Intent> route(AccountState state, AccountSettings s) =>
        HuntMarchPlanner.hunt(
          state,
          s,
          tables,
          at(1000),
          false,
          const {},
          null,
          null,
          null,
          const {},
        );
    expect(route(realmReady(), hunt).single.action, isA<RealmHitAction>());
    final off = hunt.withFlag(BoolSetting.realmHunt, false);
    expect(
      route(realmReady(), off).single.action,
      isNot(isA<RealmHitAction>()),
    );
  });
}
