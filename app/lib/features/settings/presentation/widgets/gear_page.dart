import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/widgets/game_icon.dart';
import '../../../account_state/domain/entities/account_state.dart';
import '../../../account_state/domain/entities/lord_gear.dart';
import '../../../account_state/presentation/account_state_texts.dart';
import '../../../account_state/presentation/cubit/account_state_cubit.dart';
import '../../../account_state/presentation/widgets/data_parts.dart';
import '../../domain/entities/account_settings.dart';
import '../cubit/settings_cubit.dart';
import '../settings_texts.dart';
import 'draft_builder.dart';
import 'settings_cells.dart';

class GearPage extends StatelessWidget {
  final SettingsCubit settings;
  final AccountStateCubit numbers;
  final GameTables tables;

  const GearPage({
    super.key,
    required this.settings,
    required this.numbers,
    required this.tables,
  });

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<AccountStateCubit, AccountState>(
    bloc: numbers,
    builder: (context, state) => DraftBuilder(
      settings: settings,
      builder: (context, s) => SettingsPage(
        groups: [
          SettingsGroup(
            title: 'Trang Bị',
            cells: [
              FlagCell.of(
                setting: BoolSetting.autoSwitchGear,
                value: s.flag(BoolSetting.autoSwitchGear),
                onChanged: (value) =>
                    settings.setFlag(BoolSetting.autoSwitchGear, value),
              ),
              ItemPicker(
                label: SettingsTexts.number(IntSetting.idleGearSet),
                value: s.number(IntSetting.idleGearSet),
                entries: [
                  for (final (i, name) in SettingsTexts.idleGearSets.indexed)
                    (i, name),
                ],
                onChanged: (value) =>
                    settings.setNumber(IntSetting.idleGearSet, value),
              ),
              NumberCell.of(
                setting: IntSetting.idleGearSeconds,
                value: s.number(IntSetting.idleGearSeconds),
                onChanged: (value) =>
                    settings.setNumber(IntSetting.idleGearSeconds, value),
              ),
              const Wide(
                Text(
                  'Trước khi xây, nghiên cứu, luyện lính, huấn luyện Cộng Sự '
                  'hay hợp nhất: mặc món trong tủ hợp việc đó nhất. Thu thập, '
                  'săn quái bật ở trang của chúng. Đồ không tự trả lại; muốn '
                  'về một bộ khi rảnh thì chọn bộ nhàn rỗi.',
                ),
              ),
            ],
          ),
          DataCard(
            title: 'Trang bị trong tủ',
            child: _GearTable(tables: tables, gear: state.gear),
          ),
        ],
      ),
    ),
  );
}

class _GearTable extends StatelessWidget {
  static const _colours = ['', 'Trắng', 'Xanh Lá', 'Xanh Dương', 'Tím', 'Vàng'];

  final GameTables tables;
  final GearState gear;

  const _GearTable({required this.tables, required this.gear});

  @override
  Widget build(BuildContext context) {
    final worn = gear.worn;
    if (worn == null) return const Text('Chưa có danh sách trang bị');
    final slotOf = {
      for (final (slot, piece) in worn.indexed) ?piece?.serial: slot,
    };
    final pieces = gear.owned.values.toList()
      ..sort((a, b) {
        final byWorn =
            (slotOf.containsKey(b.serial) ? 1 : 0) -
            (slotOf.containsKey(a.serial) ? 1 : 0);
        return byWorn != 0 ? byWorn : a.item.compareTo(b.item);
      });
    return GridTable(
      columns: const [
        GridColumn('Tên', flex: 4),
        GridColumn('Loại', flex: 2),
        GridColumn('Chất Lượng', flex: 2),
        GridColumn('Trạng Thái', flex: 3),
      ],
      rows: [
        for (final piece in pieces)
          GridRow([
            IconName(
              icon: GameIcon(tables: tables, kind: 'item', id: piece.item),
              name: AccountStateTexts.item(tables, piece.item),
            ),
            _kind(piece),
            _colours.elementAtOrNull(piece.colour) ?? 'Màu ${piece.colour}',
            switch (slotOf[piece.serial]) {
              final slot? => 'Đang trang bị (ô ${slot + 1})',
              null => 'Trong tủ',
            },
          ]),
      ],
    );
  }

  String _kind(LordGear piece) => switch (tables.gearKinds[piece.item]?.$1) {
    21 => 'Mũ',
    22 => 'Giáp',
    23 => 'Chân',
    24 => 'Tay thuận',
    25 => 'Tay nghịch',
    26 => 'Phụ kiện',
    _ => '',
  };
}
