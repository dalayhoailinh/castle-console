import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/widgets/game_icon.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/tab_strip.dart';
import '../../../account_state/domain/entities/account_state.dart';
import '../../../account_state/domain/entities/hero.dart';
import '../../../account_state/presentation/account_state_texts.dart';
import '../../../account_state/presentation/cubit/account_state_cubit.dart';
import '../../../account_state/presentation/widgets/data_parts.dart';
import '../../../autopilot/domain/hero_goals.dart';
import '../../domain/entities/account_settings.dart';
import '../../../stage_fight/presentation/app_goals_card.dart';
import '../../../stage_fight/presentation/stage_fighter.dart';
import '../cubit/settings_cubit.dart';
import 'draft_builder.dart';
import 'hero_need_texts.dart';
import 'hero_order_card.dart';
import 'settings_cells.dart';
import 'target_table.dart';

class HeroSettingsPage extends StatelessWidget {
  final SettingsCubit settings;
  final AccountStateCubit numbers;
  final GameTables tables;
  final StageFighter? fighter;

  const HeroSettingsPage({
    super.key,
    required this.settings,
    required this.numbers,
    required this.tables,
    this.fighter,
  });

  @override
  Widget build(BuildContext context) => TabStrip(
    tabs: [
      TabEntry('Cài Đặt', _HeroMainPage(settings: settings, tables: tables)),
      TabEntry(
        'Mục tiêu anh hùng',
        _HeroGoalsPage(
          settings: settings,
          numbers: numbers,
          tables: tables,
          fighter: fighter,
        ),
      ),
    ],
  );
}

class _HeroMainPage extends StatelessWidget {
  final SettingsCubit settings;
  final GameTables tables;

  const _HeroMainPage({required this.settings, required this.tables});

  @override
  Widget build(BuildContext context) => DraftBuilder(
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
            title: 'Anh Hùng',
            cells: [
              flag(BoolSetting.heroHire),
              flag(BoolSetting.heroRankUp),
              NumberCell.of(
                setting: IntSetting.heroMaxRank,
                value: s.number(IntSetting.heroMaxRank),
                onChanged: (value) =>
                    settings.setNumber(IntSetting.heroMaxRank, value),
              ),
              flag(BoolSetting.heroStarUp),
              flag(BoolSetting.heroLevelUp),
            ],
          ),
          SettingsGroup(
            title: 'Thuê Tướng',
            cells: [flag(BoolSetting.heroFreeDraw)],
          ),
          SettingsGroup(
            title: 'Cài đặt ải',
            cells: [
              flag(BoolSetting.heroStages),
              flag(BoolSetting.stageFight),
              ItemPicker(
                label: 'Chương',
                value: s.number(IntSetting.stageMode),
                entries: const [(1, 'Bình Thường'), (2, 'Ưu Việt')],
                onChanged: (value) =>
                    settings.setNumber(IntSetting.stageMode, value),
              ),
              flag(BoolSetting.stageSweep),
              flag(BoolSetting.stageSweep10),
              NumberCell.of(
                setting: IntSetting.stageKeepStamina,
                value: s.number(IntSetting.stageKeepStamina),
                onChanged: (value) =>
                    settings.setNumber(IntSetting.stageKeepStamina, value),
              ),
              flag(BoolSetting.stagePriority),
              flag(BoolSetting.stageTrophiesFirst),
              const Wide(
                Text(
                  'Quét Ải: lần lượt các ải đã qua (≥ 1 sao) của chương đã '
                  'chọn, khi đủ STA (+1 / 6 phút), chừa lại số STA tối thiểu '
                  '(10x Quét chỉ dùng khi đủ 10 trận mà vẫn còn mức đó). '
                  'Chế độ ưu tiên: theo thứ tự ở trang "Mục tiêu anh hùng", lấy '
                  'đồ (mảnh) còn thiếu cho bậc mục tiêu, huy chương cho sao mục '
                  'tiêu, rồi EXP khi kho EXP không đủ lên cấp mục tiêu. Cấp anh '
                  'hùng không vượt cấp lãnh chúa. Tự động đánh ải: đánh ải kế '
                  'tiếp của chương đã chọn: thử đội đang có (mô phỏng, dò lúc '
                  'bấm tuyệt kỹ), không thắng thì thử từng nấc nâng tướng và '
                  'chọn đội rẻ nhất; thiếu đồ rơi ở ải chưa qua thì đánh ải đó '
                  'trước. Khi bật, chỉ theo mục tiêu app đặt; bảng "Mục tiêu '
                  'anh hùng" của bạn tạm không dùng, tắt đi thì dùng lại.',
                ),
              ),
            ],
          ),
          SettingsGroup(
            title: 'Cài đặt Đấu Trường',
            cells: [
              flag(BoolSetting.arenaFight),
              flag(BoolSetting.arenaDefense),
              flag(BoolSetting.arenaGems),
              const Wide(
                Text(
                  'Đội = anh hùng hợp chủ đề tuần (ngôi sao vàng của game) trước, '
                  'thiếu thì bù người nhiều sao, bậc, cấp nhất (đội công và đội '
                  'thủ như nhau). Đánh đối thủ yếu hơn có hạng cao nhất; '
                  'cả 3 mạnh hơn thì làm mới một lần. Sức mạnh là ước lượng '
                  'cấp + 5 × bậc + 10 × sao, không phải số của game. Không mua '
                  'thêm lượt bằng Ngọc.',
                ),
              ),
            ],
          ),
        ],
      );
    },
  );
}

