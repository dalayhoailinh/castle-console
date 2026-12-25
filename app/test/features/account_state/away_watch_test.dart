import 'dart:async';

import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/lord_fate.dart';
import 'package:app/features/account_state/domain/entities/world.dart';
import 'package:app/features/account_state/presentation/away_watch.dart';
import 'package:app/features/logs/domain/entities/log_entry.dart';
import 'package:app/features/session/domain/entities/session_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime(2026, 12, 19, 20);

  AccountState army(int home, {int marching = 0}) => const AccountState()
      .apply(SoldiersLoaded({(0, 4): home}))
      .apply(
        MarchesLoaded([
          if (marching > 0)
            March(
              slot: 0,
              kind: March.gathering,
              troops: marching,
              zone: 1,
              point: 1,
              endsAt: start,
            ),
        ]),
      );

  late DateTime clock;
  late AccountState numbers;
  late StreamController<SessionStatus> statuses;
  late List<(LogLevel, String)> lines;
  late AwayWatch watch;

  setUp(() {
    clock = start;
    numbers = army(200000, marching: 4372);
    statuses = StreamController(sync: true);
    lines = [];
    watch = AwayWatch(
      numbers: () => numbers,
      log: (level, text) => lines.add((level, text)),
      statuses: statuses.stream,
      clock: const Stream.empty(),
      now: () => clock,
    );
  });

  tearDown(() async {
    await watch.close();
    await statuses.close();
  });

  void wait(Duration by) {
    clock = clock.add(by);
    watch.tick();
  }

  void enter() => statuses.add(SessionInGame(since: clock));

  // In the game, numbers read, then stopped; login clears them
  void leave() {
    enter();
    wait(const Duration(seconds: 11));
    statuses.add(const SessionStopped());
    numbers = const AccountState();
  }

  test('troops lost and the lord taken while away', () {
    leave();
    wait(const Duration(hours: 9, minutes: 20));
    enter();
    numbers = army(0).apply(
      LordMoved(
        LordCaptive(
          captor: 'X',
          captorTag: 'T',
          kingdom: 1,
          endsAt: clock.add(const Duration(days: 3)),
        ),
      ),
    );
    wait(const Duration(seconds: 3));
    expect(lines, isEmpty, reason: 'numbers still coming');
    wait(const Duration(seconds: 8));
    expect(lines, [
      (
        LogLevel.warning,
        'Lúc vắng 09:20:00: mất 204,372 lính (204,372 → 0), lãnh chúa bị bắt',
      ),
    ]);
    wait(const Duration(minutes: 1));
    expect(lines, hasLength(1));
  });

  test('marches back home are no loss; a short drop says nothing', () {
    leave();
    wait(const Duration(minutes: 30));
    enter();
    numbers = army(204372);
    wait(const Duration(seconds: 11));
    expect(lines.single.$1, LogLevel.info);
    expect(lines.single.$2, contains('không mất lính'));

    leave();
    wait(const Duration(minutes: 1));
    enter();
    numbers = army(1);
    wait(const Duration(seconds: 11));
    expect(lines, hasLength(1));
  });

  test('tier 5 out on a march, unseen at login, is no loss', () {
    March march({required bool listed}) => March(
      slot: 0,
      kind: March.gathering,
      troops: listed ? 10 : 100010,
      soldiers: {(0, 4): 10, if (!listed) (0, 5): 100000},
      zone: 1,
      point: 1,
      endsAt: start,
      fromMarchList: listed,
    );
    AccountState out({required bool listed}) => const AccountState()
        .apply(const SoldiersLoaded({(0, 4): 5000, (1, 5): 700}))
        .apply(MarchesLoaded([march(listed: listed)]));
    numbers = out(listed: false);
    leave();
    wait(const Duration(hours: 1));
    enter();
    numbers = out(listed: true);
    wait(const Duration(seconds: 11));
    expect(lines.single.$2, contains('không mất lính (5,010)'));
  });

  test('dropped again before the numbers came: the first leave counts', () {
    leave();
    wait(const Duration(hours: 1));
    enter();
    wait(const Duration(seconds: 2));
    statuses.add(const SessionStopped());
    wait(const Duration(minutes: 1));
    enter();
    numbers = army(4372);
    wait(const Duration(seconds: 11));
    expect(lines.single.$2, startsWith('Lúc vắng 01:01:02: mất 200,000 lính'));
  });
}
