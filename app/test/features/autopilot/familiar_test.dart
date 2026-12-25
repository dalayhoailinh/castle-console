import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/autopilot/domain/auto_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

const tables = GameTables(
  itemEffects: {3805: ItemEffect(18, 5, 162), 2001: ItemEffect(18, 1, 0)},
);

AccountState bag(Map<int, int> items) =>
    const AccountState().apply(BagPartLoaded(first: true, items: items));

void main() {
  group('planner', () {
    List<Intent> plan(AccountState state, AccountSettings s) =>
        AutoPlanner.decide(
          state: state,
          settings: s,
          tables: tables,
          now: DateTime(2026, 12, 4),
        );

    test('off by default; on: every pact of a kind at once', () {
      expect(plan(bag({3805: 45}), const AccountSettings()), isEmpty);
      final on = const AccountSettings().withFlag(BoolSetting.openPacts, true);
      expect(
        plan(bag({3805: 45}), on).single.action,
        const OpenPactAction(3805, 45),
      );
    });

    test('Mở tất cả rương leaves pacts to their own order', () {
      final chests = const AccountSettings().withFlag(
        BoolSetting.openChests,
        true,
      );
      expect(plan(bag({3805: 45, 2001: 2}), chests).map((i) => i.action), [
        const UseItemAction(2001, 2),
      ]);
    });
  });
}