class _HeroGoalsPage extends StatelessWidget {
  final SettingsCubit settings;
  final AccountStateCubit numbers;
  final GameTables tables;
  final StageFighter? fighter;

  const _HeroGoalsPage({
    required this.settings,
    required this.numbers,
    required this.tables,
    this.fighter,
  });

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<AccountStateCubit, AccountState>(
        bloc: numbers,
        builder: (context, state) => DraftBuilder(
          settings: settings,
          builder: (context, s) => Padding(
            padding: const EdgeInsets.all(Gap.m),
            child: switch (fighter) {
              final fighter? when s.flag(BoolSetting.stageFight) => Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: Gap.m,
                children: [
                  Expanded(
                    flex: 3,
                    child: AppGoalsTree(fighter: fighter, tables: tables),
                  ),
                  Expanded(
                    flex: 2,
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: Gap.m,
                        children: [
                          AppGoalsInfo(fighter: fighter, tables: tables),
                          _KeepStarsCard(
                            tables: tables,
                            state: state,
                            chosen: s.list(ListSetting.keepStars),
                            onChanged: (ids) =>
                                settings.setList(ListSetting.keepStars, ids),
                          ),
                          HeroOrderCard(
                            fighter: fighter,
                            settings: s,
                            state: state,
                            tables: tables,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              _ => SingleChildScrollView(
                child: DataCard(
                  title: 'Mục tiêu anh hùng',
                  child: _HeroTable(
                    tables: tables,
                    state: state,
                    settings: s,
                    onChosen: (value) =>
                        settings.setList(ListSetting.heroPriority, value),
                    onTarget: settings.setTargets,
                  ),
                ),
              ),
            },
          ),
        ),
      );
}

class _KeepStarsCard extends StatelessWidget {
  final GameTables tables;
  final AccountState state;
  final List<int> chosen;
  final ValueChanged<List<int>> onChanged;

  const _KeepStarsCard({
    required this.tables,
    required this.state,
    required this.chosen,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final owned = [
      for (final h in state.heroes ?? const <OwnedHero>[]) h.heroId,
    ]..sort();
    return DataCard(
      title: 'Không nâng sao (vẫn lên cấp, mặc đồ)',
      child: Wrap(
        spacing: Gap.s,
        runSpacing: Gap.s,
        children: [
          for (final id in owned)
            FilterChip(
              label: Text(AccountStateTexts.hero(tables, id)),
              selected: chosen.contains(id),
              onSelected: (on) => onChanged(
                on
                    ? [...chosen, id]
                    : [
                        for (final c in chosen)
                          if (c != id) c,
                      ],
              ),
            ),
        ],
      ),
    );
  }
}

class _HeroTable extends StatelessWidget {
  static const _maxLevel = 60;

  final GameTables tables;
  final AccountState state;
  final AccountSettings settings;
  final ValueChanged<List<int>>? onChosen;
  final void Function(TargetSetting, Map<int, int>)? onTarget;

  const _HeroTable({
    required this.tables,
    required this.state,
    required this.settings,
    this.onChosen,
    this.onTarget,
  });

  @override
  Widget build(BuildContext context) {
    final chosen = settings.list(ListSetting.heroPriority);
    final owned = {
      for (final h in state.heroes ?? const <OwnedHero>[]) h.heroId: h,
    };
    int order(int id) => chosen.contains(id) ? chosen.indexOf(id) : 1 << 20;
    final heroes = {...tables.heroMedals.values}.toList()
      ..sort((a, b) {
        final byChosen = order(a) - order(b);
        if (byChosen != 0) return byChosen;
        final byOwned =
            (owned.containsKey(b) ? 1 : 0) - (owned.containsKey(a) ? 1 : 0);
        return byOwned != 0 ? byOwned : a.compareTo(b);
      });
    final tint = Theme.of(context).colorScheme.primaryContainer;
    return GridTable(
      columns: const [
        GridColumn('Ưu tiên', width: 60),
        GridColumn('Tên', flex: 3),
        GridColumn('Cấp', numeric: true, centered: true),
        GridColumn('→ cấp', centered: true),
        GridColumn('Bậc', numeric: true, centered: true),
        GridColumn('→ bậc', centered: true),
        GridColumn('Sao', numeric: true, centered: true),
        GridColumn('→ sao', centered: true),
        GridColumn('Huy Chương', numeric: true, centered: true),
        GridColumn('Đồ', numeric: true, centered: true),
        GridColumn('Đang làm / Kẹt', flex: 4),
      ],
      rows: [
        for (final id in heroes)
          _row(id, owned[id], chosen, tint.withValues(alpha: 0.35)),
      ],
    );
  }

  GridRow _row(int id, OwnedHero? hero, List<int> chosen, Color tint) {
    final goal = HeroGoals.of(id, hero, settings, tables);
    final ticked = chosen.contains(id);
    final need = HeroGoals.need(id, state, settings, tables);
    final doing = ticked ? HeroNeedTexts.of(need, tables, state.lordLevel) : '';
    Object field(TargetSetting kind, int goal, int max, String hint) {
      return TargetField(
        key: ValueKey('$kind:$id'),
        value: settings.targets(kind)[id] ?? 0,
        max: max,
        hint: hint,
        textAlign: TextAlign.center,
        onChanged: (value) =>
            onTarget!(kind, {...settings.targets(kind), id: value}),
      );
    }

    final level = goal.levelFromRank
        ? min(goal.level, HeroGoals.levelCap(state.lordLevel))
        : goal.level;
    return GridRow([
      Checkbox(
        value: ticked,
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        onChanged: (on) => onChosen!(
          on == true
              ? [...chosen, id]
              : [
                  for (final c in chosen)
                    if (c != id) c,
                ],
        ),
      ),
      IconName(
        icon: GameIcon(tables: tables, kind: 'hero', id: id),
        name:
            '${ticked ? '${chosen.indexOf(id) + 1}. ' : ''}'
            '${AccountStateTexts.hero(tables, id)}',
      ),
      hero == null ? '' : '${hero.level}',
      field(
        TargetSetting.heroLevel,
        level,
        _maxLevel,
        goal.levelFromRank ? '$level' : '',
      ),
      hero == null ? '' : '${hero.enhance}',
      field(
        TargetSetting.heroRank,
        goal.rank,
        HeroGoals.topRank,
        '${settings.number(IntSetting.heroMaxRank)}',
      ),
      hero == null ? 'Chưa có' : '${hero.star}',
      field(
        TargetSetting.heroStar,
        goal.star,
        HeroGoals.maxStar,
        '${HeroGoals.maxStar}',
      ),
      _medals(id, hero),
      hero == null ? '' : '${hero.equipped} / 6',
      if (doing.isEmpty)
        ''
      else
        Tooltip(
          message: doing,
          child: Text(doing, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
    ], tint: ticked && need is HeroGoalReached ? tint : null);
  }

  String _medals(int id, OwnedHero? hero) {
    final item = tables.medalOf(id);
    final have = item == null ? 0 : state.bag?[item] ?? 0;
    final star = hero?.star ?? 0;
    return star >= HeroGoals.medals.length
        ? '$have (tối đa)'
        : '$have / ${HeroGoals.medals[star]}';
  }
}
