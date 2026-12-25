import 'package:flutter/material.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/utils/format.dart';
import '../../../account_state/presentation/account_state_texts.dart';
import '../../../autopilot/domain/auto_planner.dart';
import '../../domain/entities/account_settings.dart';
import '../cubit/settings_cubit.dart';
import '../settings_texts.dart';
import 'draft_builder.dart';
import 'settings_cells.dart';

class GemsCoinsPage extends StatelessWidget {
  final SettingsCubit settings;
  final GameTables tables;

  const GemsCoinsPage({
    super.key,
    required this.settings,
    required this.tables,
  });

  @override
  Widget build(BuildContext context) {
    final shields = [
      for (final p in tables.storeItems)
        if (p.gems > 0)
          if (tables.itemEffects[p.item] case final e?
              when e.kind == AutoPlanner.kindProtection &&
                  e.effect == AutoPlanner.effectShield)
            (e.value, p.item, p.gems),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    final coinItems = <int, int>{};
    for (final p in tables.storeItems) {
      if (p.coins <= 0 || p.count != 1) continue;
      final known = coinItems[p.item];
      if (known == null || p.coins < known) coinItems[p.item] = p.coins;
    }
    return DraftBuilder(
      settings: settings,
      builder: (context, s) {
        Widget flag(BoolSetting setting) => FlagCell.of(
          setting: setting,
          value: s.flag(setting),
          onChanged: (value) => settings.setFlag(setting, value),
        );
        Widget number(IntSetting setting) => NumberCell.of(
          setting: setting,
          value: s.number(setting),
          onChanged: (value) => settings.setNumber(setting, value),
        );
        Widget item(IntSetting setting, List<(int, String)> entries) =>
            ItemPicker(
              label: SettingsTexts.number(setting),
              value: s.number(setting),
              entries: entries,
              onChanged: (value) => settings.setNumber(setting, value),
            );
        return SettingsPage(
          groups: [
            SettingsGroup(
              title: 'Ngọc',
              cells: [
                flag(BoolSetting.spendGems),
                flag(BoolSetting.gemWithdraw),
                flag(BoolSetting.gemShield),
                flag(BoolSetting.rentBuildQueue),
                item(IntSetting.gemShieldItem, [
                  for (final (_, id, gems) in shields)
                    (
                      id,
                      '${AccountStateTexts.item(tables, id)}: ${thousands(gems)} Ngọc',
                    ),
                ]),
                const Wide(
                  Text(
                    'Vật phẩm thiết yếu để nâng cấp công trình '
                    '(Búa Vàng, Cuốc chim Pha lê, Còng Thép, v.v.)',
                  ),
                ),
                flag(BoolSetting.buyGoldHammer),
                flag(BoolSetting.buySteelCuffs),
                flag(BoolSetting.buySoulCrystal),
                flag(BoolSetting.buyCrystalPickaxe),
                flag(BoolSetting.buyWarTome),
                number(IntSetting.gemReserve),
              ],
            ),
            SettingsGroup(
              title: 'Xu Bang hội',
              cells: [
                flag(BoolSetting.spendCoins),
                flag(BoolSetting.coinShield),
                flag(BoolSetting.coinWithdraw),
                flag(BoolSetting.coinGatherBoost),
                flag(BoolSetting.coinFoodBoost),
                flag(BoolSetting.coinStoneBoost),
                flag(BoolSetting.coinWoodBoost),
                flag(BoolSetting.coinOreBoost),
                flag(BoolSetting.coinGoldBoost),
                number(IntSetting.coinVipLevel),
                number(IntSetting.coinReserve),
                flag(BoolSetting.coinExtraBuy),
                item(IntSetting.coinExtraItem, [
                  for (final MapEntry(key: id, value: coins)
                      in coinItems.entries)
                    (
                      id,
                      '${AccountStateTexts.item(tables, id)}: ${thousands(coins)} Xu',
                    ),
                ]),
                number(IntSetting.coinMax),
              ],
            ),
          ],
        );
      },
    );
  }
}
