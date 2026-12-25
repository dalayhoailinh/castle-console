import 'dart:async';
import 'dart:io';

import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/quests.dart';
import 'package:app/features/ledger/data/ledger_file_store.dart';
import 'package:app/features/ledger/domain/cargo_summary.dart';
import 'package:app/features/ledger/domain/entities/cargo_trade.dart';
import 'package:app/features/ledger/presentation/cubit/ledger_cubit.dart';
import 'package:app/features/ledger/presentation/widgets/cargo_ledger.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const tables = GameTables(resourceItems: {1019: (0, 500000)});

const foodForStone = CargoOffer(
  item: 1019,
  count: 6,
  pay: ResourceKind.stone,
  payAmount: 1399000,
  stars: 1,
);
const speedupsForGold = CargoOffer(
  item: 1082,
  count: 4,
  pay: ResourceKind.gold,
  payAmount: 2000000,
  stars: 3,
);

final ship = CargoShip(
  offers: const [speedupsForGold, foodForStone],
  traded: 0,
  resetAt: DateTime(2026, 12, 8),
);

void main() {
  late Directory folder;
  late LedgerFileStore store;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('ledger');
    store = LedgerFileStore(folder);
  });
  tearDown(() => folder.deleteSync(recursive: true));

  test('totals: paid, received, other items, gain in gold', () {
    final today = DateTime(2026, 12, 7);
    final sum = CargoSummary.of(
      [
        CargoTrade(DateTime(2026, 11, 1), foodForStone),
        CargoTrade(today, foodForStone),
        CargoTrade(today, speedupsForGold),
      ],
      tables,
      today,
    );
    expect(sum.trades, 2);
    expect(sum.paid, {ResourceKind.stone: 1399000, ResourceKind.gold: 2000000});
    expect(sum.received, {ResourceKind.food: 3000000});
    expect(sum.items, {1082: 4});
    expect(sum.profitGold, closeTo(141116 + 2000000, 1));
  });

  test('a broken line is left out', () async {
    await store.addCargo(7, CargoTrade(DateTime(2026, 12, 7), foodForStone));
    File([folder.path, '7', 'cargo.jsonl'].join(Platform.pathSeparator))
        .writeAsStringSync('{"at":\n', mode: FileMode.append);
    expect(await store.cargo(7), hasLength(1));
  });

  testWidgets('the page shows totals and the last trades', (tester) async {
    final cubit = LedgerCubit(
      userId: 7,
      store: store,
      changes: const Stream.empty(),
      ship: () => null,
    );
    cubit.emit([CargoTrade(DateTime.now(), foodForStone)]);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CargoLedger(ledger: cubit, tables: tables),
        ),
      ),
    );
    expect(find.textContaining('Hôm nay 1 lần'), findsOneWidget);
    expect(find.text('+3,000,000'), findsNWidgets(2));
    expect(find.text('3,000,000'), findsNWidgets(2));
  });
}
