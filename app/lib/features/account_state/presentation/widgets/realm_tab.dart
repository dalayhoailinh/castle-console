import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../domain/entities/account_state.dart';
import '../../domain/entities/realm.dart';
import '../account_state_texts.dart';
import '../cubit/account_state_cubit.dart';
import 'data_parts.dart';

class RealmTab extends StatelessWidget {
  final AccountStateCubit numbers;
  final GameTables tables;

  const RealmTab({super.key, required this.numbers, required this.tables});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: numbers,
      buildWhen: (before, after) => before.realm != after.realm,
      builder: (context, state) {
        final realm = state.realm;
        final monster = realm.monster;
        if (monster == null && realm.openUntil == null) {
          return const DataHint('Khởi động để xem Cõi ảo ảnh.');
        }
        return ListView(
          padding: const EdgeInsets.all(Gap.l),
          children: [
            StatStrip([
              _accessTile(realm, DateTime.now()),
              if (monster != null && monster.isSummoned) ...[
                StatTile(
                  'Quái',
                  AccountStateTexts.monster(tables, monster.id),
                  Icons.pets_rounded,
                ),
                StatTile('Cấp', '${monster.level}', Icons.stairs_rounded),
                StatTile(
                  'Máu',
                  '${monster.hpPercent.toStringAsFixed(2)} %',
                  Icons.favorite_rounded,
                  warn: monster.isDead,
                ),
                StatTile(
                  'Săn tự động còn',
                  '${monster.autoHits} đòn',
                  Icons.autorenew_rounded,
                ),
              ],
            ]),
            const SizedBox(height: Gap.l),
            DataCard(
              title: 'Đội săn đã lưu',
              child: realm.team.isEmpty
                  ? const DataHint('Chưa săn trong Cõi ảo ảnh.')
                  : Text(
                      [
                        for (final id in realm.team)
                          tables.heroNames[id] ?? 'Anh hùng $id',
                      ].join(' · '),
                    ),
            ),
          ],
        );
      },
    );
  }

  StatTile _accessTile(RealmState realm, DateTime now) {
    final until = realm.openUntil;
    if (until == null || !realm.isOpen(now)) {
      return const StatTile('Cõi ảo ảnh', 'Chưa mở', Icons.lock_rounded);
    }
    return StatTile(
      'Mở đến',
      shortDateTime(until),
      Icons.lock_open_rounded,
      warn: until.difference(now) < const Duration(days: 1),
    );
  }
}
