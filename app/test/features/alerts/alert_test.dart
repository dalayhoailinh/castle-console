import 'dart:async';

import 'package:app/features/account_state/domain/entities/lord_fate.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/adventure.dart';
import 'package:app/features/account_state/domain/entities/world.dart';
import 'package:app/features/alerts/domain/alert_rules.dart';
import 'package:app/features/alerts/domain/entities/alert.dart';
import 'package:app/features/alerts/presentation/alert_texts.dart';
import 'package:app/features/alerts/presentation/cubit/alert_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

DateTime at(int seconds) => DateTime.fromMillisecondsSinceEpoch(seconds * 1000);

const emptyHit = CastleAttacked(
  castle: {},
  injured: {},
  stocks: {},
  food: Resource(stock: 0, perHour: 0),
);

AccountState withLines(List<WatchLine> lines, [AccountState? base]) {
  var state = base ?? const AccountState();
  for (final line in lines) {
    state = state.apply(WatchLineAdded(line));
  }
  return state;
}

Buff shield(int id, DateTime end) =>
    Buff(buffId: id, itemId: 1053, kind: BuffKind.shield, endsAt: end);

void main() {
  group('rules', () {
    final now = at(1000);

    test(
      'a new scout or attack line raises once; an unknown kind does not',
      () {
        final before = withLines([
          WatchLine(lineId: 1, kind: 8, arrivesAt: at(1010)),
        ]);
        final after = withLines([
          WatchLine(lineId: 2, kind: 5, arrivesAt: at(1044)),
          WatchLine(lineId: 3, kind: 16, arrivesAt: at(1044)),
        ], before);

        final alerts = AlertRules.onChange(before, after, now);
        expect(alerts.map((a) => (a.kind, a.key)), [
          (AlertKind.attackComing, 'line:2'),
        ]);
        expect(alerts.single.until, at(1044));
        expect(alerts.single.unshielded, isTrue);
        expect(AlertTexts.message(alerts.single), contains('KHÔNG có khiên'));
      },
    );

    test('a running shield is noted on the alert', () {
      final before = const AccountState().apply(
        BuffsLoaded([shield(2, at(5000))]),
      );
      final after = before.apply(
        WatchLineAdded(WatchLine(lineId: 9, kind: 8, arrivesAt: at(1007))),
      );
      final alert = AlertRules.onChange(before, after, now).single;
      expect(alert.unshielded, isFalse);
      expect(AlertTexts.message(alert), isNot(contains('KHÔNG')));
    });

    test('the lord taken: one alert, with the execution window', () {
      final ends = at(1000 + 259200);
      final held = const AccountState().apply(
        LordMoved(
          LordCaptive(
            captor: 'Foe',
            captorTag: 'Abc',
            kingdom: 7,
            endsAt: ends,
          ),
        ),
      );
      final alert = AlertRules.onChange(const AccountState(), held, now).single;
      expect(alert.kind, AlertKind.lordCaptured);
      expect(alert.until, ends);
      expect(alert.executableFrom, ends.subtract(const Duration(hours: 6)));
      expect(AlertTexts.message(alert), contains('hành quyết từ'));
      expect(AlertRules.onChange(held, held, now), isEmpty);
    });

    test('an attack raises an attacked alert', () {
      final after = const AccountState().apply(emptyHit);
      expect(
        AlertRules.onChange(const AccountState(), after, now).single.kind,
        AlertKind.attacked,
      );
    });

    test('the adventure raid hitting the castle raises nothing', () {
      AccountState raidAt(DateTime at) => AccountState(
        adventure: AdventureState(
          quests: [
            AdventureQuest(
              serverSerial: 14,
              kind: AdventureKind.raid,
              hours: AdventureHours.allDay,
              stages: const [3],
              raidAt: at,
            ),
          ],
        ),
      );
      AccountState hit(AccountState s) => s.apply(emptyHit);

      final raid = raidAt(now.subtract(const Duration(seconds: 1)));
      final longAgo = raidAt(now.subtract(const Duration(hours: 1)));

      expect(AlertRules.onChange(raid, hit(raid), now), isEmpty);
      expect(AlertRules.onChange(longAgo, hit(longAgo), now), hasLength(1));
    });

    test(
      'shield: ending inside the warning window, gone when none follows',
      () {
        final running = {'2:5000': at(1300)};
        final ending = AlertRules.onClock(
          tracked: const {},
          running: running,
          warned: const {},
          now: now,
          warnBefore: const Duration(minutes: 10),
        );
        expect(ending.single.kind, AlertKind.shieldEnding);
        expect(
          AlertRules.onClock(
            tracked: const {},
            running: running,
            warned: const {'2:5000'},
            now: now,
            warnBefore: const Duration(minutes: 10),
          ),
          isEmpty,
        );

        final gone = AlertRules.onClock(
          tracked: {'2:5000': at(999)},
          running: const {},
          warned: const {},
          now: now,
          warnBefore: const Duration(minutes: 10),
        );
        expect(gone.single.kind, AlertKind.shieldGone);

        final replaced = AlertRules.onClock(
          tracked: {'2:5000': at(999)},
          running: {'3:9000': at(9000)},
          warned: const {},
          now: now,
          warnBefore: const Duration(minutes: 10),
        );
        expect(replaced, isEmpty, reason: 'a new shield took over');
      },
    );
  });

  test('cubit: each alert once, current while its line exists', () async {
    var clockNow = at(1000);
    final numbers = StreamController<AccountState>();
    final ticks = StreamController<void>();
    final raised = <Alert>[];
    final cubit = AlertCubit(
      numbers: numbers.stream,
      current: const AccountState(),
      clock: ticks.stream,
      onRaised: raised.add,
      now: () => clockNow,
    );
    addTearDown(cubit.close);

    final line = WatchLine(lineId: 7, kind: 8, arrivesAt: at(1060));
    final withLine = const AccountState().apply(WatchLineAdded(line));
    numbers.add(withLine);
    await pumpEventQueue();
    numbers.add(withLine.apply(const GemsChanged(5)));
    await pumpEventQueue();

    expect(raised.map((a) => a.kind), [AlertKind.scoutComing]);
    expect(cubit.state.active, hasLength(1));

    numbers.add(withLine.apply(const WatchLineRemoved(7)));
    await pumpEventQueue();
    expect(cubit.state.active, isEmpty);
    expect(cubit.state.history, hasLength(1));

    numbers.add(const AccountState().apply(BuffsLoaded([shield(2, at(1100))])));
    await pumpEventQueue();
    expect(raised.last.kind, AlertKind.shieldEnding);

    clockNow = at(1101);
    ticks.add(null);
    await pumpEventQueue();
    expect(raised.last.kind, AlertKind.shieldGone);
    expect(cubit.state.active.single.kind, AlertKind.shieldGone);
    expect(raised, hasLength(3));
  });
}
