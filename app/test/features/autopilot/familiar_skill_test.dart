import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/army.dart';
import 'package:app/features/account_state/domain/entities/familiars.dart';
import 'package:app/features/account_state/domain/entities/world.dart';
import 'package:app/features/autopilot/domain/auto_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

const tables = GameTables(
  familiarSkills: {
    29: [32, 71, 0, 0],
  },
  petSkills: {
    32: PetSkill(
      type: 2,
      subject: 1,
      fatigue: 0,
      minutes: [],
      name: 'Đầy Tràn',
    ),
    71: PetSkill(
      type: 1,
      subject: 1,
      fatigue: 0,
      minutes: [1440, 1350, 1290, 1200, 1110],
      name: 'Làm Mới',
    ),
  },
);

final now = DateTime(2026, 12, 4, 12);

AccountState account({Map<int, DateTime>? cooldowns, int level = 5}) {
  final state = const AccountState()
      .apply(
        const RoleLoaded(gems: 0, stamina: 0, castleZone: 100, castlePoint: 5),
      )
      .apply(
        FamiliarsLoaded([
          Familiar(
            id: 29,
            level: 10,
            exp: 0,
            stage: 1,
            skillLevels: [3, level, 0, 0],
          ),
        ]),
      );
  return cooldowns == null
      ? state
      : state.apply(FamiliarCooldownsLoaded(cooldowns));
}

List<FamiliarSkillAction> plan(AccountState state, AccountSettings s) => [
  for (final i in AutoPlanner.decide(
    state: state,
    settings: s,
    tables: tables,
    now: now,
  ))
    if (i.action case final FamiliarSkillAction a) a,
];

void main() {
  test('ticked familiars use own-castle skills off cooldown', () {
    final ticked = const AccountSettings().withList(
      ListSetting.familiarSkills,
      const [29],
    );
    expect(
      plan(account(cooldowns: const {}), const AccountSettings()),
      isEmpty,
    );
    expect(plan(account(cooldowns: const {}), ticked), [
      const FamiliarSkillAction(100, 5, 29, 71),
    ], reason: 'skill 32 is passive');
    expect(
      plan(account(cooldowns: {71: now.add(const Duration(hours: 1))}), ticked),
      isEmpty,
    );
    expect(
      plan(
        account(cooldowns: {71: now.subtract(const Duration(hours: 1))}),
        ticked,
      ),
      [const FamiliarSkillAction(100, 5, 29, 71)],
    );
    expect(plan(account(), ticked), isEmpty, reason: 'cooldowns not read yet');
    expect(plan(account(cooldowns: const {}, level: 0), ticked), isEmpty);
  });

  test('a skill waits for what the game asks: wall, march, craft', () {
    const needs = {
      88: PetSkill.wallRepair,
      90: PetSkill.gatherFinish,
      76: PetSkill.transmute,
    };
    final conditional = GameTables(
      familiarSkills: {29: needs.keys.toList()},
      petSkills: {
        for (final MapEntry(key: id, value: kind) in needs.entries)
          id: PetSkill(
            type: 1,
            subject: 1,
            fatigue: 0,
            minutes: const [],
            name: '',
            kind: kind,
          ),
      },
    );
    final ticked = const AccountSettings().withList(
      ListSetting.familiarSkills,
      const [29],
    );
    List<int> used(AccountState state) => [
      for (final i in AutoPlanner.decide(
        state: state,
        settings: ticked,
        tables: conditional,
        now: now,
      ))
        if (i.action case final FamiliarSkillAction a) a.skill,
    ];
    final idle = account(cooldowns: const {}).apply(
      FamiliarsLoaded([
        const Familiar(
          id: 29,
          level: 10,
          exp: 0,
          stage: 2,
          skillLevels: [1, 1, 1, 0],
        ),
      ]),
    );
    expect(used(idle), isEmpty);
    expect(used(idle.apply(const WallLoaded(Wall(now: 10, max: 10)))), isEmpty);
    final busy = idle
        .apply(const WallLoaded(Wall(now: 9, max: 10)))
        .apply(
          MarchesLoaded([
            March(
              slot: 0,
              kind: March.gathering,
              troops: 1,
              zone: 1,
              point: 1,
              endsAt: now,
            ),
          ]),
        )
        .apply(
          PactCraftLoaded(
            PactCraft(recipe: 1, count: 1, begin: now, seconds: 60),
          ),
        );
    expect(used(busy), [88, 90, 76]);
    final stageOne = busy.apply(
      FamiliarsLoaded([
        const Familiar(
          id: 29,
          level: 10,
          exp: 0,
          stage: 1,
          skillLevels: [1, 1, 1, 0],
        ),
      ]),
    );
    expect(used(stageOne), [88, 90], reason: 'slot 2 opens at stage 2');
  });

  test('a use moves the cooldown', () {
    final state = account(cooldowns: const {}).apply(
      FamiliarSkillUsed(
        skill: 71,
        readyAt: now.add(const Duration(minutes: 1110)),
        items: const {},
      ),
    );
    expect(
      state.familiars.cooldowns![71],
      now.add(const Duration(minutes: 1110)),
    );
  });

  test('combat skills stay by hand: Trở Về would recall every march', () {
    const recall = PetSkill(
      type: 1,
      subject: 1,
      fatigue: 0,
      minutes: [],
      name: 'Trở Về',
      group: PetSkill.combat,
    );
    expect(recall.onOwnCastle, isFalse);
    expect(tables.petSkills[71]!.onOwnCastle, isTrue);
  });
}
