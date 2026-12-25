part of 'goal_tree_view.dart';

class _Place {
  final GoalNode node;
  final Rect rect;
  final int? parent;
  final String key;
  final bool lit;

  const _Place(this.node, this.rect, this.parent, this.key, this.lit);
}

class _Row {
  final HeroStage stage;
  final Rect rect;
  final bool way;
  final bool lit;

  const _Row(this.stage, this.rect, this.way, this.lit);
}

class _Layout {
  static const side = 56.0;
  static const gutter = 120.0;
  static const minWidth = 220.0;
  static const head = 28.0;
  static const row = 30.0;
  static const gap = 6.0;
  static const line = 20.0;
  static const shown = 4;

  final List<_Place> places;
  final List<_Row> rows;
  final List<(int, int)> links;
  final List<double> columns;
  final double top;
  final double width;
  final Size size;

  const _Layout(
    this.places,
    this.rows,
    this.links,
    this.columns,
    this.top,
    this.width,
    this.size,
  );

  static List<int> _heroesOf(GoalNode node) => node.kind == GoalKind.fight
      ? [...node.plan?.team ?? node.best]
      : [
          for (final h in {for (final n in node.needs) ...n.heroes}) h,
        ];

  static double heightOf(GoalNode node) {
    final lines = node.needs.length > shown ? shown + 1 : node.needs.length;
    final right = (node.kind == GoalKind.fight ? 1 : 0) + lines;
    final heroes = _heroesOf(node).isEmpty ? 0 : 44;
    return 26 + line * max(3, right) + heroes;
  }

  static (int, int) _keyOf(HeroStage s) => (s.mode, s.point);

  factory _Layout.of(
    GoalNode root,
    double total,
    Iterable<HeroStage> stages,
    int normalReached,
    bool Function(GoalNode node) isLit,
  ) {
    final nodes = <(GoalNode, int?, String, bool)>[];
    final onStage = <(int, int), List<int>>{};
    final stuck = <int>[];
    final way = <(int, int), bool>{};
    final cover = <(int, int), int>{};
    void walk(GoalNode node, int? parent, String path) {
      final stage = node.stage;
      final key = '$path/${node.kind.index}:${stage?.mode}:${stage?.point}';
      final index = nodes.length;
      final lit = isLit(node);
      nodes.add((node, parent, key, lit));
      if (stage == null) {
        stuck.add(index);
        cover[(0, 0)] ??= index;
      } else {
        (onStage[_keyOf(stage)] ??= []).add(index);
        cover[_keyOf(stage)] ??= index;
      }
      if (node.from case final from?) {
        way[_keyOf(from)] = (way[_keyOf(from)] ?? false) || lit;
      }
      for (final p in node.foldedStages) {
        way[p] = (way[p] ?? false) || lit;
        cover[p] ??= index;
      }
      for (final c in node.children) {
        walk(c, index, key);
      }
    }

    walk(root, null, '');
    final width = max(minWidth, (total - 2 * side - gutter) / 2);
    final columns = [side, side + width + gutter];
    final full = 2 * side + 2 * width + gutter;
    final rects = List.filled(nodes.length, Rect.zero);
    var top = gap;
    for (final i in stuck) {
      final h = heightOf(nodes[i].$1);
      rects[i] = Rect.fromLTWH((full - width) / 2, top, width, h);
      top += h + gap;
    }
    top += head;
    final rows = <_Row>[];
    var bottom = top;
    for (final (column, mode) in [
      (0, HeroStages.normalMode),
      (1, HeroStages.eliteMode),
    ]) {
      final x = columns[column];
      var y = top;
      final list = [
        for (final s in stages)
          if (s.mode == mode) s,
      ]..sort((a, b) => a.point.compareTo(b.point));
      for (final s in list) {
        final here = onStage[_keyOf(s)];
        if (here == null) {
          final lit = way[_keyOf(s)];
          final done =
              mode == HeroStages.normalMode && s.point <= normalReached;
          if (done && !s.starred && lit == null) continue;
          rows.add(
            _Row(s, Rect.fromLTWH(x, y, width, row), lit != null, lit ?? false),
          );
          y += row + gap;
          continue;
        }
        for (final i in here) {
          final h = heightOf(nodes[i].$1);
          rects[i] = Rect.fromLTWH(x, y, width, h);
          y += h + gap;
        }
      }
      bottom = max(bottom, y);
    }
    final places = [
      for (var i = 0; i < nodes.length; i++)
        _Place(nodes[i].$1, rects[i], nodes[i].$2, nodes[i].$3, nodes[i].$4),
    ];
    final wires = <(int, int)>{};
    for (final (from, to) in root.links) {
      final a = cover[from];
      final b = cover[to];
      if (a == null || b == null || a == b) continue;
      if (places[b].parent == a || places[a].parent == b) continue;
      wires.add(a < b ? (a, b) : (b, a));
    }
    return _Layout(
      places,
      rows,
      [...wires],
      columns,
      top,
      width,
      Size(full, bottom + 20),
    );
  }
}

class _Edges extends CustomPainter {
  static const amber = Color(0xFFEF9F27);

  final _Layout layout;
  final ThemeData theme;

  const _Edges(this.layout, this.theme);

  @override
  void paint(Canvas canvas, Size size) {
    final plain = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = theme.colorScheme.outline;
    final hot = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = amber;
    final extra = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = theme.colorScheme.outline.withValues(alpha: 0.5);
    for (final (i, j) in layout.links) {
      final a = layout.places[i];
      final b = layout.places[j];
      _wire(canvas, b.rect, a.rect, a.lit && b.lit ? hot : extra, false);
    }
    for (final p in layout.places) {
      if (p.parent == null) continue;
      final parent = layout.places[p.parent!];
      _wire(canvas, p.rect, parent.rect, p.lit && parent.lit ? hot : plain);
    }
  }

  void _wire(
    Canvas canvas,
    Rect from,
    Rect to,
    Paint paint, [
    bool head = true,
  ]) {
    final left = layout.columns.last;
    final inLeft = from.left < left;
    final Offset a, b, c1, c2;
    if (inLeft != (to.left < left)) {
      a = inLeft ? from.centerRight : from.centerLeft;
      b = inLeft ? to.centerLeft : to.centerRight;
      final bend = (b.dx - a.dx) / 2;
      c1 = a.translate(bend, 0);
      c2 = b.translate(-bend, 0);
    } else {
      final out = min(
        _Layout.side - 8,
        16 + (to.center.dy - from.center.dy).abs() / 40,
      );
      final bend = inLeft ? -out : out;
      a = inLeft ? from.centerLeft : from.centerRight;
      b = inLeft ? to.centerLeft : to.centerRight;
      c1 = a.translate(bend, 0);
      c2 = b.translate(bend, 0);
    }
    canvas.drawPath(
      Path()
        ..moveTo(a.dx, a.dy)
        ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, b.dx, b.dy),
      paint,
    );
    if (!head) return;
    final back = c2 - b;
    final dir = back / back.distance * 9;
    final side = Offset(-dir.dy, dir.dx) / 2;
    canvas.drawPath(
      Path()
        ..moveTo(b.dx, b.dy)
        ..lineTo(b.dx + dir.dx + side.dx, b.dy + dir.dy + side.dy)
        ..lineTo(b.dx + dir.dx - side.dx, b.dy + dir.dy - side.dy)
        ..close(),
      Paint()..color = paint.color,
    );
  }

  @override
  bool shouldRepaint(_Edges old) => old.layout != layout;
}
