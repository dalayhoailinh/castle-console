import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../account_state/domain/entities/account_state.dart';
import '../../../account_state/presentation/account_state_texts.dart';
import '../../../account_state/presentation/widgets/data_parts.dart';
import '../../domain/cargo_summary.dart';
import '../../domain/entities/cargo_trade.dart';
import '../cubit/ledger_cubit.dart';

class CargoLedger extends StatelessWidget {
  static const recent = 10;

  final LedgerCubit ledger;
  final GameTables tables;

  const CargoLedger({super.key, required this.ledger, required this.tables});

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<LedgerCubit, List<CargoTrade>>(
    bloc: ledger,
    builder: (context, trades) {
      final now = DateTime.now();
      final today = CargoSummary.of(
        trades,
        tables,
        DateTime(now.year, now.month, now.day),
      );
      final week = CargoSummary.of(
        trades,
        tables,
        DateTime(now.year, now.month, now.day - 6),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Gap.s,
        children: [
          Text('Sổ đổi hàng', style: Theme.of(context).textTheme.titleSmall),
          if (trades.isEmpty)
            const Text('Chưa có lần đổi nào được ghi')
          else ...[
            Text(
              'Hôm nay ${today.trades} lần, lời quy Vàng '
              '${signedThousands(today.profitGold.round())} · '
              '7 ngày ${week.trades} lần, '
              '${signedThousands(week.profitGold.round())}',
            ),
            _Totals(today: today, week: week),
            if (week.items.isNotEmpty)
              Text(
                'Món khác nhận trong 7 ngày: ${[for (final MapEntry(key: item, value: count) in week.items.entries) '${AccountStateTexts.item(tables, item)} x$count'].join(', ')}',
              ),
            for (final trade in trades.reversed.take(recent))
              Text(
                '${shortDateTime(trade.at)} · '
                '${AccountStateTexts.cargo(tables, trade.offer)}',
              ),
          ],
        ],
      );
    },
  );
}

class _Totals extends StatelessWidget {
  final CargoSummary today;
  final CargoSummary week;

  const _Totals({required this.today, required this.week});

  @override
  Widget build(BuildContext context) => GridTable(
    columns: const [
      GridColumn('Tài nguyên', flex: 2),
      GridColumn('Trả hôm nay', flex: 2, numeric: true),
      GridColumn('Nhận', flex: 2, numeric: true),
      GridColumn('Ròng', flex: 2, numeric: true),
      GridColumn('Trả 7 ngày', flex: 2, numeric: true),
      GridColumn('Nhận', flex: 2, numeric: true),
      GridColumn('Ròng', flex: 2, numeric: true),
    ],
    rows: [
      for (final kind in ResourceKind.values)
        if (week.paid.containsKey(kind) || week.received.containsKey(kind))
          GridRow([
            AccountStateTexts.resource(kind),
            for (final sum in [today, week]) ...[
              thousands(sum.paid[kind] ?? 0),
              thousands(sum.received[kind] ?? 0),
              signedThousands(
                (sum.received[kind] ?? 0) - (sum.paid[kind] ?? 0),
              ),
            ],
          ]),
    ],
  );
}
