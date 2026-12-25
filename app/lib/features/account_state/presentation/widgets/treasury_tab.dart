import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/format.dart';
import '../../domain/entities/account_state.dart';
import '../../domain/entities/social.dart';
import '../cubit/account_state_cubit.dart';
import 'data_parts.dart';

class TreasuryTab extends StatelessWidget {
  static const _thirtyDays = 3; // deposit kind of the real sample

  final AccountStateCubit numbers;

  const TreasuryTab({super.key, required this.numbers});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: numbers,
      builder: (context, state) {
        final s = state.social;
        if (s == const SocialState()) {
          return const WaitingForData('Khởi động để xem Kho Báu.');
        }
        final crypt = s.crypt;
        final deposited = crypt?.depositedAt;
        return DataPage(
          tiles: [
            StatTile(
              'Ngọc ở Kho Báu',
              thousands(crypt?.gems),
              Icons.savings_rounded,
            ),
          ],
          cards: [
            DataCard(
              title: 'Kho Báu',
              child: GridTable(
                columns: const [
                  GridColumn('Mục', flex: 2),
                  GridColumn('Giá trị', flex: 3, numeric: true),
                ],
                rows: [
                  GridRow(['Ngọc đang gửi', thousands(crypt?.gems)]),
                  if (deposited != null) ...[
                    GridRow(['Gửi lúc', shortDateTime(deposited)]),
                    GridRow([
                      crypt!.kind == _thirtyDays
                          ? 'Gói 30 ngày, đáo hạn'
                          : 'Gói loại ${crypt.kind}',
                      crypt.kind == _thirtyDays
                          ? shortDateTime(
                              deposited.add(const Duration(days: 30)),
                            )
                          : notRead,
                    ]),
                  ],
                ],
                empty: 'Chưa nhận gói Kho Báu.',
              ),
            ),
          ],
        );
      },
    );
  }
}
