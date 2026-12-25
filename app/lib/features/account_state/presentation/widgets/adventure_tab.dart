import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../domain/entities/account_state.dart';
import '../../domain/entities/adventure.dart';
import '../adventure_texts.dart';
import '../cubit/account_state_cubit.dart';
import 'data_parts.dart';

class AdventureTab extends StatelessWidget {
  final AccountStateCubit numbers;
  final GameTables tables;

  const AdventureTab({super.key, required this.numbers, required this.tables});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: numbers,
      buildWhen: (before, after) => before.adventure != after.adventure,
      builder: (context, state) {
        final adventure = state.adventure;
        final level = adventure.level;
        if (level == null) {
          return const DataHint('Khởi động để xem Nhật ký phiêu lưu.');
        }
        return EverySecond(
          builder: (now) => AdventureView(
            adventure: adventure,
            level: level,
            needed: tables.adventureQuests[level],
            now: adventure.serverTime(now),
          ),
        );
      },
    );
  }
}

class AdventureView extends StatelessWidget {
  final AdventureState adventure;
  final int level;
  final int? needed;
  final DateTime now;

  const AdventureView({
    super.key,
    required this.adventure,
    required this.level,
    required this.needed,
    required this.now,
  });

  @override
  Widget build(BuildContext context) {
    final needed = this.needed;
    final levelFull = needed != null && adventure.done >= needed;
    final nextQuestsAt = adventure.nextQuestsAt;
    final isNight = AdventureDay.isNight(now);
    final untilShift = AdventureTexts.short(AdventureDay.untilShift(now));
    return ListView(
      padding: const EdgeInsets.all(Gap.l),
      children: [
        StatStrip([
          StatTile('Cấp phiêu lưu', '$level', Icons.auto_stories_rounded),
          StatTile(
            'Đã xong',
            needed == null
                ? '${adventure.done}'
                : '${adventure.done} / $needed',
            Icons.task_alt_rounded,
          ),
          if (isNight)
            StatTile('Ban đêm', 'Sáng sau $untilShift', Icons.dark_mode_rounded)
          else
            StatTile(
              'Ban ngày',
              'Tối sau $untilShift',
              Icons.light_mode_rounded,
            ),
          if (nextQuestsAt != null && nextQuestsAt.isAfter(now))
            StatTile(
              'Nhiệm vụ mới sau',
              countdown(nextQuestsAt.difference(now)),
              Icons.schedule_rounded,
            ),
        ]),
        const SizedBox(height: Gap.l),
        DataCard(
          title: 'Nhiệm vụ',
          child: GridTable(
            columns: const [
              GridColumn('Nhiệm vụ', flex: 3),
              GridColumn('Giờ làm', flex: 2),
              GridColumn('Trạng thái', flex: 4),
            ],
            empty: levelFull
                ? 'Đủ nhiệm vụ của cấp này, chờ nhận thưởng cấp.'
                : 'Chưa có nhiệm vụ.',
            rows: [
              for (final quest in adventure.quests)
                GridRow([
                  AdventureTexts.kind(quest.kind),
                  AdventureTexts.hours(quest.hours),
                  AdventureTexts.status(quest.statusAt(now), quest.hours),
                ]),
            ],
          ),
        ),
      ],
    );
  }
}
