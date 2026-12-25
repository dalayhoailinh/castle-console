import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/widgets/game_icon.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/tab_strip.dart';
import '../../domain/entities/account_state.dart';
import '../../domain/entities/army.dart';
import '../account_state_texts.dart';
import '../cubit/account_state_cubit.dart';
import 'data_parts.dart';

class ArmyTab extends StatelessWidget {
  final AccountStateCubit numbers;
  final GameTables tables;

  const ArmyTab({super.key, required this.numbers, required this.tables});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: numbers,
      builder: (context, state) {
        final army = state.army;
        if (army == const ArmyState()) {
          return const WaitingForData('Khởi động để xem quân đội.');
        }
        final soldiers = army.soldiers;
        final training = army.training;
        final hospital = army.hospital;
        final wall = army.wall;
        final defenders = state.defenderHeroIds;
        return TabStrip(
          tabs: [
            TabEntry(
              'Tường thành',
              DataPage(
                cards: [
                  DataCard(
                    title: 'Tường',
                    child: DataHint(
                      wall == null
                          ? notRead
                          : 'Độ bền ${thousands(wall.now)} / ${thousands(wall.max)}',
                    ),
                  ),
                  DataCard(
                    title: 'Anh hùng thủ thành',
                    child: DataHint(
                      defenders == null
                          ? 'Chưa nhận gói thủ thành.'
                          : defenders.isEmpty
                          ? 'Chưa đặt anh hùng nào.'
                          : [
                              for (final id in defenders)
                                AccountStateTexts.hero(tables, id),
                            ].join(' · '),
                    ),
                  ),
                ],
              ),
            ),
            TabEntry(
              'Lính',
              DataPage(
                cards: [
                  DataCard(
                    title: 'Lính trong thành (${_total(soldiers)})',
                    child: soldiers == null
                        ? const DataHint('Chưa nhận gói lính.')
                        : _troops(soldiers),
                  ),
                  DataCard(
                    title: 'Hàng luyện',
                    child: GridTable(
                      columns: const [
                        GridColumn('Lính', flex: 3),
                        GridColumn('Số lượng', flex: 2, numeric: true),
                        GridColumn('Xong lúc', flex: 2, numeric: true),
                      ],
                      rows: [
                        if (training != null && training.isBusy)
                          GridRow([
                            _name(training.kind, training.tier),
                            thousands(training.quantity),
                            shortDateTime(training.endsAt),
                          ]),
                      ],
                      empty: training == null
                          ? 'Chưa nhận gói hàng luyện.'
                          : 'Trống.',
                    ),
                  ),
                ],
              ),
            ),
            TabEntry(
              'Bẫy',
              DataPage(
                cards: [
                  DataCard(
                    title: 'Bẫy',
                    child: GridTable(
                      columns: const [
                        GridColumn('Mục', flex: 3),
                        GridColumn('Số lượng', flex: 2, numeric: true),
                      ],
                      rows: [
                        GridRow(['Bẫy', thousands(army.traps)]),
                        GridRow(['Bẫy hỏng', thousands(army.trapsDamaged)]),
                        GridRow([
                          'Bẫy đang sửa',
                          thousands(army.trapsRepairing),
                        ]),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            TabEntry(
              'Bệnh xá',
              DataPage(
                cards: [
                  DataCard(
                    title: 'Bệnh xá (${_total(hospital?.injured)})',
                    child: hospital == null
                        ? const DataHint('Chưa nhận gói bệnh xá.')
                        : _hospital(hospital),
                  ),
                ],
              ),
            ),
            TabEntry(
              'Hầm trú',
              DataPage(
                cards: [
                  DataCard(
                    title: 'Hầm trú',
                    child: DataHint(
                      'Lính trú ẩn: ${thousands(army.sheltered)}',
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  static String _total(SoldierGrid? grid) => grid == null
      ? notRead
      : thousands(grid.values.fold<int>(0, (a, b) => a + b));

  static List<(int, int)> _cells(Iterable<(int, int)> keys) =>
      keys.toSet().toList()..sort((a, b) {
        final byKind = a.$1.compareTo(b.$1);
        return byKind != 0 ? byKind : a.$2.compareTo(b.$2);
      });

  Widget _name(int kind, int tier) => IconName(
    icon: GameIcon.soldier(tables: tables, troop: kind, tier: tier),
    name: AccountStateTexts.soldier(tables, kind, tier),
  );

  Widget _troops(SoldierGrid grid) => GridTable(
    columns: const [
      GridColumn('Lính', flex: 3),
      GridColumn('Loại', flex: 2),
      GridColumn('Bậc', width: 50, numeric: true),
      GridColumn('Số lượng', flex: 2, numeric: true),
    ],
    rows: [
      for (final (kind, tier) in _cells(grid.keys))
        GridRow([
          _name(kind, tier),
          AccountStateTexts.troopKind(kind),
          '$tier',
          thousands(grid[(kind, tier)]),
        ]),
    ],
    empty: 'Không có lính trong thành.',
  );

  Widget _hospital(Hospital hospital) {
    final ends = hospital.healingEndsAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GridTable(
          columns: const [
            GridColumn('Lính', flex: 3),
            GridColumn('Bị thương', flex: 2, numeric: true),
            GridColumn('Đang chữa', flex: 2, numeric: true),
          ],
          rows: [
            for (final (kind, tier) in _cells([
              ...hospital.injured.keys,
              ...hospital.healing.keys,
            ]))
              GridRow([
                _name(kind, tier),
                thousands(hospital.injured[(kind, tier)] ?? 0),
                thousands(hospital.healing[(kind, tier)] ?? 0),
              ]),
          ],
          empty: 'Không có lính bị thương.',
        ),
        if (ends != null) ...[
          const SizedBox(height: 6),
          DataHint('Chữa xong lúc ${shortDateTime(ends)}'),
        ],
      ],
    );
  }
}
