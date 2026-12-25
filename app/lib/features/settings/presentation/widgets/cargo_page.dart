import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../account_state/domain/entities/account_state.dart';
import '../../../account_state/presentation/account_state_texts.dart';
import '../../../account_state/presentation/cubit/account_state_cubit.dart';
import '../../../ledger/presentation/cubit/ledger_cubit.dart';
import '../../../ledger/presentation/widgets/cargo_ledger.dart';
import '../../domain/entities/account_settings.dart';
import '../cubit/settings_cubit.dart';
import 'draft_builder.dart';
import 'settings_cells.dart';

class CargoPage extends StatelessWidget {
  final SettingsCubit settings;
  final AccountStateCubit numbers;
  final GameTables tables;
  final LedgerCubit? ledger;

  const CargoPage({
    super.key,
    required this.settings,
    required this.numbers,
    required this.tables,
    this.ledger,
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
          final ship = state.quests.cargo;
          return SettingsPage(
            groups: [
              SettingsGroup(
                title: 'Thuyền Hàng',
                cells: [
                  flag(BoolSetting.cargoTrade),
                  Text(
                    'Đặt lại tiếp theo: '
                    '${ship == null ? '—' : shortDateTime(ship.resetAt.toLocal())}',
                  ),
                ],
              ),
              SettingsGroup(
                title: 'Tùy chọn trao đổi',
                cells: [
                  flag(BoolSetting.cargoResourceOnly),
                  flag(BoolSetting.cargoUseBag),
                  NumberCell.of(
                    setting: IntSetting.cargoMinStars,
                    value: s.number(IntSetting.cargoMinStars),
                    onChanged: (value) =>
                        settings.setNumber(IntSetting.cargoMinStars, value),
                  ),
                  NumberCell.of(
                    setting: IntSetting.cargoAnyPayStars,
                    value: s.number(IntSetting.cargoAnyPayStars),
                    onChanged: (value) =>
                        settings.setNumber(IntSetting.cargoAnyPayStars, value),
                  ),
                  const Wide(
                    Text(
                      'Hộp cùng loại mà nhận nhiều hơn trả thì luôn đổi, kể cả '
                      'khi loại đó không được tick ở dưới. 0 = tắt ô theo sao.',
                    ),
                  ),
                ],
              ),
              SettingsGroup(
                title: 'Tài nguyên dùng để đổi',
                cells: [
                  flag(BoolSetting.cargoPayFood),
                  flag(BoolSetting.cargoPayStone),
                  flag(BoolSetting.cargoPayWood),
                  flag(BoolSetting.cargoPayOre),
                  flag(BoolSetting.cargoPayGold),
                ],
              ),
              SettingsGroup(
                title: 'Không đổi lấy',
                cells: [
                  flag(BoolSetting.cargoSkipFood),
                  flag(BoolSetting.cargoSkipStone),
                  flag(BoolSetting.cargoSkipWood),
                  flag(BoolSetting.cargoSkipOre),
                  flag(BoolSetting.cargoSkipGold),
                  flag(BoolSetting.cargoSkipAnima),
                  flag(BoolSetting.cargoSkipLunite),
                  flag(BoolSetting.cargoSkipSpeedups),
                ],
              ),
              if (ship != null)
                SettingsGroup(
                  title: 'Hàng đang bán',
                  cells: [
                    for (var slot = 0; slot < ship.offers.length; slot++)
                      Wide(
                        Text(
                          'Ô ${slot + 1} (${ship.offers[slot].stars} sao): '
                          '${AccountStateTexts.cargo(tables, ship.offers[slot])}'
                          '${ship.isOpen(slot) ? '' : ' · đã đổi'}',
                        ),
                      ),
                  ],
                ),
              if (ledger case final ledger?)
                Padding(
                  padding: const EdgeInsets.all(Gap.m),
                  child: CargoLedger(ledger: ledger, tables: tables),
                ),
            ],
          );
        },
      ),
    );
  }
}
