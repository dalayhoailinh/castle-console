import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_icon.dart';
import '../../../account_state/domain/entities/account_state.dart';
import '../../../account_state/presentation/account_state_texts.dart';
import '../../../account_state/presentation/cubit/account_state_cubit.dart';
import '../../../account_state/presentation/widgets/data_parts.dart';
import '../../domain/entities/account_settings.dart';
import '../../../autopilot/domain/target_chains.dart';
import '../cubit/settings_cubit.dart';
import '../settings_texts.dart';
import 'draft_builder.dart';
import 'settings_cells.dart';
import 'target_table.dart';

class BuildingPage extends StatelessWidget {
  final SettingsCubit settings;
  final AccountStateCubit numbers;
  final GameTables tables;

  const BuildingPage({
    super.key,
    required this.settings,
    required this.numbers,
    required this.tables,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: numbers,
      builder: (context, state) => DraftBuilder(
        settings: settings,
        builder: (context, s) {
          Widget flag(BoolSetting setting) => FlagCell.of(
            setting: setting,
            value: s.flag(setting),
            onChanged: (value) => settings.setFlag(setting, value),
          );
          final buildings = [...?state.buildings]
            ..sort((a, b) {
              final byKind = a.buildId.compareTo(b.buildId);
              return byKind != 0 ? byKind : a.level.compareTo(b.level);
            });
          return SettingsPage(
            groups: [
              SettingsGroup(
                title: 'Xây Dựng',
                cells: [
                  flag(BoolSetting.autoUpgrade),
                  flag(BoolSetting.buildLowestFirst),
                  _PriorityCell(
                    value: s.buildPriority,
                    onChanged: (p) =>
                        settings.setNumber(IntSetting.buildPriority, p.index),
                  ),
                  flag(BoolSetting.strictPriority),
                  NumberCell.of(
                    setting: IntSetting.maxBuildLevel,
                    value: s.number(IntSetting.maxBuildLevel),
                    onChanged: (value) =>
                        settings.setNumber(IntSetting.maxBuildLevel, value),
                  ),
                ],
              ),
              TargetTable(
                title: 'Mục tiêu công trình',
                nameTitle: 'Công Trình',
                extraTitle: 'Vị Trí',
                maxLabel: 'Cấp tối đa',
                rows: [
                  for (final b in buildings)
                    TargetRow(
                      key: TargetKeys.cell(b.x, b.y),
                      name: AccountStateTexts.building(tables, b.buildId),
                      extra: 'X:${b.x} Y:${b.y}',
                      current: b.level,
                      max: tables.buildingTop(
                        b.buildId,
                        table: state.buildTable,
                      ),
                      icon: GameIcon.building(
                        tables: tables,
                        buildId: b.buildId,
                        level: b.level,
                      ),
                    ),
                ],
                targets: s.targets(TargetSetting.buildings),
                pulled: TargetChains.of(state, s, tables).pulledBuildings,
                onChanged: (value) =>
                    settings.setTargets(TargetSetting.buildings, value),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: Gap.m),
                child: Text(
                  'Mục tiêu trống = Cấp công trình tối đa. Số mờ trong ô = cấp '
                  'bot tự nâng trước để mục tiêu khác đủ điều kiện (không ghi '
                  'vào bảng). Nguyên liệu (Búa Vàng, Còng Thép…) mua sỉ đủ tới '
                  'mục tiêu ở trang Ngọc / Xu.',
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PriorityCell extends StatelessWidget {
  final BuildPriority value;
  final ValueChanged<BuildPriority> onChanged;

  const _PriorityCell({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(SettingsTexts.number(IntSetting.buildPriority))),
      const SizedBox(width: Gap.s),
      CompactDropdown<BuildPriority>(
        value: value,
        width: 150,
        entries: [
          for (final p in BuildPriority.values)
            (p, SettingsTexts.buildPriority(p)),
        ],
        onChanged: onChanged,
      ),
    ],
  );
}
