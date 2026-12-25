import 'package:flutter/material.dart';

import '../../domain/entities/account_settings.dart';
import '../cubit/settings_cubit.dart';
import 'draft_builder.dart';
import 'settings_cells.dart';

class GeneralAdvancedPage extends StatelessWidget {
  final SettingsCubit settings;

  const GeneralAdvancedPage({super.key, required this.settings});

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
        return SettingsPage(
          groups: [
            SettingsGroup(
              title: 'Mạng / Log',
              cells: [
                number(IntSetting.reconnectSeconds),
                Wide(number(IntSetting.otherLoginSeconds)),
                Wide(number(IntSetting.restartAfterStopMinutes)),
              ],
            ),
            SettingsGroup(
              title: 'Nhật Ký',
              cells: [
                flag(BoolSetting.keepLogLines),
                flag(BoolSetting.saveLogFile),
                Wide(number(IntSetting.logKeepDays)),
              ],
            ),
          ],
        );
      },
    );
  }
}
