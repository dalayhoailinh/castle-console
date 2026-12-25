import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../account_state/domain/entities/account_state.dart';
import '../../../account_state/domain/entities/quests.dart';
import '../../../account_state/presentation/cubit/account_state_cubit.dart';
import '../../domain/entities/account_settings.dart';
import '../cubit/settings_cubit.dart';
import 'draft_builder.dart';
import 'settings_cells.dart';
import 'target_table.dart';

class FestPage extends StatelessWidget {
  final SettingsCubit settings;
  final AccountStateCubit numbers;
  final GameTables tables;

  const FestPage({
    super.key,
    required this.settings,
    required this.numbers,
    required this.tables,
  });

  @override
  Widget build(BuildContext context) {
    final byType = <int, List<FestMission>>{};
    for (final m in tables.festMissions.values) {
      (byType[m.type] ??= []).add(m);
    }
    final types = byType.keys.toList()..sort();
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: numbers,
      builder: (context, state) {
        final fest = state.quests.fest;
        final offered = <int, int>{};
        for (final slot in [...?fest?.cells, ...?fest?.solos]) {
          final type = slot == null
              ? null
              : tables.festMissions[slot.key]?.type;
          if (type != null) offered[type] = (offered[type] ?? 0) + 1;
        }
        return DraftBuilder(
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
                  title: 'Hoàn thành nhiệm vụ Đại Hội Bang Phái',
                  cells: [
                    flag(BoolSetting.festMissions),
                    flag(BoolSetting.festSoloFirst),
                    Wide(Text(_status(fest))),
                  ],
                ),
                TargetTable(
                  title: 'Mục tiêu điểm',
                  nameTitle: 'Nhiệm vụ',
                  extraTitle: 'Điểm',
                  maxLabel: 'Nhận tất cả',
                  rows: [
                    for (final type in types)
                      TargetRow(
                        key: type,
                        name: byType[type]!.first.name,
                        extra: _points(byType[type]!),
                        current: offered[type] ?? 0,
                        max: _most(byType[type]!),
                      ),
                  ],
                  targets: s.targets(TargetSetting.festTypes),
                  onChanged: (value) =>
                      settings.setTargets(TargetSetting.festTypes, value),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: Gap.m),
                  child: Text(
                    'Mục tiêu = số điểm cao nhất được nhận cho loại nhiệm vụ đó '
                    '(0 = không nhận). Hiện tại = số ô trên bảng đang có loại đó. '
                    'Nhiệm vụ đủ tiến độ thì tự hoàn tất.',
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _status(GuildFest? fest) {
    if (fest == null) return 'Chưa có dữ liệu Đại Hội Bang Phái';
    final current = fest.current;
    final mission = current == null ? null : tables.festMissions[current.key];
    final closed = fest.error != null && fest.error != 0
        ? ' · bang chưa nhận được nhiệm vụ (mã ${fest.error})'
        : '';
    final doing = current == null
        ? 'không có nhiệm vụ đang làm'
        : 'đang làm "${mission?.name ?? 'mã ${current.key}'}": '
              '${thousands(fest.progress)} / '
              '${thousands(mission?.target(current.difficulty))}'
              '${fest.endsAt == null ? '' : ', hết hạn ${shortDateTime(fest.endsAt!)}'}';
    return 'Lượt còn lại: ${fest.turns} · $doing$closed';
  }

  static String _points(List<FestMission> missions) {
    final all = [
      for (final m in missions)
        for (final p in m.points)
          if (p > 0) p,
    ]..sort();
    if (all.isEmpty) return '—';
    return all.first == all.last ? '${all.first}' : '${all.first}–${all.last}';
  }

  static int _most(List<FestMission> missions) =>
      [for (final m in missions) ...m.points].fold(0, (a, b) => b > a ? b : a);
}
