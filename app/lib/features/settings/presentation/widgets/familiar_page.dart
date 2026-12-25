import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/utils/format.dart';
import '../../../account_state/domain/entities/account_state.dart';
import '../../../account_state/domain/entities/familiars.dart';
import '../../../account_state/presentation/account_state_texts.dart';
import '../../../account_state/presentation/cubit/account_state_cubit.dart';
import '../../../account_state/presentation/widgets/data_parts.dart';
import '../../../../core/widgets/game_icon.dart';
import '../../domain/entities/account_settings.dart';
import '../cubit/settings_cubit.dart';
import 'draft_builder.dart';
import 'settings_cells.dart';

class FamiliarPage extends StatelessWidget {
  final SettingsCubit settings;
  final AccountStateCubit numbers;
  final GameTables tables;

  const FamiliarPage({
    super.key,
    required this.settings,
    required this.numbers,
    required this.tables,
  });

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<AccountStateCubit, AccountState>(
        bloc: numbers,
        builder: (context, state) => DraftBuilder(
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
                  title: 'Khế Ước',
                  cells: [
                    flag(BoolSetting.openPacts),
                    Wide(Text(_craft(state))),
                    flag(BoolSetting.mergePacts),
                    for (final setting in const [
                      BoolSetting.merge1A,
                      BoolSetting.merge1B,
                      BoolSetting.merge2A,
                      BoolSetting.merge2B,
                      BoolSetting.merge3,
                      BoolSetting.merge4,
                    ])
                      flag(setting),
                    NumberCell.of(
                      setting: IntSetting.pactStopAt,
                      value: s.number(IntSetting.pactStopAt),
                      onChanged: (value) =>
                          settings.setNumber(IntSetting.pactStopAt, value),
                    ),
                  ],
                ),
                DataCard(
                  title: 'Cộng Sự',
                  child: _FamiliarTable(
                    tables: tables,
                    familiars: state.familiars,
                    chosen: s.list(ListSetting.trainFamiliars),
                    onChanged: (value) =>
                        settings.setList(ListSetting.trainFamiliars, value),
                    skills: s.list(ListSetting.familiarSkills),
                    onSkills: (value) =>
                        settings.setList(ListSetting.familiarSkills, value),
                    promote: s.list(ListSetting.promoteFamiliars),
                    onPromote: (value) =>
                        settings.setList(ListSetting.promoteFamiliars, value),
                  ),
                ),
              ],
            );
          },
        ),
      );

  String _craft(AccountState state) {
    final craft = state.familiars.craft;
    if (!state.familiars.craftKnown) return 'Trạng thái hợp nhất: chưa biết';
    if (craft == null) return 'Trạng thái hợp nhất: đang rảnh';
    final item = tables.pactRecipes.values
        .where((p) => p.id == craft.recipe)
        .firstOrNull
        ?.item;
    final name = item == null
        ? 'công thức ${craft.recipe}'
        : AccountStateTexts.item(tables, item);
    return 'Trạng thái hợp nhất: $name x ${craft.count}, xong lúc '
        '${shortDateTime(craft.endsAt)}';
  }
}

class _FamiliarTable extends StatelessWidget {
  static const _stages = ['Tập Sự', 'Trưởng Thành'];

  final GameTables tables;
  final FamiliarState familiars;
  final List<int> chosen;
  final ValueChanged<List<int>> onChanged;
  final List<int> skills;
  final ValueChanged<List<int>> onSkills;
  final List<int> promote;
  final ValueChanged<List<int>> onPromote;

  const _FamiliarTable({
    required this.tables,
    required this.familiars,
    required this.chosen,
    required this.onChanged,
    required this.skills,
    required this.onSkills,
    required this.promote,
    required this.onPromote,
  });

  static List<int> _toggle(List<int> list, int id, bool? on) => on == true
      ? [...list, id]
      : [
          for (final x in list)
            if (x != id) x,
        ];

