import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/widgets/game_icon.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../domain/entities/account_state.dart';
import '../../domain/research_upgrade.dart';
import '../account_state_texts.dart';
import '../cubit/account_state_cubit.dart';
import 'data_parts.dart';

class ResearchTab extends StatefulWidget {
  final AccountStateCubit numbers;
  final GameTables tables;

  const ResearchTab({super.key, required this.numbers, required this.tables});

  @override
  State<ResearchTab> createState() => _ResearchTabState();
}

class _ResearchTabState extends State<ResearchTab> {
  int? _group;

  List<String> _upgradeCells(AccountState state, int id) {
    final upgrade = ResearchUpgrade.next(widget.tables, state, id);
    if (upgrade == null) return const ['', '', ''];
    return [
      AccountStateTexts.levelTime(upgrade.toLevel, upgrade.level.cost),
      AccountStateTexts.levelCost(upgrade.level.cost),
      AccountStateTexts.researchMissing(widget.tables, upgrade),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final tables = widget.tables;
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: widget.numbers,
      builder: (context, state) {
        final research = state.research;
        if (research == null) {
          return const WaitingForData('Khởi động để xem nghiên cứu.');
        }
        final byGroup = <int, List<int>>{};
        for (final id in research.levels.keys) {
          byGroup.putIfAbsent(tables.researchKinds[id] ?? 0, () => []).add(id);
        }
        final groups = byGroup.keys.toList()..sort();
        if (groups.isEmpty) return const WaitingForData('Chưa có nghiên cứu.');
        final group = groups.contains(_group) ? _group! : groups.first;
        final ids = byGroup[group]!..sort();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(Gap.l),
              child: Wrap(
                spacing: Gap.l,
                runSpacing: Gap.s,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  CompactDropdown<int>(
                    value: group,
                    width: 220,
                    entries: [
                      for (final g in groups)
                        (g, AccountStateTexts.researchGroup(tables, g)),
                    ],
                    onChanged: (g) => setState(() => _group = g),
                  ),
                  DataHint(
                    research.isBusy
                        ? 'Đang nghiên cứu: ${AccountStateTexts.research(tables, research.runningId)}'
                        : 'Không có nghiên cứu đang chạy',
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Gap.l, 0, Gap.l, Gap.l),
                child: LazyGridCard(
                  title: AccountStateTexts.researchGroup(tables, group),
                  trailing: DataHint('${ids.length} mục'),
                  columns: const [
                    GridColumn('Tên', flex: 4),
                    GridColumn('Cấp', width: 60, numeric: true),
                    GridColumn('Cấp tối đa', width: 90, numeric: true),
                    GridColumn('Thời gian', width: 120, numeric: true),
                    GridColumn('Cấp tiếp · thời gian gốc', flex: 3),
                    GridColumn('Chi phí', flex: 4),
                    GridColumn('Còn thiếu', flex: 4),
                  ],
                  rows: [
                    for (final id in ids)
                      GridRow([
                        IconName(
                          icon: GameIcon(
                            tables: tables,
                            kind: 'research',
                            id: id,
                          ),
                          name: AccountStateTexts.research(tables, id),
                        ),
                        '${research.levels[id]}',
                        '${tables.researchMaxLevels[id] ?? ''}',
                        research.isBusy && research.runningId == id
                            ? shortDateTime(research.endsAt)
                            : '',
                        ..._upgradeCells(state, id),
                      ]),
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
