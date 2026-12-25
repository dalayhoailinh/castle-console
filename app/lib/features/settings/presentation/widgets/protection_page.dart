import 'package:flutter/material.dart';

import '../../../../core/tables/game_tables.dart';
import '../../domain/entities/account_settings.dart';
import '../cubit/settings_cubit.dart';
import 'draft_builder.dart';
import 'settings_cells.dart';

class ProtectionPage extends StatelessWidget {
  final SettingsCubit settings;
  final GameTables tables;

  const ProtectionPage({
    super.key,
    required this.settings,
    required this.tables,
  });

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
              title: 'Khiên',
              cells: [
                flag(BoolSetting.alwaysShield),
                number(IntSetting.shieldRandomMinutes),
                number(IntSetting.shieldRedeployMinutes),
                flag(BoolSetting.longerShield),
                flag(BoolSetting.shieldOnRally),
                flag(BoolSetting.shieldOnScout),
                flag(BoolSetting.shieldOnAttack),
                flag(BoolSetting.noShieldWithPrisoner),
                ShieldPicker(
                  tables: tables,
                  value: s.number(IntSetting.preferredShield),
                  onChanged: (id) =>
                      settings.setNumber(IntSetting.preferredShield, id),
                ),
                const Wide(
                  Text(
                    'Hết khiên ưu tiên: lấy loại ngắn hơn hoặc dài hơn liền kề '
                    'trong túi, loại nào còn nhiều hơn.',
                  ),
                ),
              ],
            ),
            SettingsGroup(
              title: 'Chống do thám',
              cells: [
                flag(BoolSetting.alwaysAnti),
                flag(BoolSetting.antiOnScout),
                flag(BoolSetting.longerAnti),
                number(IntSetting.antiRedeployMinutes),
              ],
            ),
            SettingsGroup(
              title: 'Thu hoạch (ô tài nguyên)',
              cells: [
                flag(BoolSetting.recallOnAttack),
                number(IntSetting.gatherWaitMinutes),
                flag(BoolSetting.recallOnScout),
                flag(BoolSetting.recallOnConflict),
              ],
            ),
            SettingsGroup(
              title: 'Trú Ẩn',
              cells: [
                ChoiceCell(
                  options: const [
                    'Không trú ẩn',
                    'Luôn trú ẩn',
                    'Trú ẩn khi bị tấn công',
                  ],
                  selected: s.number(IntSetting.shelterMode),
                  onChanged: (i) =>
                      settings.setNumber(IntSetting.shelterMode, i),
                ),
                flag(BoolSetting.shelterRecall),
                flag(BoolSetting.shelterNoSiege),
                const Wide(Text('Loại trú ẩn: Trú ẩn tướng và 1 lính.')),
              ],
            ),
          ],
        );
      },
    );
  }
}
