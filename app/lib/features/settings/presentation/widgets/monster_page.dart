import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../account_state/domain/entities/account_state.dart';
import '../../../account_state/domain/entities/hero.dart';
import '../../../account_state/presentation/account_state_texts.dart';
import '../../../account_state/presentation/cubit/account_state_cubit.dart';
import '../../../account_state/presentation/widgets/data_parts.dart';
import '../../../autopilot/domain/hunt_planner.dart';
import '../../domain/entities/account_settings.dart';
import '../cubit/settings_cubit.dart';
import '../settings_texts.dart';
import 'draft_builder.dart';
import 'settings_cells.dart';

class MonsterPage extends StatelessWidget {
  final SettingsCubit settings;
  final AccountStateCubit numbers;
  final GameTables tables;

  const MonsterPage({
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
          Widget number(IntSetting setting) => NumberCell.of(
            setting: setting,
            value: s.number(setting),
            onChanged: (value) => settings.setNumber(setting, value),
          );
          final kills = HuntPlanner.killsToday(
            state.map.reports,
            DateTime.now(),
          );
          return SettingsPage(
            groups: [
              SettingsGroup(
                title: 'Săn quái',
                cells: [
                  flag(BoolSetting.autoHunt),
                  number(IntSetting.huntWalkSeconds),
                  number(IntSetting.huntDelayMs),
                ],
              ),
              SettingsGroup(
                title: 'Cõi ảo ảnh',
                cells: [
                  flag(BoolSetting.realmHunt),
                  _RealmMonsterCell(
                    monsters: tables.realmMonsters,
                    tables: tables,
                    value: s.number(IntSetting.realmMonster),
                    onChanged: (id) =>
                        settings.setNumber(IntSetting.realmMonster, id),
                  ),
                  number(IntSetting.realmMonsterLevel),
                ],
              ),
              SettingsGroup(
                title: 'Tùy chọn săn quái',
                cells: [
                  flag(BoolSetting.huntEnergyItems),
                  flag(BoolSetting.huntChat),
                  flag(BoolSetting.huntGear),
                  flag(BoolSetting.huntAvoidConflict),
                  flag(BoolSetting.huntAvoidGuild),
                  _PriorityCell(
                    value: s.huntPriority,
                    onChanged: (p) =>
                        settings.setNumber(IntSetting.huntPriority, p.index),
                  ),
                  if (s.huntPriority == HuntPriority.steal)
                    number(IntSetting.huntStealPercent),
                ],
              ),
              SettingsGroup(
                title: 'Săn quái cấp',
                cells: [
                  flag(BoolSetting.huntLevel1),
                  flag(BoolSetting.huntLevel2),
                  flag(BoolSetting.huntLevel3),
                  flag(BoolSetting.huntLevel4),
                  flag(BoolSetting.huntLevel5),
                ],
              ),
              SettingsGroup(
                title: 'Săn loại quái',
                cells: [
                  flag(BoolSetting.huntMagicPhysical),
                  flag(BoolSetting.huntHighMdef),
                  flag(BoolSetting.huntHighPdef),
                ],
              ),
              SettingsGroup(
                title: 'Năng lượng và mục tiêu',
                cells: [
                  number(IntSetting.huntStartPercent),
                  flag(BoolSetting.huntCombo),
                  flag(BoolSetting.huntStopAfterKill),
                  number(IntSetting.huntDailyTarget),
                  Text('Hôm nay đã hạ: $kills (trong phiên này)'),
                ],
              ),
              SettingsGroup(
                title: 'Anh Hùng',
                cells: [
                  _HeroModeCell(
                    chosen: s.flag(BoolSetting.huntChosenHeroes),
                    onChanged: (chosen) =>
                        settings.setFlag(BoolSetting.huntChosenHeroes, chosen),
                  ),
                  if (s.flag(BoolSetting.huntChosenHeroes)) ...[
                    _HeroSlots(
                      label: 'Anh hùng nhanh nhẹn (AGI):',
                      ids: s.list(ListSetting.huntAgiHeroes),
                      owned: _owned(state, tables, HuntPlanner.agi),
                      onChanged: (ids) =>
                          settings.setList(ListSetting.huntAgiHeroes, ids),
                    ),
                    _HeroSlots(
                      label: 'Anh hùng phép thuật (INT):',
                      ids: s.list(ListSetting.huntIntHeroes),
                      owned: _owned(state, tables, HuntPlanner.intel),
                      onChanged: (ids) =>
                          settings.setList(ListSetting.huntIntHeroes, ids),
                    ),
                  ],
                ],
              ),
              SettingsGroup(
                title: 'Săn quái đã chọn',
                cells: [
                  flag(BoolSetting.huntAllMonsters),
                  _MonsterTable(
                    tables: tables,
                    all: s.flag(BoolSetting.huntAllMonsters),
                    chosen: s.list(ListSetting.huntMonsters).toSet(),
                    onChosen: (ids) {
                      settings.setFlag(BoolSetting.huntAllMonsters, false);
                      settings.setList(ListSetting.huntMonsters, ids);
                    },
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  static List<(int, String)> _owned(
    AccountState state,
    GameTables tables,
    int kind,
  ) => [
    for (final h in state.heroes ?? const <OwnedHero>[])
      if (tables.heroKinds[h.heroId] == kind)
        (h.heroId, AccountStateTexts.hero(tables, h.heroId)),
  ]..sort((a, b) => a.$2.compareTo(b.$2));
}

class _PriorityCell extends StatelessWidget with WideCell {
  final HuntPriority value;
  final ValueChanged<HuntPriority> onChanged;

  const _PriorityCell({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(child: Text(SettingsTexts.number(IntSetting.huntPriority))),
      const SizedBox(width: Gap.s),
      CompactDropdown<HuntPriority>(
        value: value,
        width: 150,
        entries: [
          for (final p in HuntPriority.values) (p, SettingsTexts.priority(p)),
        ],
        onChanged: onChanged,
      ),
    ],
  );
}

class _RealmMonsterCell extends StatelessWidget with WideCell {
  final List<int> monsters;
  final GameTables tables;
  final int value;
  final ValueChanged<int> onChanged;

  const _RealmMonsterCell({
    required this.monsters,
    required this.tables,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(child: Text(SettingsTexts.number(IntSetting.realmMonster))),
      const SizedBox(width: Gap.s),
      CompactDropdown<int>(
        value: value,
        width: 220,
        entries: [
          for (final id in monsters)
            (id, AccountStateTexts.monster(tables, id)),
        ],
        onChanged: onChanged,
      ),
    ],
  );
}

class _HeroModeCell extends StatelessWidget with WideCell {
  final bool chosen;
  final ValueChanged<bool> onChanged;

  const _HeroModeCell({required this.chosen, required this.onChanged});

  @override
  Widget build(BuildContext context) => RadioGroup<bool>(
    groupValue: chosen,
    onChanged: (v) => onChanged(v ?? false),
    child: Wrap(
      spacing: Gap.l,
      children: [
        _Radio(value: true, label: 'Anh hùng đã chọn', onTap: onChanged),
        _Radio(value: false, label: 'Tự động chọn anh hùng', onTap: onChanged),
      ],
    ),
  );
}

class _Radio extends StatelessWidget {
  final bool value;
  final String label;
  final ValueChanged<bool> onTap;

  const _Radio({required this.value, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => onTap(value),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Radio<bool>(value: value),
        Text(label),
      ],
    ),
  );
}

// Five hero slots; 0 = "Chưa chọn anh hùng"
class _HeroSlots extends StatelessWidget with WideCell {
  final String label;
  final List<int> ids;
  final List<(int, String)> owned;
  final ValueChanged<List<int>> onChanged;

  const _HeroSlots({
    required this.label,
    required this.ids,
    required this.owned,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final known = {for (final (id, _) in owned) id};
    final slots = [
      for (var i = 0; i < HuntPlanner.teamSize; i++)
        i < ids.length && known.contains(ids[i]) ? ids[i] : 0,
    ];
    return Wrap(
      spacing: Gap.s,
      runSpacing: Gap.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(width: 190, child: Text(label)),
        for (var i = 0; i < slots.length; i++)
          CompactDropdown<int>(
            value: slots[i],
            width: 160,
            entries: [(0, 'Chưa chọn anh hùng'), ...owned],
            onChanged: (id) => onChanged([
              for (var j = 0; j < slots.length; j++) j == i ? id : slots[j],
            ]),
          ),
      ],
    );
  }
}

class _MonsterTable extends StatelessWidget with WideCell {
  final GameTables tables;
  final bool all;
  final Set<int> chosen;
  final ValueChanged<List<int>> onChosen;

  const _MonsterTable({
    required this.tables,
    required this.all,
    required this.chosen,
    required this.onChosen,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ids = tables.monsterKinds.keys.toList()..sort();
    bool on(int id) => all || chosen.contains(id);
    Widget row(List<Widget> cells, {Color? color}) => Container(
      color: color,
      padding: const EdgeInsets.symmetric(horizontal: Gap.s),
      child: Row(
        children: [
          SizedBox(width: 48, child: cells[0]),
          Expanded(child: cells[1]),
          Expanded(child: cells[2]),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row(const [
          SizedBox(),
          Text('Tên'),
          Text('Khắc Chế'),
        ], color: theme.colorScheme.surfaceContainerHighest),
        for (final id in ids)
          row([
            Checkbox(
              value: on(id),
              visualDensity: VisualDensity.compact,
              onChanged: (value) => onChosen([
                for (final other in ids)
                  if (other == id ? value ?? false : on(other)) other,
              ]),
            ),
            Text(tables.monsterKinds[id]!.name),
            Text(SettingsTexts.counter(tables.monsterKinds[id]!.counter)),
          ]),
      ],
    );
  }
}
