import 'package:flutter/material.dart';

import '../../domain/entities/account_settings.dart';
import '../cubit/settings_cubit.dart';
import 'draft_builder.dart';
import 'settings_cells.dart';

class GeneralAccountPage extends StatelessWidget {
  final SettingsCubit settings;

  const GeneralAccountPage({super.key, required this.settings});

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
              title: 'Khác',
              cells: [
                flag(BoolSetting.useBagResources),
                flag(BoolSetting.useVip),
                flag(BoolSetting.openChests),
                flag(BoolSetting.treasury),
                number(IntSetting.treasuryReserve),
              ],
            ),
            SettingsGroup(
              title: 'Nhiệm Vụ',
              cells: [
                flag(BoolSetting.mysteryBox),
                flag(BoolSetting.freeGifts),
                flag(BoolSetting.adminQuests),
                flag(BoolSetting.loginGift),
                flag(BoolSetting.vipQuests),
                flag(BoolSetting.guildQuests),
                flag(BoolSetting.adventureLog),
              ],
            ),
            SettingsGroup(
              title: 'Nhiệm vụ hàng ngày',
              cells: [
                flag(BoolSetting.dailyQuests),
                flag(BoolSetting.dailyEmoji),
                flag(BoolSetting.dailyShelter),
                flag(BoolSetting.gatherDaily),
              ],
            ),
            SettingsGroup(
              title: 'Tăng Tốc',
              cells: [
                flag(BoolSetting.useSpeedups),
                flag(BoolSetting.speedGeneralBuildOnly),
                flag(BoolSetting.speedWaitHelp),
                number(IntSetting.speedWaitMinutes),
                number(IntSetting.speedExcessMinutes),
                number(IntSetting.speedMaxItemMinutes),
                flag(BoolSetting.speedBuild),
                flag(BoolSetting.speedResearch),
                flag(BoolSetting.speedTraining),
              ],
            ),
            SettingsGroup(
              title: 'Tăng cường lãnh địa',
              cells: [
                flag(BoolSetting.foodBoost),
                flag(BoolSetting.stoneBoost),
                flag(BoolSetting.woodBoost),
                flag(BoolSetting.oreBoost),
                flag(BoolSetting.goldBoost),
                flag(BoolSetting.gatherBoost),
                flag(BoolSetting.upkeep50),
                flag(BoolSetting.upkeep25),
              ],
            ),
            SettingsGroup(
              title: 'Thư',
              cells: [flag(BoolSetting.mailMarkRead)],
            ),
          ],
        );
      },
    );
  }
}
