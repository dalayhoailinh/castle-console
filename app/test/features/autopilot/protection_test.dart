import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/world.dart';
import 'package:app/features/autopilot/domain/auto_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

DateTime at(int seconds) => DateTime.fromMillisecondsSinceEpoch(seconds * 1000);

void main() {
  final now = at(1000);
  const me = 'Me';

  List<Intent> plan(
    AccountState state,
    AccountSettings s, {
    bool byApp = false,
  }) =>
      AutoPlanner.decide(
            state: state,
            settings: s,
            tables: const GameTables(),
            now: now,
            lordName: me,
            shelterByApp: byApp,
          )
          .where((i) => i.action is RecallAction || i.action is ShelterAction)
          .toList();

  MapLine line(String owner, (int, int) to, {int seconds = 600}) => MapLine(
    id: owner.hashCode,
    owner: owner,
    ownerTag: '',
    kingdom: 1,
    from: (1, 1),
    to: to,
    begin: at(900),
    seconds: seconds,
  );

  group('mine contested', () {
    final gathering = const AccountState().apply(
      MarchesLoaded([
        March(
          slot: 2,
          kind: 2,
          troops: 5,
          zone: 10,
          point: 5,
          endsAt: at(9000),
        ),
      ]),
    );

    AccountState withLine(MapLine l) => gathering.apply(
      MapTilesReceived(tiles: const [], updates: const [], lines: [l]),
    );

    test('a rival march onto our tile: recall, urgent', () {
      final intent = plan(
        withLine(line('Rival', (10, 5))),
        const AccountSettings(),
      ).single;
      expect(intent.action, const RecallAction(2));
      expect(intent.why, const MineContested('Rival'));
      expect(intent.urgent, isTrue);
    });

    test('our own line, another tile, an old line or off: nothing', () {
      expect(
        plan(withLine(line(me, (10, 5))), const AccountSettings()),
        isEmpty,
      );
      expect(
        plan(withLine(line('Rival', (10, 6))), const AccountSettings()),
        isEmpty,
      );
      expect(
        plan(
          withLine(line('Rival', (10, 5), seconds: 50)),
          const AccountSettings(),
        ),
        isEmpty,
      );
      expect(
        plan(
          withLine(line('Rival', (10, 5))),
          const AccountSettings().withFlag(BoolSetting.recallOnConflict, false),
        ),
        isEmpty,
      );
    });
  });

  group('shelter', () {
    AccountState home({int sheltered = 0, bool attack = false}) {
      var s = const AccountState()
          .apply(const SoldiersLoaded({(3, 1): 9, (1, 2): 4}))
          .apply(ShelterLoaded(sheltered));
      if (attack) {
        s = s.apply(
          WatchLineAdded(WatchLine(lineId: 1, kind: 5, arrivesAt: at(1100))),
        );
      }
      return s;
    }

    AccountSettings mode(ShelterMode m) =>
        const AccountSettings().withNumber(IntSetting.shelterMode, m.index);

    test('never by default; always: lord and the first troop', () {
      expect(plan(home(), const AccountSettings()), isEmpty);
      final intent = plan(home(), mode(ShelterMode.always)).single;
      expect(intent.action, const ShelterAction(3), reason: 'T1 siege, cell 3');
      expect(plan(home(sheltered: 1), mode(ShelterMode.always)), isEmpty);
      final noSiege = mode(ShelterMode.always)
          .withFlag(BoolSetting.shelterNoSiege, true);
      expect(
        plan(home(), noSiege).single.action,
        const ShelterAction(5),
        reason: 'T2 ranged: cell (2 - 1) * 4 + 1',
      );
    });

    test('on attack: in while it comes, out after when asked', () {
      final onAttack = mode(ShelterMode.onAttack);
      expect(plan(home(), onAttack), isEmpty);
      final intent = plan(home(attack: true), onAttack).single;
      expect(intent.action, const ShelterAction(3));
      expect(intent.urgent, isTrue);
      final recall = onAttack.withFlag(BoolSetting.shelterRecall, true);
      expect(
        plan(home(sheltered: 1), recall, byApp: true).single.action,
        const ShelterAction(null),
      );
      expect(
        plan(home(sheltered: 1), recall),
        isEmpty,
        reason: 'not hidden by the app',
      );
    });
  });
}
