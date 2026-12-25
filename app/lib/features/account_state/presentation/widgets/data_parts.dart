import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/narrow.dart';

export 'data_controls.dart';

class GridColumn {
  final String title;
  final int flex;
  final double? width;
  final bool numeric;
  final bool centered;

  const GridColumn(
    this.title, {
    this.flex = 1,
    this.width,
    this.numeric = false,
    this.centered = false,
  });
}

class GridRow {
  final List<Object> cells;
  final Color? tint;
  final VoidCallback? onTap;

  const GridRow(this.cells, {this.tint, this.onTap});
}

class _GridLook {
  static const rowHeight = 32.0;
  static const _flexLeast = 44.0;

  final BuildContext context;
  final List<GridColumn> columns;

  const _GridLook(this.context, this.columns);

  ThemeData get _theme => Theme.of(context);

  double get _least => columns.fold(
    Gap.m * 2,
    (sum, c) => sum + (c.width ?? c.flex * _flexLeast),
  );

  Widget swiped(Widget table) => LayoutBuilder(
    builder: (context, box) => box.maxWidth >= _least
        ? table
        : SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(width: _least, child: table),
          ),
  );

  Widget header() {
    final scheme = _theme.colorScheme;
    return Container(
      height: rowHeight,
      padding: const EdgeInsets.symmetric(horizontal: Gap.m),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: _cells(
        [for (final c in columns) c.title],
        _theme.textTheme.labelMedium?.copyWith(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget row(int index, GridRow row) {
    final scheme = _theme.colorScheme;
    final onTap = row.onTap;
    final box = Container(
      height: rowHeight,
      padding: const EdgeInsets.symmetric(horizontal: Gap.m),
      color:
          row.tint ??
          (index.isOdd
              ? scheme.surfaceContainerHigh.withValues(alpha: 0.5)
              : null),
      child: _cells(row.cells, _theme.textTheme.bodyMedium),
    );
    return onTap == null ? box : InkWell(onTap: onTap, child: box);
  }

  Widget empty(String text) => Padding(
    padding: const EdgeInsets.all(Gap.m),
    child: Text(
      text,
      style: _theme.textTheme.bodySmall?.copyWith(
        color: _theme.colorScheme.onSurfaceVariant,
      ),
    ),
  );

  Widget _cells(List<Object> cells, TextStyle? style) => Row(
    children: [
      for (var c = 0; c < columns.length; c++)
        _cell(columns[c], c < cells.length ? cells[c] : '', style),
    ],
  );

  Widget _cell(GridColumn column, Object value, TextStyle? style) {
    final child = value is Widget
        ? Align(
            alignment: column.centered
                ? Alignment.center
                : Alignment.centerLeft,
            child: value,
          )
        : Text(
            '$value',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: column.centered
                ? TextAlign.center
                : column.numeric
                ? TextAlign.end
                : TextAlign.start,
            style: column.numeric
                ? style?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  )
                : style,
          );
    final padded = Padding(
      padding: const EdgeInsets.symmetric(horizontal: Gap.xs),
      child: child,
    );
    final width = column.width;
    return width != null
        ? SizedBox(width: width, child: padded)
        : Expanded(flex: column.flex, child: padded);
  }
}

class GridTable extends StatelessWidget {
  final List<GridColumn> columns;
  final List<GridRow> rows;
  final String empty;

  const GridTable({
    super.key,
    required this.columns,
    required this.rows,
    this.empty = 'Không có.',
  });

  @override
  Widget build(BuildContext context) {
    final look = _GridLook(context, columns);
    return look.swiped(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          look.header(),
          if (rows.isEmpty) look.empty(empty),
          for (var i = 0; i < rows.length; i++) look.row(i, rows[i]),
        ],
      ),
    );
  }
}

