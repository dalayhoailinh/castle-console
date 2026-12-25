part of 'goal_tree_view.dart';

class _NodeBox extends StatelessWidget {
  static const amber = Color(0xFFEF9F27);

  final GoalNode node;
  final bool lit;
  final int? hero;
  final GameTables tables;

  const _NodeBox({
    required this.node,
    required this.lit,
    required this.hero,
    required this.tables,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hot = lit;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: hot ? amber.withValues(alpha: 0.16) : scheme.surfaceContainer,
        border: Border.all(
          color: hot ? amber : scheme.outlineVariant,
          width: hot ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _StageCell(node: node, lit: lit, tables: tables),
                ),
                VerticalDivider(width: 1, color: scheme.outlineVariant),
                Expanded(
                  child: _GoalCell(node: node, tables: tables),
                ),
              ],
            ),
          ),
          if (_Layout._heroesOf(node).isNotEmpty) ...[
            Divider(height: 1, color: scheme.outlineVariant),
            SizedBox(
              height: 43,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  spacing: 4,
                  children: [
                    for (final id in _Layout._heroesOf(node))
                      _HeroAvatar(
                        hero: id,
                        node: node,
                        raised: id == hero,
                        tables: tables,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StageCell extends StatelessWidget {
  final GoalNode node;
  final GameTables tables;

  final bool lit;

  const _StageCell({
    required this.node,
    required this.lit,
    required this.tables,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final stage = node.stage;
    final plan = node.plan;
    final from = node.from;
    final (title, sub) = switch (node.kind) {
      GoalKind.fight when from != null && node.stagesToPassFirst > 1 => (
        '${_mode(stage!.mode)} ${AccountStateTexts.stageNumber(stage)}',
        'qua ${AccountStateTexts.stageNumber(from)} … trước (${node.stagesToPassFirst} ải)',
      ),
      GoalKind.fight when from != null => (
        '${_mode(stage!.mode)} ${AccountStateTexts.stageNumber(stage)}',
        'qua ${_mode(from.mode)} ${AccountStateTexts.stageNumber(from)} trước',
      ),
      GoalKind.stuck => ('Không rơi ở ải nào', 'cửa hàng / sự kiện'),
      _ => (
        '${_mode(stage!.mode)} ${AccountStateTexts.stageNumber(stage)}',
        stage.name,
      ),
    };
    final tag = switch (node.kind) {
      GoalKind.stuck => 'kẹt',
      GoalKind.sweep => 'quét',
      GoalKind.fight when node.fought => 'đang đánh',
      GoalKind.fight when from != null => 'chờ ${node.stagesToPassFirst} ải',
      GoalKind.fight when plan == null => 'chưa qua',
      GoalKind.fight when plan!.steps.isEmpty => 'đánh được',
      GoalKind.fight => 'nâng rồi đánh',
    };
    return Padding(
      padding: const EdgeInsets.all(7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: text.labelLarge,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            sub,
            style: text.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          _Tag(label: tag, hot: lit),
        ],
      ),
    );
  }

  static String _mode(int mode) =>
      mode == HeroStages.eliteMode ? 'Ưu Việt' : 'Bình Thường';
}

class _GoalCell extends StatelessWidget {
  final GoalNode node;
  final GameTables tables;

  const _GoalCell({required this.node, required this.tables});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme.bodySmall;
    final needs = node.needs;
    return Padding(
      padding: const EdgeInsets.all(7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (node.kind == GoalKind.fight)
            Text('Qua ải', style: Theme.of(context).textTheme.labelLarge),
          for (final need in needs.take(_Layout.shown))
            Tooltip(
              message:
                  'Cho ${need.heroes.map((h) => AccountStateTexts.hero(tables, h)).join(', ')}',
              child: Text(
                '${_name(need.item)} ×${need.count}',
                style: text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          if (needs.length > _Layout.shown)
            Tooltip(
              message: [
                for (final n in needs.skip(_Layout.shown))
                  '${_name(n.item)} ×${n.count}',
              ].join('\n'),
              child: Text('+${needs.length - _Layout.shown} món', style: text),
            ),
        ],
      ),
    );
  }

  String _name(int item) => _itemName(tables, item);
}

class _HeroAvatar extends StatelessWidget {
  static const amber = Color(0xFFEF9F27);

  final int hero;
  final GoalNode node;
  final bool raised;
  final GameTables tables;

  const _HeroAvatar({
    required this.hero,
    required this.node,
    required this.raised,
    required this.tables,
  });

  @override
  Widget build(BuildContext context) {
    final plan = node.plan;
    final gives = [
      for (final n in node.needs)
        if (n.heroes.contains(hero)) '${_itemName(tables, n.item)} ×${n.count}',
    ];
    final changes = plan == null || node.kind != GoalKind.fight
        ? const <String>[]
        : GoalTree.changes(hero, plan);
    final what = node.kind == GoalKind.fight
        ? (changes.isEmpty ? 'giữ nguyên' : changes.join(', '))
        : 'lấy ${gives.join(', ')}';
    return Tooltip(
      message:
          '${AccountStateTexts.hero(tables, hero)}: $what'
          '${raised ? ' (đang nâng)' : ''}',
      child: raised
          ? DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: amber, width: 2),
                boxShadow: [
                  BoxShadow(color: amber.withValues(alpha: 0.7), blurRadius: 8),
                ],
              ),
              child: GameIcon(tables: tables, kind: 'hero', id: hero, size: 30),
            )
          : GameIcon(tables: tables, kind: 'hero', id: hero, size: 34),
    );
  }
}

class _Tag extends StatelessWidget {
  static const amber = Color(0xFFEF9F27);

  final String label;
  final bool hot;

  const _Tag({required this.label, required this.hot});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: hot
            ? amber.withValues(alpha: 0.35)
            : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

class _StageRow extends StatelessWidget {
  static const modes = ['Bình Thường', 'Ưu Việt'];

  final _Row row;
  final bool passed;

  const _StageRow({required this.row, required this.passed});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final stage = row.stage;
    final color = row.lit
        ? _NodeBox.amber
        : passed
        ? scheme.onSurface
        : scheme.onSurface.withValues(alpha: 0.45);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        border: Border.all(
          color: row.lit ? _NodeBox.amber : scheme.outlineVariant,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          spacing: 8,
          children: [
            SizedBox(
              width: 40,
              child: Text(
                AccountStateTexts.stageNumber(stage),
                style: theme.textTheme.labelMedium?.copyWith(color: color),
              ),
            ),
            Expanded(
              child: Text(
                stage.name,
                style: theme.textTheme.bodySmall?.copyWith(color: color),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (row.way)
              Text(
                'đi qua',
                style: theme.textTheme.labelSmall?.copyWith(color: color),
              )
            else if (!passed)
              Text(
                'chưa qua',
                style: theme.textTheme.labelSmall?.copyWith(color: color),
              ),
          ],
        ),
      ),
    );
  }
}

String _itemName(GameTables tables, int item) =>
    tables.heroMedals.containsKey(item)
    ? 'Huy chương ${AccountStateTexts.hero(tables, tables.heroMedals[item]!)}'
    : AccountStateTexts.item(tables, item);
