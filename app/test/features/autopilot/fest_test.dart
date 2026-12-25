import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/autopilot/domain/auto_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

FestMission mission(int key, int type, List<int> points, {int target = 30}) =>
    FestMission(
      key: key,
      type: type,
      targets: [target, target * 2, target * 4, target * 6],
      points: points,
      hours: const [24, 24, 48, 72],
      name: 'Nhiệm vụ $key',
    );

final tables = GameTables(
  festMissions: {
    1: mission(1, 4, const [85, 100, 0, 0]),
    8: mission(8, 99, const [93, 110, 0, 0]),
    17: mission(17, 5, const [119, 140, 168, 0]),
    48: mission(48, 1, const [0, 225, 0, 0]),
  },
);

void main() {
  group('planner', () {
    final on = const AccountSettings()
        .withFlag(BoolSetting.festMissions, true)
        .withTargets(TargetSetting.festTypes, {4: 100, 5: 140});

    List<Intent> plan(
      AccountState state,
      AccountSettings s, {
      Set<String> givenUp = const {},
    }) => AutoPlanner.decide(
      state: state,
      settings: s,
      tables: tables,
      now: DateTime(2026, 12, 4),
      givenUp: givenUp,
    ).where((i) => i.key.startsWith('fest:')).toList();

    test('off by default; on: the board is read first, read only', () {
      expect(plan(const AccountState(), const AccountSettings()), isEmpty);
      final load = plan(const AccountState(), on).single;
      expect(load.action, const FestLoadAction());
      expect(load.sentInDryRun, isTrue);
    });
  });
}
