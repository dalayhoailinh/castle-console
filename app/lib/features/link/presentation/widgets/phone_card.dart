import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../domain/vitals_book.dart';
import '../cubit/phone_cubit.dart';
import '../link_texts.dart';

class PhoneCard extends StatelessWidget {
  static const _shownExits = 3;

  final PhoneState state;
  final VoidCallback onSettings;

  const PhoneCard({super.key, required this.state, required this.onSettings});

  @override
  Widget build(BuildContext context) {
    final book = state.vitals;
    final exits = VitalsBook.exits(book).reversed.take(_shownExits);
    return Card(
      child: Column(
        children: [
          if (book.lastOrNull case final now?)
            ListTile(
              leading: const Icon(Icons.phone_android_rounded),
              title: const Text('Điện thoại này'),
              subtitle: Text(
                [
                  LinkTexts.vitals(now),
                  ?LinkTexts.drain(book),
                  for (final e in exits)
                    'App tắt ${shortDateTime(e.at)}: ${e.reason}',
                ].join('\n'),
              ),
            ),
          if (state.samsung)
            ListTile(
              leading: const Icon(Icons.bedtime_off_rounded),
              title: const Text('Không cho Samsung ru ngủ app'),
              subtitle: const Text(
                'Cài đặt > Pin > Giới hạn sử dụng nền > Ứng dụng không bao '
                'giờ ngủ: thêm "Canh thành". Hoặc bấm vào đây, chọn Pin, rồi '
                '"Không hạn chế".',
              ),
              onTap: onSettings,
            )
          else if (book.isEmpty)
            const Padding(
              padding: EdgeInsets.all(Gap.l),
              child: Text('Chưa có số đo của điện thoại này'),
            ),
        ],
      ),
    );
  }
}
