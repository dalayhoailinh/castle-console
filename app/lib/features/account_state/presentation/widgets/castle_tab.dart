import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/widgets/game_icon.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/building_upgrade.dart';
import '../../domain/entities/account_state.dart';
import '../../domain/furniture.dart';
import '../account_state_texts.dart';
import '../cubit/account_state_cubit.dart';
import 'data_parts.dart';

class CastleTab extends StatelessWidget {
  final AccountStateCubit numbers;
  final GameTables tables;

  const CastleTab({super.key, required this.numbers, required this.tables});

  List<String> _upgradeCells(AccountState state, Building building) {
    final upgrade = BuildingUpgrade.next(tables, state, building);
    if (upgrade == null) return const ['', '', ''];
    return [
      AccountStateTexts.levelTime(upgrade.toLevel, upgrade.cost),
      AccountStateTexts.levelCost(upgrade.cost),
      AccountStateTexts.upgradeMissing(tables, upgrade),
    ];
  }

  String _furnitureCell(AccountState state, Building building) {
    final (done, open) = Furniture.progress(tables, state, building);
    return open == 0 ? '' : '$done/$open';
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: numbers,
      builder: (context, state) {
        final buildings = state.buildings;
        if (buildings == null) {
          return const WaitingForData('Khởi động để xem công trình.');
        }
        final sorted = [...buildings]
          ..sort((a, b) {
            final byKind = a.buildId.compareTo(b.buildId);
            if (byKind != 0) return byKind;
            final byX = a.x.compareTo(b.x);
            return byX != 0 ? byX : a.y.compareTo(b.y);
          });
        final queues = state.buildQueues;
        final busy = {
          for (final q in queues)
            if (q.isBusy) (q.x, q.y): q,
        };
        final tint = Theme.of(context).colorScheme.primaryContainer;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(Gap.l),
              child: DataHint(
                'Hàng xây đang chạy: ${busy.length} / ${queues.isEmpty ? 2 : queues.length}',
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Gap.l, 0, Gap.l, Gap.l),
                child: LazyGridCard(
                  title: 'Công trình',
                  trailing: DataHint('${buildings.length} nhà'),
                  columns: const [
                    GridColumn('Loại', flex: 3),
                    GridColumn('Vị trí', width: 90),
                    GridColumn('Cấp', width: 60, numeric: true),
                    GridColumn('Nội thất', width: 70, numeric: true),
                    GridColumn('Thời gian', flex: 3),
                    GridColumn('Cấp tiếp · thời gian gốc', flex: 3),
                    GridColumn('Chi phí', flex: 4),
                    GridColumn('Còn thiếu', flex: 4),
                  ],
                  rows: [
                    for (final b in sorted)
                      GridRow([
                        IconName(
                          icon: GameIcon.building(
                            tables: tables,
                            buildId: b.buildId,
                            level: b.level,
                          ),
                          name: AccountStateTexts.building(tables, b.buildId),
                        ),
                        '${b.x}, ${b.y}',
                        '${b.level}',
                        _furnitureCell(state, b),
                        switch (busy[(b.x, b.y)]) {
                          final q? => AccountStateTexts.queue(q),
                          null => '',
                        },
                        ..._upgradeCells(state, b),
                      ], tint: busy.containsKey((b.x, b.y)) ? tint : null),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
