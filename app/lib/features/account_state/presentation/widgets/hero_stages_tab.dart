import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/tab_strip.dart';
import '../../domain/entities/account_state.dart';
import '../../domain/entities/hero_stages.dart';
import '../account_state_texts.dart';
import '../cubit/account_state_cubit.dart';
import 'data_parts.dart';

class HeroStagesTab extends StatelessWidget {
  final AccountStateCubit numbers;
  final GameTables tables;

  const HeroStagesTab({super.key, required this.numbers, required this.tables});

  @override
  Widget build(BuildContext context) => TabStrip(
    tabs: [
      TabEntry(
        'Bình Thường',
        _StageTable(
          numbers: numbers,
          tables: tables,
          mode: HeroStages.normalMode,
        ),
      ),
      TabEntry(
        'Ưu Việt',
        _StageTable(
          numbers: numbers,
          tables: tables,
          mode: HeroStages.eliteMode,
        ),
      ),
    ],
  );
}

class _StageTable extends StatelessWidget {
  final AccountStateCubit numbers;
  final GameTables tables;
  final int mode;

  const _StageTable({
    required this.numbers,
    required this.tables,
    required this.mode,
  });

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<AccountStateCubit, AccountState>(
        bloc: numbers,
        builder: (context, state) {
          final stages = state.heroStages;
          if (stages == null) {
            return const WaitingForData('Khởi động để xem Sàn Đấu Anh Hùng.');
          }
          final elite = mode == HeroStages.eliteMode;
          final limit = tables.vipEliteRuns[state.vipLevel];
          final rows = [
            for (final stage in tables.heroStages.values)
              if (stage.mode == mode) stage,
          ]..sort((a, b) => a.point.compareTo(b.point));
          final tint = Theme.of(context).colorScheme.primaryContainer;
          return Padding(
            padding: const EdgeInsets.all(Gap.l),
            child: LazyGridCard(
              title: elite ? 'Ưu Việt' : 'Bình Thường',
              trailing: DataHint(
                'STA: ${stages.staminaNow(DateTime.now())} (+1 / 6 phút) · '
                'đã qua ${elite ? stages.eliteReached : stages.normalReached}'
                ' / ${rows.length}',
              ),
              columns: [
                const GridColumn('Chương', flex: 4),
                const GridColumn('Ải', flex: 4),
                const GridColumn('Trạng Thái', width: 90),
                const GridColumn('Sao', width: 50, numeric: true),
                const GridColumn('STA', width: 50, numeric: true),
                if (elite) const GridColumn('Lượt', width: 120),
                if (elite) const GridColumn('Huy chương', flex: 3),
                const GridColumn('Đồ rơi', flex: 6),
              ],
              rows: [
                for (final stage in rows)
                  GridRow([
                    AccountStateTexts.heroChapter(tables, stage.chapter),
                    AccountStateTexts.heroStage(stage),
                    stages.passed(mode, stage.point) ? 'Đã Qua' : '',
                    stage.starred ? '${stages.stars(mode, stage.point)}' : '',
                    '${stage.stamina}',
                    if (elite)
                      AccountStateTexts.eliteRuns(
                        stages.runs(stage.point),
                        limit,
                      ),
                    if (elite)
                      switch (tables.heroMedals[stage.medal]) {
                        final hero? => AccountStateTexts.hero(tables, hero),
                        null => '',
                      },
                    [
                      for (final item in stage.items)
                        AccountStateTexts.item(tables, item),
                    ].join(', '),
                  ], tint: stages.passed(mode, stage.point) ? null : tint),
              ],
            ),
          );
        },
      );
}
