import 'package:flutter/material.dart';

import '../../domain/entities/account_settings.dart';
import '../cubit/settings_cubit.dart';
import 'draft_builder.dart';
import 'settings_cells.dart';

const _onlyFree =
    'App chỉ dùng lượt miễn phí của ngày, không tiêu Sao Thánh hay Xu May Mắn';

class FreeTurnsPage extends StatelessWidget {
  final SettingsCubit settings;

  const FreeTurnsPage({super.key, required this.settings});

  @override
  Widget build(BuildContext context) => DraftBuilder(
    settings: settings,
    builder: (context, s) {
      Widget flag(BoolSetting setting) => FlagCell.of(
        setting: setting,
        value: s.flag(setting),
        onChanged: (value) => settings.setFlag(setting, value),
      );
      return SettingsPage(
        groups: [
          SettingsGroup(
            title: 'Mê Hồn Trận',
            cells: [
              flag(BoolSetting.labyrinth),
              const FlagCell.fixed('Chỉ dùng lượt miễn phí', _onlyFree),
            ],
          ),
          SettingsGroup(
            title: 'Tài Phiệt',
            cells: [
              flag(BoolSetting.tycoon),
              const FlagCell.fixed('Chỉ dùng lượt miễn phí', _onlyFree),
            ],
          ),
        ],
      );
    },
  );
}
