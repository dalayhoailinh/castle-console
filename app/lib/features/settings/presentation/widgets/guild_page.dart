import 'package:flutter/material.dart';

import '../../domain/entities/account_settings.dart';
import '../cubit/settings_cubit.dart';
import 'draft_builder.dart';
import 'settings_cells.dart';

class GuildSettingsPage extends StatelessWidget {
  final SettingsCubit settings;

  const GuildSettingsPage({super.key, required this.settings});

  @override
  Widget build(BuildContext context) => DraftBuilder(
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
      return SettingsPage(
        groups: [
          SettingsGroup(
            title: 'Bang Hội',
            cells: [
              flag(BoolSetting.helpOthers),
              flag(BoolSetting.requestHelp),
              flag(BoolSetting.openGuildGifts),
              flag(BoolSetting.slowHelp),
              number(IntSetting.helpCheckSeconds),
              number(IntSetting.giftCheckSeconds),
            ],
          ),
        ],
      );
    },
  );
}
