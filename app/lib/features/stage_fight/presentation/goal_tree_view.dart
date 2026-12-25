import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/tables/game_tables.dart';
import '../../../core/widgets/game_icon.dart';
import '../../account_state/domain/entities/hero_stages.dart';
import '../../account_state/presentation/account_state_texts.dart';
import '../domain/goal_tree.dart';

part 'goal_tree_layout.dart';
part 'goal_tree_cells.dart';

class GoalTreeView extends StatefulWidget {
  final GoalNode tree;
  final GameTables tables;
  final HeroStages? stages;
  final bool busy;
  final (int, HeroStage?)? working;

  const GoalTreeView({
    super.key,
    required this.tree,
    required this.tables,
    this.stages,
    this.busy = false,
    this.working,
  });

  @override
  State<GoalTreeView> createState() => _GoalTreeViewState();
}

class _GoalTreeViewState extends State<GoalTreeView> {
  static const margin = 300.0;

  final scroll = ScrollController();
  final built = <String, (GoalNode, bool, int?, Widget)>{};
  _Layout? layout;
  double laidWidth = 0;
  bool moved = false;

  bool isLit(GoalNode node) {
    if (node.active) return true;
    final swept = widget.working?.$2;
    if (swept == null) return false;
    final stage = node.stage;
    if (node.kind == GoalKind.sweep && stage != null) {
      return (stage.mode, stage.point) == (swept.mode, swept.point);
    }
    return node.children.any(isLit);
  }

  _Layout layoutFor(double width) {
    final had = layout;
    if (had != null && width == laidWidth) return had;
    laidWidth = width;
    return layout = _Layout.of(
      widget.tree,
      width,
      widget.tables.heroStages.values,
      widget.stages?.normalReached ?? 0,
      isLit,
    );
  }

  @override
  void didUpdateWidget(GoalTreeView old) {
    super.didUpdateWidget(old);
    if (!identical(old.tree, widget.tree) ||
        old.working != widget.working ||
        old.stages?.normalReached != widget.stages?.normalReached) {
      layout = null;
    }
    if (old.tree.stage != widget.tree.stage) moved = false;
  }

  @override
  void dispose() {
    scroll.dispose();
    return super.dispose();
  }

  void focus(double viewHeight) {
    final shown = layout;
    if (shown == null || !scroll.hasClients) return;
    final at = shown.places.first.rect.center.dy - viewHeight / 2;
    scroll.jumpTo(at.clamp(0, scroll.position.maxScrollExtent));
  }

  Widget boxOf(_Place p, int? hero) {
    final had = built[p.key];
    if (had case (final node, final lit, final h, final child)
        when identical(node, p.node) && lit == p.lit && h == hero) {
      return child;
    }
    final child = _NodeBox(
      node: p.node,
      lit: p.lit,
      hero: hero,
      tables: widget.tables,
    );
    built[p.key] = (p.node, p.lit, hero, child);
    return child;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final shown = layoutFor(box.maxWidth);
      if (!moved) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || moved) return;
          moved = true;
          focus(box.maxHeight);
        });
      }
      final hero = widget.working?.$1;
      final stages = widget.stages;
      return Stack(
        children: [
          Scrollbar(
            controller: scroll,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: scroll,
              child: SizedBox(
                width: shown.size.width,
                height: shown.size.height,
                child: ListenableBuilder(
                  listenable: scroll,
                  builder: (context, _) {
                    final top = scroll.hasClients ? scroll.offset : 0.0;
                    final band = Rect.fromLTWH(
                      0,
                      top - margin,
                      shown.size.width,
                      box.maxHeight + 2 * margin,
                    );
                    return Stack(
                      children: [
                        CustomPaint(
                          size: shown.size,
                          painter: _Edges(shown, Theme.of(context)),
                        ),
                        for (final (i, name) in _StageRow.modes.indexed)
                          Positioned(
                            left: shown.columns[i],
                            top: shown.top - _Layout.head,
                            child: Text(
                              name,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                        for (final r in shown.rows)
                          if (band.overlaps(r.rect))
                            Positioned.fromRect(
                              rect: r.rect,
                              child: _StageRow(
                                row: r,
                                passed:
                                    stages?.passed(
                                      r.stage.mode,
                                      r.stage.point,
                                    ) ??
                                    true,
                              ),
                            ),
                        for (final p in shown.places)
                          if (band.overlaps(p.rect))
                            Positioned.fromRect(
                              key: ValueKey(p.key),
                              rect: p.rect,
                              child: boxOf(p, hero),
                            ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          if (widget.busy)
            const Positioned(
              left: 8,
              top: 8,
              child: SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 3),
              ),
            ),
          Positioned(
            right: 16,
            top: 8,
            child: IconButton.filledTonal(
              tooltip: 'Tới ải đích',
              icon: const Icon(Icons.my_location),
              onPressed: () => focus(box.maxHeight),
            ),
          ),
        ],
      );
    },
  );
}