class LazyGridCard extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final List<GridColumn> columns;
  final List<GridRow> rows;
  final String empty;

  const LazyGridCard({
    super.key,
    required this.title,
    required this.columns,
    required this.rows,
    this.trailing,
    this.empty = 'Không có.',
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final look = _GridLook(context, columns);
    final trailing = this.trailing;
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.tile),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Gap.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CardHead(title: title, trailing: trailing),
            const SizedBox(height: Gap.s),
            Expanded(
              child: look.swiped(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    look.header(),
                    Expanded(
                      child: rows.isEmpty
                          ? Align(
                              alignment: Alignment.topLeft,
                              child: look.empty(empty),
                            )
                          : ListView.builder(
                              itemExtent: _GridLook.rowHeight,
                              itemCount: rows.length,
                              itemBuilder: (context, i) => look.row(i, rows[i]),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DataCard extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? trailing;
  final bool fill;

  const DataCard({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.fill = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final trailing = this.trailing;
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.tile),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Gap.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CardHead(title: title, trailing: trailing),
            const SizedBox(height: Gap.s),
            if (fill) Expanded(child: child) else child,
          ],
        ),
      ),
    );
  }
}

class StatTile {
  final String label;
  final String value;
  final IconData icon;
  final bool warn;

  const StatTile(this.label, this.value, this.icon, {this.warn = false});
}

class StatStrip extends StatelessWidget {
  static const _tileWidth = 170.0;
  static const _phoneTile = 158.0;

  final List<StatTile> tiles;

  const StatStrip(this.tiles, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Wrap(
      spacing: Gap.s,
      runSpacing: Gap.s,
      children: [
        for (final tile in tiles)
          Container(
            width: isNarrow(context) ? _phoneTile : _tileWidth,
            padding: const EdgeInsets.symmetric(
              horizontal: Gap.m,
              vertical: Gap.s,
            ),
            decoration: BoxDecoration(
              color: tile.warn
                  ? scheme.errorContainer
                  : scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(Radii.tile),
            ),
            child: Row(
              children: [
                Icon(
                  tile.icon,
                  size: 18,
                  color: tile.warn ? scheme.onErrorContainer : scheme.primary,
                ),
                const SizedBox(width: Gap.s),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tile.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        tile.value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class DataPage extends StatelessWidget {
  static const _twoColumnsFrom = 1000.0;

  final List<StatTile> tiles;
  final List<Widget> cards;
  final List<Widget> wideCards;

  const DataPage({
    super.key,
    this.tiles = const [],
    this.cards = const [],
    this.wideCards = const [],
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final inner = box.maxWidth - 2 * Gap.l;
        final two = box.maxWidth >= _twoColumnsFrom && cards.length > 1;
        final half = (inner - Gap.l) / 2;
        return ListView(
          padding: const EdgeInsets.all(Gap.l),
          children: [
            if (tiles.isNotEmpty) ...[
              StatStrip(tiles),
              const SizedBox(height: Gap.l),
            ],
            if (two)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: half, child: _column(cards, 0)),
                  const SizedBox(width: Gap.l),
                  SizedBox(width: half, child: _column(cards, 1)),
                ],
              )
            else
              _column(cards, null),
            for (final card in wideCards) ...[
              const SizedBox(height: Gap.l),
              card,
            ],
          ],
        );
      },
    );
  }

  static Widget _column(List<Widget> cards, int? side) {
    final mine = [
      for (var i = 0; i < cards.length; i++)
        if (side == null || i % 2 == side) cards[i],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < mine.length; i++) ...[
          if (i > 0) const SizedBox(height: Gap.l),
          mine[i],
        ],
      ],
    );
  }
}

class DataHint extends StatelessWidget {
  final String text;

  const DataHint(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class WaitingForData extends StatelessWidget {
  final String text;

  const WaitingForData(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Center(child: DataHint(text));
}

class _CardHead extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const _CardHead({required this.title, this.trailing});

  @override
  Widget build(BuildContext context) => OverflowBar(
    alignment: MainAxisAlignment.spaceBetween,
    spacing: Gap.s,
    overflowSpacing: Gap.s,
    children: [
      Text(
        title,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(fontWeight: FontWeight.w600),
      ),
      ?trailing,
    ],
  );
}