  String _skills(Familiar f) {
    final cooldowns = familiars.cooldowns;
    return [
      for (final (i, skill)
          in (tables.familiarSkills[f.id] ?? const <int>[]).indexed)
        if ((f.skillLevels.elementAtOrNull(i) ?? 0) > 0 &&
            (tables.petSkills[skill]?.onOwnCastle ?? false))
          '${tables.petSkills[skill]!.name}: ${switch (cooldowns?[skill]) {
            null when cooldowns == null => 'chưa biết',
            final at? when at.isAfter(DateTime.now()) => shortDateTime(at),
            _ => 'sẵn sàng',
          }}',
    ].join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final list = familiars.list;
    if (list == null) return const Text('Chưa có danh sách Cộng Sự');
    final training = familiars.training;
    final rows = [...list]..sort((a, b) => a.id.compareTo(b.id));
    return GridTable(
      columns: const [
        GridColumn('Tên', flex: 3),
        GridColumn('Cấp', width: 50, numeric: true),
        GridColumn('Giai Đoạn', width: 120),
        GridColumn('Trạng Thái', flex: 5),
        GridColumn('Huấn Luyện', width: 100),
        GridColumn('Kỹ năng', flex: 5),
        GridColumn('Dùng kỹ năng', width: 110),
        GridColumn('Thăng Hạng', width: 100),
      ],
      rows: [
        for (final f in rows)
          GridRow([
            IconName(
              icon: GameIcon(tables: tables, kind: 'familiar', id: f.id),
              name: AccountStateTexts.familiar(tables, f.id),
            ),
            '${f.level}',
            _stages.elementAtOrNull(f.stage) ?? 'Giai đoạn ${f.stage}',
            _Full(
              training?.familiar == f.id
                  ? 'Đang huấn luyện (Anh Hùng: ${training!.heroes.length}), '
                        'xong lúc ${shortDateTime(training.endsAt)}'
                  : '',
            ),
            _Tick(
              value: chosen.contains(f.id),
              onChanged: (on) => onChanged(_toggle(chosen, f.id, on)),
            ),
            Row(
              children: [
                _SkillIcons(tables: tables, familiar: f),
                const SizedBox(width: 8),
                Expanded(child: _Full(_skills(f))),
              ],
            ),
            _Tick(
              value: skills.contains(f.id),
              onChanged: (on) => onSkills(_toggle(skills, f.id, on)),
            ),
            _Tick(
              value: promote.contains(f.id),
              onChanged: (on) => onPromote(_toggle(promote, f.id, on)),
            ),
          ]),
      ],
    );
  }
}

class _SkillIcons extends StatelessWidget {
  final GameTables tables;
  final Familiar familiar;

  const _SkillIcons({required this.tables, required this.familiar});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 2,
    children: [
      for (final (i, skill)
          in (tables.familiarSkills[familiar.id] ?? const <int>[]).indexed)
        if (skill != 0) _skill(i, skill),
    ],
  );

  Widget _skill(int slot, int skill) {
    final level = familiar.skillLevels.elementAtOrNull(slot) ?? 0;
    final open = level > 0 && slot <= familiar.stage;
    final text = tables.familiarSkillTexts[(skill, level < 1 ? 1 : level)];
    final name = tables.petSkills[skill]?.name ?? 'Kỹ năng $skill';
    return Tooltip(
      message: [
        open ? '$name (cấp $level)' : '$name (mở ở giai đoạn ${slot + 1})',
        ?text,
      ].join('\n'),
      child: Opacity(
        opacity: open ? 1 : 0.3,
        child: GameIcon(tables: tables, kind: 'petskill', id: skill),
      ),
    );
  }
}

class _Full extends StatelessWidget {
  final String text;

  const _Full(this.text);

  @override
  Widget build(BuildContext context) => Tooltip(
    message: text,
    child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
  );
}

class _Tick extends StatelessWidget {
  final bool value;
  final ValueChanged<bool?> onChanged;

  const _Tick({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => Checkbox(
    value: value,
    visualDensity: VisualDensity.compact,
    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    onChanged: onChanged,
  );
}
