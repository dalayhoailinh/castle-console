import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_icon.dart';
import '../../../account_state/domain/entities/account_state.dart';
import '../../../account_state/domain/entities/hero.dart';
import '../../../account_state/presentation/account_state_texts.dart';
import '../../../account_state/presentation/widgets/data_parts.dart';
import '../../../autopilot/domain/hero_goals.dart';
import '../../../stage_fight/domain/campaign.dart';
import '../../../stage_fight/presentation/stage_fighter.dart';
import '../../domain/entities/account_settings.dart';
import 'hero_need_texts.dart';

class HeroOrderCard extends StatelessWidget {
  final StageFighter fighter;
  final AccountSettings settings;
  final AccountState state;
  final GameTables tables;

  const HeroOrderCard({
    super.key,
    required this.fighter,
    required this.settings,
    required this.state,
    required this.tables,
  });

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<StageFighter, StageFightState>(
        bloc: fighter,
        builder: (context, fight) {
          final goals = fight.goals;
          final app = Campaign.appOnly(settings, goals);
          final owned = {
            for (final h in state.heroes ?? const <OwnedHero>[]) h.heroId: h,
          };
          return DataCard(
            title: 'Thứ tự nâng',
            child: goals.isEmpty
                ? const Text('Đội chọn không cần nâng')
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: Gap.s,
                    children: [
                      for (final (i, id) in goals.keys.indexed)
                        _OrderRow(
                          place: i + 1,
                          hero: id,
                          owned: owned[id],
                          goal: goals[id]!,
                          need: HeroNeedTexts.of(
                            HeroGoals.need(id, state, app, tables),
                            tables,
                            state.lordLevel,
                          ),
                          now: fight.working?.$1 == id,
                          tables: tables,
                        ),
                    ],
                  ),
          );
        },
      );
}

class _OrderRow extends StatelessWidget {
  final int place;
  final int hero;
  final OwnedHero? owned;
  final HeroGoal goal;
  final String need;
  final bool now;
  final GameTables tables;

  const _OrderRow({
    required this.place,
    required this.hero,
    required this.owned,
    required this.goal,
    required this.need,
    required this.now,
    required this.tables,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final h = owned;
    final change = h == null
        ? 'chưa có'
        : [
            if (goal.level > h.level) 'cấp ${h.level}→${goal.level}',
            if (goal.rank > h.enhance) 'bậc ${h.enhance}→${goal.rank}',
            if (goal.star > h.star) 'sao ${h.star}→${goal.star}',
          ].join(' · ');
    return DecoratedBox(
      decoration: BoxDecoration(
        color: now ? theme.colorScheme.primaryContainer : null,
        borderRadius: BorderRadius.circular(Radii.tile),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Gap.s),
        child: Row(
          spacing: Gap.s,
          children: [
            Text('$place.', style: theme.textTheme.labelLarge),
            GameIcon(tables: tables, kind: 'hero', id: hero),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${AccountStateTexts.hero(tables, hero)}'
                    '${change.isEmpty ? '' : ': $change'}',
                    style: theme.textTheme.labelLarge,
                  ),
                  Text(need, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
