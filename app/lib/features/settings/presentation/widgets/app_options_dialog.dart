import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../account_state/presentation/widgets/data_parts.dart';
import '../../domain/entities/account_settings.dart';
import '../cubit/settings_cubit.dart';
import 'draft_builder.dart';
import 'settings_cells.dart';

Future<void> showAppOptions(BuildContext context, SettingsCubit settings) =>
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: AppOptions(settings: settings),
        ),
      ),
    );

class AppOptions extends StatelessWidget {
  final SettingsCubit settings;

  const AppOptions({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    return DraftBuilder(
      settings: settings,
      builder: (context, s) {
        Widget flag(BoolSetting setting) => FlagCell.of(
          setting: setting,
          value: s.flag(setting),
          onChanged: (value) => settings.setFlag(setting, value),
        );
        Widget number(IntSetting setting) => NumberCell.of(
          setting: setting,
          value: s.number(setting),
          onChanged: (value) => settings.setNumber(setting, value),
        );
        return Padding(
          padding: const EdgeInsets.all(Gap.l),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Kết nối, cảnh báo, gửi thật',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: Gap.m),
              flag(BoolSetting.sendActions),
              const DataHint(
                'Không dùng ngọc, không mua gì: chỉ dùng đồ có sẵn trong túi, '
                'rút quân và xin bang giúp.',
              ),
              const SizedBox(height: Gap.m),
              flag(BoolSetting.autoReconnect),
              number(IntSetting.reconnectSeconds),
              number(IntSetting.otherLoginSeconds),
              const DataHint(
                'Bị thiết bị khác đăng nhập rồi app nối lại thì app giành lại phiên: '
                'muốn chơi tay thì bấm Dừng trước.',
              ),
              number(IntSetting.restartAfterStopMinutes),
              const DataHint(
                'Đang mở game trên máy này thì app đợi game tắt rồi mới chạy lại. '
                'Chơi trên điện thoại lâu hơn thì tăng số phút, hoặc để 0.',
              ),
              const SizedBox(height: Gap.m),
              flag(BoolSetting.openGameForLogin),
              const DataHint(
                'App tự mở game bằng đúng tài khoản này, chờ vào thành và tải '
                'xong rồi tắt game, lấy token và phiên bản mới rồi đăng nhập lại. '
                'Lần lượt từng tài khoản, đừng chơi tay lúc đó. Cần chơi tài '
                'khoản này bằng record_game một lần trước.',
              ),
              const SizedBox(height: Gap.m),
              number(IntSetting.shieldWarnMinutes),
              const SizedBox(height: Gap.m),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Đóng'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
