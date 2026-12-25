import 'package:app/features/account_state/domain/entities/adventure.dart';
import 'package:app/features/account_state/presentation/widgets/adventure_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// A server time that many seconds into a day-night cycle
DateTime _at(int seconds) => DateTime.fromMillisecondsSinceEpoch(
  (747000 * AdventureDay.cycleSeconds + seconds) *
      Duration.millisecondsPerSecond,
);

AdventureQuest _quest(
  AdventureKind kind, {
  int stage = 0,
  AdventureHours hours = AdventureHours.allDay,
  DateTime? growsUntil,
}) => AdventureQuest(
  serverSerial: kind.index + 1,
  kind: kind,
  hours: hours,
  stages: [stage],
  growsUntil: growsUntil,
);

void main() {
  final day = _at(2400 - 754);
  final night = _at(99);

  Future<void> show(
    WidgetTester tester,
    AdventureState adventure, {
    required DateTime now,
    int? needed = 6,
  }) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: AdventureView(
          adventure: adventure,
          level: 3,
          needed: needed,
          now: now,
        ),
      ),
    ),
  );

  testWidgets('level, progress and the time left until dark', (tester) async {
    await show(tester, const AdventureState(level: 3, done: 4), now: day);

    expect(find.text('3'), findsOneWidget);
    expect(find.text('4 / 6'), findsOneWidget);
    expect(find.text('Ban ngày'), findsOneWidget);
    expect(find.text('Tối sau 12:34'), findsOneWidget);
  });

  testWidgets('at night it counts down to daylight', (tester) async {
    await show(tester, const AdventureState(level: 3), now: night);

    expect(find.text('Ban đêm'), findsOneWidget);
    expect(find.text('Sáng sau 8:20'), findsOneWidget);
  });

  testWidgets('one row per quest, each with what it is doing', (tester) async {
    final adventure = AdventureState(
      level: 3,
      quests: [
        _quest(AdventureKind.conch, hours: AdventureHours.dayOnly),
        _quest(AdventureKind.deliver, hours: AdventureHours.nightOnly),
        _quest(
          AdventureKind.seed,
          stage: 2,
          growsUntil: day.add(const Duration(seconds: 41)),
        ),
        _quest(AdventureKind.rescue, stage: 2),
      ],
    );
    await show(tester, adventure, now: day);

    expect(find.text('Ốc Ma Thuật'), findsOneWidget);
    expect(find.text('Chỉ ban ngày'), findsOneWidget);
    expect(find.text('Làm được'), findsOneWidget);
    expect(find.text('Đưa Lệnh'), findsOneWidget);
    expect(find.text('Chờ trời tối (12:34)'), findsOneWidget);
    expect(find.text('Cây đang lớn (0:41)'), findsOneWidget);
    expect(find.text('Xong, chờ nhận thưởng'), findsOneWidget);
  });

  testWidgets('the refill countdown shows only while it is ahead', (
    tester,
  ) async {
    const base = AdventureState(level: 3);
    await show(
      tester,
      base.withNextQuestsAt(day.add(const Duration(hours: 5, minutes: 12))),
      now: day,
    );
    expect(find.text('Nhiệm vụ mới sau'), findsOneWidget);
    expect(find.text('05:12:00'), findsOneWidget);

    await show(
      tester,
      base.withNextQuestsAt(day.subtract(const Duration(seconds: 1))),
      now: day,
    );
    expect(find.text('Nhiệm vụ mới sau'), findsNothing);
  });

  testWidgets('an empty list says whether the level is full', (tester) async {
    await show(tester, const AdventureState(level: 3, done: 6), now: day);
    expect(
      find.text('Đủ nhiệm vụ của cấp này, chờ nhận thưởng cấp.'),
      findsOneWidget,
    );

    await show(tester, const AdventureState(level: 3, done: 2), now: day);
    expect(find.text('Chưa có nhiệm vụ.'), findsOneWidget);
  });

  testWidgets('without the table only the count is shown', (tester) async {
    await show(
      tester,
      const AdventureState(level: 3, done: 4),
      now: day,
      needed: null,
    );

    expect(find.text('4'), findsOneWidget);
    expect(find.text('4 / 6'), findsNothing);
  });
}
