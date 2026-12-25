import 'package:app/core/theme/app_theme.dart';
import 'package:app/features/link/domain/entities/pairing.dart';
import 'package:app/features/link/domain/entities/phone_self.dart';
import 'package:app/features/link/domain/repositories/link_door.dart';
import 'package:app/features/link/presentation/cubit/link_door_cubit.dart';
import 'package:app/features/link/presentation/widgets/link_dialog.dart';
import 'package:app/features/link/presentation/widgets/qr_code_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _Door implements LinkDoor {
  var taken = false;
  var isOpen = false;
  String? url;

  @override
  Future<bool> wasOpen() async => false;

  @override
  Future<void> open() async {
    if (taken) throw const LinkDoorException('cổng đang bị dùng');
    isOpen = true;
  }

  @override
  Future<void> close() async => isOpen = false;

  @override
  Future<Pairing> pairing() async => Pairing(
    key: List.filled(Pairing.keyBytes, 1),
    addresses: const ['192.168.1.5:47811'],
    publicUrl: url,
  );

  @override
  Future<void> newKey() async {}

  @override
  DateTime? lastVisit;

  @override
  PhoneSelf? phone;

  @override
  Future<String?> publicUrl() async => url;
}

void main() {
  Future<_Door> show(WidgetTester tester, _Door door) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: BlocProvider(
            create: (_) => LinkDoorCubit(door),
            child: const LinkPanel(),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    return door;
  }

  testWidgets('opened: the code shows, with the command still missing', (
    tester,
  ) async {
    final door = await show(tester, _Door());
    expect(door.isOpen, isTrue);
    expect(find.byType(QrCodeView), findsOneWidget);
    expect(find.text(LinkPanel.tunnelCommand), findsOneWidget);
  });

  testWidgets('with a tunnel the command is gone', (tester) async {
    await show(tester, _Door()..url = 'https://pc.example.ts.net');
    expect(find.text(LinkPanel.tunnelCommand), findsNothing);
    expect(find.textContaining('xem được qua Internet'), findsOneWidget);
  });

  testWidgets('a phone that could not guard is named', (tester) async {
    await show(
      tester,
      _Door()..phone = const PhoneSelf(enabled: true, send: true, ready: false),
    );
    expect(find.textContaining('CHƯA canh được'), findsOneWidget);
  });

  testWidgets('a taken port: the switch stays off and says why', (
    tester,
  ) async {
    await show(tester, _Door()..taken = true);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(find.textContaining('cổng đang bị dùng'), findsOneWidget);
    expect(find.byType(QrCodeView), findsNothing);
  });
}
