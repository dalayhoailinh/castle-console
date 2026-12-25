import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/tables/game_tables.dart';
import '../../../core/theme/app_theme.dart';
import '../../account_state/presentation/widgets/data_parts.dart';
import '../domain/goal_tree.dart';
import 'goal_tree_view.dart';
import 'stage_fight_texts.dart';
import 'stage_fighter.dart';

class AppGoalsInfo extends StatelessWidget {
  final StageFighter fighter;
  final GameTables tables;

  const AppGoalsInfo({super.key, required this.fighter, required this.tables});

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<StageFighter, StageFightState>(
        bloc: fighter,
        builder: (context, state) {
          final goal = state.goal;
          final lines = [
            if (state.aim case final aim?)
              'Ải đích: ${StageFightTexts.stage(aim)}',
            if (state.target case final target? when target != state.aim)
              'Đánh trước: ${StageFightTexts.stage(target)} '
                  '(đồ cho ải đích rơi sau ải này)',
            if (state.lineup case final l?)
              'Đội đang có tốt nhất: ${StageFightTexts.team(tables, l.team)}, '
                  'thắng ${l.wins} / ${l.seeds} trận mô phỏng',
            if (goal != null)
              'Đội chọn: ${StageFightTexts.team(tables, goal.team)}'
                  '${goal.steps.isEmpty ? ', đi đánh' : ', nâng rồi đánh'}',
            ?state.ladder,
            ?state.note,
          ];
          return DataCard(
            title: 'Thông tin',
            trailing: state.searching
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Gap.s,
              children: [for (final line in lines) Text(line)],
            ),
          );
        },
      );
}

class AppGoalsTree extends StatelessWidget {
  final StageFighter fighter;
  final GameTables tables;

  const AppGoalsTree({super.key, required this.fighter, required this.tables});

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<StageFighter, StageFightState>(
        bloc: fighter,
        builder: (context, state) {
          final stages = fighter.numbers().heroStages;
          final aim = state.aim;
          var tree =
              state.tree ??
              (aim == null || state.growing
                  ? null
                  : GoalNode(kind: GoalKind.fight, stage: aim));
          final best = state.lineup?.team;
          if (tree != null &&
              tree.plan == null &&
              best != null &&
              state.target == aim) {
            tree = tree.withBest(best);
          }
          return DataCard(
            title: 'Mục tiêu do app đặt',
            fill: true,
            child: switch (tree) {
              final tree? => GoalTreeView(
                tree: tree,
                tables: tables,
                stages: stages,
                busy: state.searching || state.growing,
                working: state.working,
              ),
              null when state.growing || state.searching => const Center(
                child: CircularProgressIndicator(),
              ),
              null => const Center(child: Text('Chưa có mục tiêu')),
            },
          );
        },
      );
}
