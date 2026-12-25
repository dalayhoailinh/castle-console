import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/widgets/game_icon.dart';
import '../../domain/entities/account_state.dart';
import '../account_state_texts.dart';
import '../cubit/account_state_cubit.dart';
import 'data_parts.dart';

enum GrowthPart { talents, heroes }

class GrowthTab extends StatelessWidget {
  final GrowthPart part;
  final AccountStateCubit numbers;
  final GameTables tables;

  const GrowthTab({
    super.key,
    required this.part,
    required this.numbers,
    required this.tables,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: numbers,
      builder: (context, state) => switch (part) {
        GrowthPart.talents => _talents(state),
        GrowthPart.heroes => _heroes(state),
      },
    );
  }

  Widget _talents(AccountState state) {
    final talents = state.talents;
    if (talents == null) {
      return const WaitingForData('Khởi động để xem thiên phú.');
    }
    final ids = talents.levels.keys.toList()..sort();
    return DataPage(
      wideCards: [
        DataCard(
          title: 'Thiên phú',
          trailing: DataHint('Điểm còn lại: ${talents.unspent}'),
          child: GridTable(
            columns: const [
              GridColumn('Thiên phú', flex: 4),
              GridColumn('Điểm hiện tại', width: 120, numeric: true),
              GridColumn('Điểm tối đa', width: 120, numeric: true),
            ],
            rows: [
              for (final id in ids)
                GridRow([
                  IconName(
                    icon: GameIcon(tables: tables, kind: 'talent', id: id),
                    name: AccountStateTexts.talent(tables, id),
                  ),
                  '${talents.levels[id]}',
                  '${tables.talentMaxLevels[id] ?? ''}',
                ]),
            ],
          ),
        ),
      ],
    );
  }

  Widget _heroes(AccountState state) {
    final heroes = state.heroes;
    if (heroes == null) {
      return const WaitingForData('Khởi động để xem anh hùng.');
    }
    final sorted = [...heroes]
      ..sort((a, b) {
        final byLevel = b.level.compareTo(a.level);
        return byLevel != 0 ? byLevel : b.star.compareTo(a.star);
      });
    return DataPage(
      wideCards: [
        DataCard(
          title: 'Anh hùng',
          trailing: DataHint('${heroes.length} anh hùng'),
          child: GridTable(
            columns: const [
              GridColumn('Tên anh hùng', flex: 4),
              GridColumn('Cấp', width: 60, numeric: true),
              GridColumn('Sao', width: 60, numeric: true),
              GridColumn('Cường hoá', width: 90, numeric: true),
              GridColumn('Trang bị', width: 80, numeric: true),
              GridColumn('Kỹ năng', width: 110, numeric: true),
            ],
            rows: [
              for (final hero in sorted)
                GridRow([
                  IconName(
                    icon: GameIcon(
                      tables: tables,
                      kind: 'hero',
                      id: hero.heroId,
                    ),
                    name: AccountStateTexts.hero(tables, hero.heroId),
                  ),
                  '${hero.level}',
                  '${hero.star}',
                  '${hero.enhance}',
                  '${hero.equipped} / 6',
                  hero.skills.join(' / '),
                ]),
            ],
          ),
        ),
      ],
    );
  }
}
