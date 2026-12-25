import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:app/features/settings/presentation/widgets/target_table.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('targets round-trip through the file; zero means none', () {
    final settings = const AccountSettings()
        .withTargets(TargetSetting.research, {39: 8, 40: 0})
        .withTargets(TargetSetting.buildings, {TargetKeys.cell(-3, 5): 21});
    final back = AccountSettings.fromJson(settings.toJson());
    expect(back.targets(TargetSetting.research), {39: 8});
    expect(back.targets(TargetSetting.buildings), {TargetKeys.cell(-3, 5): 21});
    expect(back, settings);
    expect(TargetKeys.cellOf(TargetKeys.cell(-3, 5)), (-3, 5));
    expect(TargetKeys.troopOf(TargetKeys.troop(2, 3)), (2, 3));
    expect(
      AccountSettings.fromJson({
        'research': {'x': 1, '7': 'a', '8': 2},
      }).targets(TargetSetting.research),
      {8: 2},
    );
  });

  testWidgets('type a target, set the maximum, search by name', (tester) async {
    var targets = <int, int>{};
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => SingleChildScrollView(
              child: TargetTable(
                title: 'Mục tiêu nghiên cứu',
                rows: const [
                  TargetRow(
                    key: 1,
                    name: 'Tốc độ Xây dựng',
                    current: 3,
                    max: 10,
                  ),
                  TargetRow(key: 2, name: 'Thu Hoạch Gỗ I', current: 0, max: 5),
                ],
                targets: targets,
                onChanged: (value) => setState(() => targets = value),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Hiện tại'), findsOneWidget);
    expect(find.text('Mục tiêu nghiên cứu'), findsOneWidget);
    expect(find.text('Mục tiêu'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(1), '7');
    await tester.pump();
    expect(targets, {1: 7});

    await tester.enterText(find.byType(TextField).at(2), '99');
    await tester.pump();
    expect(targets[2], 5, reason: 'not above the maximum');

    await tester.tap(find.byTooltip('Đặt tối đa').first);
    await tester.pump();
    expect(targets[1], 10);

    await tester.enterText(find.byType(TextField).first, 'gỗ');
    await tester.pump();
    expect(find.text('Tốc độ Xây dựng'), findsNothing);
    expect(find.text('Thu Hoạch Gỗ I'), findsOneWidget);

    await tester.tap(find.text('Xoá mục tiêu'));
    await tester.pump();
    expect(targets, {1: 10, 2: 0}, reason: 'only the rows shown');
  });
}
