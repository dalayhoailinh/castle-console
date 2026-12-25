import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/widgets/game_icon.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../account_state/domain/entities/account_state.dart';
import '../../../account_state/presentation/account_state_texts.dart';
import '../../../account_state/presentation/cubit/account_state_cubit.dart';
import '../../domain/entities/account_settings.dart';
import '../cubit/settings_cubit.dart';
import 'draft_builder.dart';
import 'settings_cells.dart';
import 'target_table.dart';

class TalentPage extends StatelessWidget {
  static const _botDefaults = [
    5,
    2,
    2,
    2,
    15,
    10,
    10,
    0,
    20,
    5,
    5,
    5,
    20,
    20,
    20,
    0,
    0,
    50,
    0,
    5,
    5,
    50,
    5,
  ];

  final SettingsCubit settings;
  final AccountStateCubit numbers;
  final GameTables tables;

  const TalentPage({
    super.key,
    required this.settings,
    required this.numbers,
    required this.tables,
  });

  @override
  Widget build(BuildContext context) {
    final ids = tables.talentMaxLevels.keys.toList()..sort();
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: numbers,
      builder: (context, state) => DraftBuilder(
        settings: settings,
        builder: (context, s) => SettingsPage(
          groups: [
            SettingsGroup(
              title: 'Năng Lực',
              cells: [
                FlagCell.of(
                  setting: BoolSetting.autoTalents,
                  value: s.flag(BoolSetting.autoTalents),
                  onChanged: (value) =>
                      settings.setFlag(BoolSetting.autoTalents, value),
                ),
                OutlinedButton(
                  onPressed: () => settings.setTargets(TargetSetting.talents, {
                    for (var i = 0; i < _botDefaults.length; i++)
                      if (_botDefaults[i] > 0) i + 1: _botDefaults[i],
                  }),
                  child: const Text('Điểm năng lực mặc định'),
                ),
                Text('Điểm còn lại: ${state.talents?.unspent ?? '—'}'),
              ],
            ),
            TargetTable(
              title: 'Mục tiêu năng lực',
              nameTitle: 'Tên năng lực',
              maxLabel: 'Điểm tối đa',
              rows: [
                for (final id in ids)
                  TargetRow(
                    key: id,
                    name: AccountStateTexts.talent(tables, id),
                    current: state.talents?.levels[id] ?? 0,
                    max: tables.talentMaxLevels[id] ?? 0,
                    icon: GameIcon(tables: tables, kind: 'talent', id: id),
                  ),
              ],
              targets: s.targets(TargetSetting.talents),
              onChanged: (value) =>
                  settings.setTargets(TargetSetting.talents, value),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: Gap.m),
              child: Text(
                'Có điểm (lên cấp) thì cộng theo mục tiêu đã Lưu; năng lực cần '
                'trước được cộng tới cấp cần.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
