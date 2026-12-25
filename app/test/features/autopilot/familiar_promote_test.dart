import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/familiars.dart';
import 'package:app/features/autopilot/domain/auto_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

const tables = GameTables(
  familiarSouls: {29: (2, 3329)},
  familiarStones: {
    2: [10, 80, 240],
  },
);

final ticked = const AccountSettings().withList(
  ListSetting.promoteFamiliars,
  const [29],
);

List<FamiliarPromoteAction> plan(AccountState state, AccountSettings s) => [
  for (final i in AutoPlanner.decide(
    state: state,
    settings: s,
    tables: tables,
    now: DateTime(2026, 12, 4),
  ))
    if (i.action case final FamiliarPromoteAction a) a,
];

void main() {
  test('promotion not loaded yet: nothing', () {
    final unknown = const AccountState()
        .apply(const BagPartLoaded(first: true, items: {3329: 10}))
        .apply(
          const FamiliarsLoaded([
            Familiar(id: 29, level: 20, exp: 0, stage: 0),
          ]),
        );
    expect(plan(unknown, ticked), isEmpty);
  });
}
