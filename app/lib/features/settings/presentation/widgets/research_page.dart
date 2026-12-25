import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/widgets/game_icon.dart';
import '../../../account_state/domain/entities/account_state.dart';
import '../../../account_state/presentation/account_state_texts.dart';
import '../../../account_state/presentation/cubit/account_state_cubit.dart';
import '../../../account_state/presentation/widgets/data_parts.dart';
import '../../../autopilot/domain/auto_planner.dart';
import '../../domain/entities/account_settings.dart';
import '../../../autopilot/domain/target_chains.dart';
import '../cubit/settings_cubit.dart';
import 'draft_builder.dart';
import 'settings_cells.dart';
import 'target_table.dart';

class ResearchSettingsPage extends StatefulWidget {
  final SettingsCubit settings;
  final AccountStateCubit numbers;
  final GameTables tables;

  const ResearchSettingsPage({
    super.key,
    required this.settings,
    required this.numbers,
    required this.tables,
  });

  @override
  State<ResearchSettingsPage> createState() => _ResearchSettingsPageState();
}

class _ResearchSettingsPageState extends State<ResearchSettingsPage> {
  int? _tree;

  @override
  Widget build(BuildContext context) {
    final tables = widget.tables;
    final settings = widget.settings;
    final trees = {...tables.researchKinds.values}.toList()..sort();
    final tree = trees.contains(_tree) ? _tree : trees.firstOrNull;
    final ids = [
      for (final MapEntry(key: id, value: kind) in tables.researchKinds.entries)
        if (kind == tree) id,
    ]..sort();
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: widget.numbers,
      builder: (context, state) => DraftBuilder(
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
          final levels = state.research?.levels ?? const <int, int>{};
          return SettingsPage(
            groups: [
              SettingsGroup(
                title: 'Nghiên Cứu',
                cells: [
                  flag(BoolSetting.autoResearch),
                  flag(BoolSetting.researchByTarget),
                  flag(BoolSetting.useTechnolabe),
                  number(IntSetting.technolabeMinPower),
                  number(IntSetting.technolabeFromPercent),
                  Text(
                    'Technolabe: '
                    '${state.bag?[AutoPlanner.technolabeItem] ?? '—'}',
                  ),
                ],
              ),
              TargetTable(
                title: 'Mục tiêu nghiên cứu',
                maxLabel: 'Cấp tối đa',
                filter: CompactDropdown<int?>(
                  value: tree,
                  width: 240,
                  entries: [
                    for (final t in trees)
                      (t, AccountStateTexts.researchGroup(tables, t)),
                  ],
                  onChanged: (t) => setState(() => _tree = t),
                ),
                rows: [
                  for (final id in ids)
                    TargetRow(
                      key: id,
                      name: AccountStateTexts.research(tables, id),
                      current: levels[id] ?? 0,
                      max: tables.researchMaxLevels[id] ?? 0,
                      icon: GameIcon(tables: tables, kind: 'research', id: id),
                    ),
                ],
                targets: s.targets(TargetSetting.research),
                pulled: TargetChains.of(state, s, tables).pulledResearch,
                onChanged: (value) =>
                    settings.setTargets(TargetSetting.research, value),
              ),
            ],
          );
        },
      ),
    );
  }
}
