import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_icon.dart';
import '../../../account_state/presentation/widgets/data_parts.dart';

class TargetRow {
  final int key;
  final String name;
  final String extra;
  final int current;
  final int max; // 0 = no maximum
  final GameIcon? icon;

  const TargetRow({
    required this.key,
    required this.name,
    required this.current,
    this.max = 0,
    this.extra = '',
    this.icon,
  });
}

class TargetTable extends StatefulWidget {
  final String title;
  final List<TargetRow> rows;
  final Map<int, int> targets;
  final ValueChanged<Map<int, int>> onChanged;
  final String nameTitle;
  final String extraTitle; // '' = no second column
  final String maxLabel;
  final Widget? filter;
  final Map<int, int> pulled;

  const TargetTable({
    super.key,
    required this.title,
    required this.rows,
    required this.targets,
    required this.onChanged,
    this.nameTitle = 'Tên',
    this.extraTitle = '',
    this.maxLabel = 'Tối đa',
    this.filter,
    this.pulled = const {},
  });

  @override
  State<TargetTable> createState() => _TargetTableState();
}

class _TargetTableState extends State<TargetTable> {
  var _search = '';

  List<TargetRow> get _shown {
    final words = _search.trim().toLowerCase();
    if (words.isEmpty) return widget.rows;
    return [
      for (final row in widget.rows)
        if (row.name.toLowerCase().contains(words)) row,
    ];
  }

  void _set(int key, int value) =>
      widget.onChanged({...widget.targets, key: value});

  void _setAll(List<TargetRow> rows, int Function(TargetRow) value) =>
      widget.onChanged({
        ...widget.targets,
        for (final row in rows) row.key: value(row),
      });

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    final scheme = Theme.of(context).colorScheme;
    final hasExtra = widget.extraTitle.isNotEmpty;
    final filter = widget.filter;
    return DataCard(
      title: widget.title,
      trailing: Wrap(
        spacing: Gap.s,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ?filter,
          SizedBox(
            width: 200,
            child: TextField(
              decoration: const InputDecoration(
                isDense: true,
                hintText: 'Tìm',
                prefixIcon: Icon(Icons.search_rounded, size: 18),
                border: OutlineInputBorder(),
              ),
              onChanged: (text) => setState(() => _search = text),
            ),
          ),
          OutlinedButton(
            onPressed: () => _setAll(shown, (r) => r.max),
            child: Text('${widget.maxLabel} tất cả'),
          ),
          OutlinedButton(
            onPressed: () => _setAll(shown, (_) => 0),
            child: const Text('Xoá mục tiêu'),
          ),
        ],
      ),
      child: GridTable(
        columns: [
          GridColumn(widget.nameTitle, flex: 4),
          if (hasExtra) GridColumn(widget.extraTitle, flex: 2),
          const GridColumn('Hiện tại', width: 80, numeric: true),
          const GridColumn('Mục tiêu', width: 100),
          GridColumn(widget.maxLabel, width: 90, numeric: true),
          const GridColumn('', width: 40),
        ],
        rows: [
          for (final row in shown)
            GridRow(
              [
                switch (row.icon) {
                  final icon? => IconName(icon: icon, name: row.name),
                  null => row.name,
                },
                if (hasExtra) row.extra,
                '${row.current}',
                TargetField(
                  key: ValueKey(row.key),
                  value: widget.targets[row.key] ?? 0,
                  max: row.max,
                  hint: switch (widget.pulled[row.key]) {
                    final level? => '$level',
                    null => null,
                  },
                  onChanged: (value) => _set(row.key, value),
                ),
                row.max == 0 ? '' : '${row.max}',
                if (row.max == 0)
                  ''
                else
                  IconButton(
                    tooltip: 'Đặt tối đa',
                    visualDensity: VisualDensity.compact,
                    iconSize: 18,
                    onPressed: () => _set(row.key, row.max),
                    icon: const Icon(Icons.vertical_align_top_rounded),
                  ),
              ],
              tint: _reached(row)
                  ? scheme.primaryContainer.withValues(alpha: 0.35)
                  : null,
            ),
        ],
      ),
    );
  }

  bool _reached(TargetRow row) {
    final target = widget.targets[row.key] ?? 0;
    return target > 0 && row.current >= target;
  }
}

class TargetField extends StatefulWidget {
  final int value;
  final int max;
  final ValueChanged<int> onChanged;
  final String? hint;
  final TextAlign textAlign;

  const TargetField({
    super.key,
    required this.value,
    required this.max,
    required this.onChanged,
    this.hint,
    this.textAlign = TextAlign.end,
  });

  @override
  State<TargetField> createState() => _TargetFieldState();
}

class _TargetFieldState extends State<TargetField> {
  late final _controller = TextEditingController(text: _text(widget.value));

  static String _text(int value) => value == 0 ? '' : '$value';

  @override
  void didUpdateWidget(TargetField old) {
    super.didUpdateWidget(old);
    final typed = int.tryParse(_controller.text) ?? 0;
    if (typed != widget.value) _controller.text = _text(widget.value);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    textAlign: widget.textAlign,
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    decoration: InputDecoration(
      isDense: true,
      hintText: widget.hint,
      hintStyle: TextStyle(
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.35),
      ),
      border: const OutlineInputBorder(),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: Gap.s,
        vertical: 6,
      ),
    ),
    onChanged: (text) {
      final value = int.tryParse(text) ?? 0;
      final max = widget.max;
      widget.onChanged(max > 0 && value > max ? max : value);
    },
  );
}
