import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/research.dart';
import 'package:app/features/autopilot/domain/auto_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

const tables = GameTables(
  talentMaxLevels: {1: 5, 2: 15, 3: 15},
  talentNeeds: {2: (1, 2), 3: (2, 2)},
);

AccountState account({int unspent = 10, Map<int, int> levels = const {}}) =>
    const AccountState().apply(
      TalentsLoaded(TalentState(levels: levels, unspent: unspent)),
    );

void main() {
  group('planner', () {
    final asked = const AccountSettings()
        .withFlag(BoolSetting.autoTalents, true)
        .withTargets(TargetSetting.talents, {3: 4});

    List<Intent> plan(AccountState state, AccountSettings s) =>
        AutoPlanner.decide(
          state: state,
          settings: s,
          tables: tables,
          now: DateTime(2026, 12, 3),
        ).where((i) => i.action is TalentAction).toList();

    test('off by default; prerequisites first, then the target', () {
      expect(plan(account(), const AccountSettings()), isEmpty);
      final intent = plan(account(), asked).single;
      expect(intent.action, const TalentAction({1: 2, 2: 2, 3: 4}));
      expect(intent.oncePerSession, isTrue);
    });

    test('points run out; nothing to spend; already there', () {
      expect(
        plan(account(unspent: 3), asked).single.action,
        const TalentAction({1: 2, 2: 1}),
      );
      expect(plan(account(unspent: 0), asked), isEmpty);
      expect(plan(account(levels: {1: 2, 2: 2, 3: 4}), asked), isEmpty);
    });
  });
}
