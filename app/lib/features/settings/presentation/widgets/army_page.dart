import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/widgets/game_icon.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../account_state/domain/entities/account_state.dart';
import '../../../account_state/domain/troop_training.dart';
import '../../../account_state/presentation/account_state_texts.dart';
import '../../../account_state/presentation/cubit/account_state_cubit.dart';
import '../../domain/entities/account_settings.dart';
import '../cubit/settings_cubit.dart';
import 'draft_builder.dart';
import 'settings_cells.dart';
import 'target_table.dart';

class ArmyPage extends StatelessWidget {
  final SettingsCubit settings;
  final AccountStateCubit numbers;
  final GameTables tables;

  const ArmyPage({
    super.key,
    required this.settings,
    required this.numbers,
    required this.tables,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: numbers,
      builder: (context, state) => DraftBuilder(
        settings: settings,
        builder: (context, s) {
          Widget flag(BoolSetting setting) => FlagCell.of(
            setting: setting,
            value: s.flag(setting),
            onChanged: (value) => settings.setFlag(setting, value),
          );
          final capacity = TroopTraining.capacity(state, tables);
          return SettingsPage(
            groups: [
              SettingsGroup(
                title: 'Quân Lính',
                cells: [
                  flag(BoolSetting.autoTrain),
                  flag(BoolSetting.rotateTraining),
                  flag(BoolSetting.autoHeal),
                  flag(BoolSetting.healSanctuary),
                  flag(BoolSetting.takeAid),
                  NumberCell(
                    label: 'Giới hạn luyện lính doanh trại:',
                    value: s.number(IntSetting.barracksLimit),
                    range: 'Để 0 để luyện theo sức chứa doanh trại',
                    onChanged: (value) =>
                        settings.setNumber(IntSetting.barracksLimit, value),
                  ),
                  Text(
                    'Sức chứa doanh trại: '
                    '${capacity == null ? '—' : thousands(capacity)}',
                  ),
                ],
              ),
              TargetTable(
                title: 'Mục tiêu quân đội',
                nameTitle: 'Tên Lính',
                extraTitle: 'Tầng',
                rows: [
                  for (var tier = 1; tier <= TroopTraining.topTier; tier++)
                    for (var kind = 0; kind < 4; kind++)
                      TargetRow(
                        key: TargetKeys.troop(kind, tier),
                        name: AccountStateTexts.soldier(tables, kind, tier),
                        extra: '$tier',
                        current: TroopTraining.owned(state, kind, tier),
                        icon: GameIcon.soldier(
                          tables: tables,
                          troop: kind,
                          tier: tier,
                        ),
                      ),
                ],
                targets: s.targets(TargetSetting.troops),
                onChanged: (value) =>
                    settings.setTargets(TargetSetting.troops, value),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: Gap.m),
                child: Text(
                  'Bậc 5 luyện bằng vật liệu riêng: app chưa tự luyện.',
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class TrapsPage extends StatelessWidget {
  const TrapsPage({super.key});

  @override
  Widget build(BuildContext context) => const SettingsPage(groups: []);
}

class LunarGearPage extends StatelessWidget {
  const LunarGearPage({super.key});

  @override
  Widget build(BuildContext context) => const SettingsPage(groups: []);
}
