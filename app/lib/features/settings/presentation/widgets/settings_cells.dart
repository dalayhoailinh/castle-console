import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../account_state/presentation/account_state_texts.dart';
import '../../../account_state/presentation/widgets/data_parts.dart';
import '../../../autopilot/domain/auto_planner.dart';
import '../../domain/entities/account_settings.dart';
import '../settings_texts.dart';
import 'target_table.dart';

class SettingsGroup extends StatelessWidget {
  static const cellWidth = 260.0;

  final String title;
  final List<Widget> cells;

  const SettingsGroup({super.key, required this.title, required this.cells});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: Gap.m,
            vertical: Gap.xs,
          ),
          color: theme.colorScheme.surfaceContainerHighest,
          child: Text(
            title,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(Gap.m),
          child: Wrap(
            spacing: Gap.l,
            runSpacing: Gap.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final cell in cells)
                cell is WideCell
                    ? SizedBox(width: cellWidth * 2 + Gap.l, child: cell)
                    : SizedBox(width: cellWidth, child: cell),
            ],
          ),
        ),
      ],
    );
  }
}

mixin WideCell on Widget {}

class Wide extends StatelessWidget with WideCell {
  final Widget child;

  const Wide(this.child, {super.key});

  @override
  Widget build(BuildContext context) => child;
}

class SettingsPage extends StatelessWidget {
  final List<Widget> groups;

  const SettingsPage({super.key, required this.groups});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(Gap.l),
    children: [
      for (final group in groups) ...[
        if (group is DataCard || group is TargetTable)
          group
        else
          ClipRRect(
            borderRadius: BorderRadius.circular(Radii.tile),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                borderRadius: BorderRadius.circular(Radii.tile),
              ),
              child: group,
            ),
          ),
        const SizedBox(height: Gap.m),
      ],
    ],
  );
}

class FlagCell extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String tip;

  const FlagCell({
    super.key,
    required this.label,
    required this.value,
    required ValueChanged<bool> this.onChanged,
  }) : tip = '';

  factory FlagCell.of({
    required BoolSetting setting,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) => FlagCell(
    label: SettingsTexts.flag(setting),
    value: value,
    onChanged: onChanged,
  );

  const FlagCell.fixed(this.label, this.tip, {super.key})
    : value = true,
      onChanged = null;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    final cell = InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onChanged == null ? null : () => onChanged(!value),
      child: Row(
        children: [
          Checkbox(
            value: value,
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onChanged: onChanged == null ? null : (v) => onChanged(v ?? false),
          ),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
    return onChanged == null ? Tooltip(message: tip, child: cell) : cell;
  }
}

class NumberCell extends StatefulWidget {
  final String label;
  final int value;
  final String? range;
  final ValueChanged<int> onChanged;

  const NumberCell({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.range,
  });

  factory NumberCell.of({
    required IntSetting setting,
    required int value,
    required ValueChanged<int> onChanged,
  }) => NumberCell(
    label: SettingsTexts.number(setting),
    value: value,
    range: '${setting.min}–${setting.max}',
    onChanged: onChanged,
  );

  @override
  State<NumberCell> createState() => _NumberCellState();
}

class _NumberCellState extends State<NumberCell> {
  late final _controller = TextEditingController(text: '${widget.value}');

  @override
  void didUpdateWidget(NumberCell old) {
    super.didUpdateWidget(old);
    final typed = int.tryParse(_controller.text);
    if (typed != widget.value) _controller.text = '${widget.value}';
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.range ?? '',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Expanded(
              child: Text(
                widget.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: Gap.s),
            SizedBox(
              width: 96,
              child: TextField(
                controller: _controller,
                textAlign: TextAlign.end,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  isDense: true,
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: Gap.s,
                    vertical: 6,
                  ),
                ),
                onChanged: (text) {
                  final value = int.tryParse(text);
                  if (value != null) widget.onChanged(value);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ChoiceCell extends StatelessWidget with WideCell {
  final List<String> options;
  final int selected;
  final ValueChanged<int> onChanged;

  const ChoiceCell({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => RadioGroup<int>(
    groupValue: selected,
    onChanged: (value) {
      if (value != null) onChanged(value);
    },
    child: Wrap(
      spacing: Gap.l,
      children: [
        for (var i = 0; i < options.length; i++)
          InkWell(
            onTap: () => onChanged(i),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Radio<int>(
                  value: i,
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                Text(options[i]),
              ],
            ),
          ),
      ],
    ),
  );
}

class ItemPicker extends StatelessWidget with WideCell {
  final String label;
  final int value;
  final List<(int, String)> entries;
  final ValueChanged<int> onChanged;

  const ItemPicker({
    super.key,
    required this.label,
    required this.value,
    required this.entries,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Gap.xs),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: Text(label)),
        const SizedBox(width: Gap.s),
        if (entries.isEmpty)
          const Text('—')
        else
          CompactDropdown<int>(
            value: entries.any((e) => e.$1 == value) ? value : entries.first.$1,
            width: 260,
            entries: entries,
            onChanged: onChanged,
          ),
      ],
    ),
  );
}

class ShieldPicker extends StatelessWidget with WideCell {
  final GameTables tables;
  final int value;
  final ValueChanged<int> onChanged;

  const ShieldPicker({
    super.key,
    required this.tables,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final shields =
        [
          for (final MapEntry(key: id, value: e) in tables.itemEffects.entries)
            if (e.kind == AutoPlanner.kindProtection &&
                e.effect == AutoPlanner.effectShield)
              (id, e.value),
        ]..sort((a, b) {
          final byLength = a.$2.compareTo(b.$2);
          return byLength != 0 ? byLength : a.$1.compareTo(b.$1);
        });
    final ids = {0, for (final (id, _) in shields) id};
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Gap.xs),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(SettingsTexts.number(IntSetting.preferredShield)),
          ),
          const SizedBox(width: Gap.s),
          CompactDropdown<int>(
            value: ids.contains(value) ? value : 0,
            width: 200,
            entries: [
              (0, 'Không chọn'),
              for (final (id, _) in shields)
                (id, AccountStateTexts.item(tables, id)),
            ],
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
