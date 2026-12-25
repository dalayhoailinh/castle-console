import 'package:flutter/material.dart';

import '../../domain/entities/account_settings.dart';
import '../cubit/settings_cubit.dart';
import 'draft_builder.dart';
import 'settings_cells.dart';

class SchedulePage extends StatelessWidget {
  final SettingsCubit settings;

  const SchedulePage({super.key, required this.settings});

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
        String clock(IntSetting setting) {
          final m = s.number(setting);
          return '${(m ~/ 60).toString().padLeft(2, '0')}:'
              '${(m % 60).toString().padLeft(2, '0')}';
        }

        return SettingsPage(
          groups: [
            SettingsGroup(
              title: 'Hẹn Giờ',
              cells: [flag(BoolSetting.scheduleOn)],
            ),
            SettingsGroup(
              title: 'Tùy chọn hẹn giờ',
              cells: [
                flag(BoolSetting.scheduleRecall),
                flag(BoolSetting.scheduleRandom),
                number(IntSetting.scheduleRandomMinutes),
                ChoiceCell(
                  options: const ['Lịch Trình 1', 'Lịch Trình 2'],
                  selected: s.number(IntSetting.scheduleKind),
                  onChanged: (i) =>
                      settings.setNumber(IntSetting.scheduleKind, i),
                ),
                number(IntSetting.scheduleOfflineFrom),
                number(IntSetting.scheduleOfflineTo),
                Text(
                  'Lịch Trình 1: ngoại tuyến trong khoảng '
                  '${clock(IntSetting.scheduleOfflineFrom)} và '
                  '${clock(IntSetting.scheduleOfflineTo)}',
                ),
                number(IntSetting.scheduleOnlineMinutes),
                number(IntSetting.scheduleOfflineMinutes),
              ],
            ),
          ],
        );
      },
    );
  }
}
