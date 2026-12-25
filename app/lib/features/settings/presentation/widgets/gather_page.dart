import 'package:flutter/material.dart';

import '../../domain/entities/account_settings.dart';
import '../cubit/settings_cubit.dart';
import 'draft_builder.dart';
import 'settings_cells.dart';

class GatherPage extends StatelessWidget {
  final SettingsCubit settings;

  const GatherPage({super.key, required this.settings});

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
              title: 'Thu hoạch',
              cells: [
                flag(BoolSetting.autoGather),
                flag(BoolSetting.realmGather),
                number(IntSetting.maxGatherArmies),
                flag(BoolSetting.keepSpareArmy),
                number(IntSetting.spareArmies),
              ],
            ),
            SettingsGroup(
              title: 'Tùy chọn thu hoạch',
              cells: [
                flag(BoolSetting.gatherGear),
                flag(BoolSetting.gatherHigherLevel),
                flag(BoolSetting.gatherWholeOnly),
                flag(BoolSetting.gatherHighTier),
                flag(BoolSetting.gatherLowestStock),
              ],
            ),
            SettingsGroup(
              title: 'Cấp',
              cells: [
                flag(BoolSetting.gatherLevel1),
                flag(BoolSetting.gatherLevel2),
                flag(BoolSetting.gatherLevel3),
                flag(BoolSetting.gatherLevel4),
                flag(BoolSetting.gatherLevel5),
                flag(BoolSetting.gatherLevel6),
              ],
            ),
            SettingsGroup(
              title: 'Loại',
              cells: [
                flag(BoolSetting.gatherFood),
                flag(BoolSetting.gatherStone),
                flag(BoolSetting.gatherWood),
                flag(BoolSetting.gatherOre),
                flag(BoolSetting.gatherGold),
              ],
            ),
            SettingsGroup(
              title: 'Hệ số ưu tiên (thu loại ít nhất)',
              cells: [
                number(IntSetting.gatherWeightFood),
                number(IntSetting.gatherWeightStone),
                number(IntSetting.gatherWeightWood),
                number(IntSetting.gatherWeightOre),
                number(IntSetting.gatherWeightGold),
              ],
            ),
            SettingsGroup(
              title: 'Khác',
              cells: [
                number(IntSetting.gatherSearchFactor),
                number(IntSetting.gatherWalkMinutes),
                number(IntSetting.gatherMinimum),
              ],
            ),
          ],
        );
      },
    );
  }
}
