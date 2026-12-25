import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/tab_strip.dart';
import '../../domain/bag_resources.dart';
import '../../domain/entities/account_state.dart';
import '../../domain/resource_capacity.dart';
import '../account_state_texts.dart';
import '../cubit/account_state_cubit.dart';
import 'adventure_tab.dart';
import 'data_parts.dart';
import 'realm_tab.dart';

class ResourceMapTab extends StatelessWidget {
  final AccountStateCubit numbers;
  final GameTables tables;
  final Widget marches;
  final Widget map;

  const ResourceMapTab({
    super.key,
    required this.numbers,
    required this.tables,
    required this.marches,
    required this.map,
  });

  @override
  Widget build(BuildContext context) {
    return TabStrip(
      tabs: [
        TabEntry(
          'Tài nguyên',
          ListView(
            padding: const EdgeInsets.all(Gap.l),
            children: [ResourceTable(numbers: numbers, tables: tables)],
          ),
        ),
        TabEntry('Đạo quân', marches),
        TabEntry('Bản đồ', map),
        TabEntry('Cõi ảo ảnh', RealmTab(numbers: numbers, tables: tables)),
        TabEntry('Phiêu lưu', AdventureTab(numbers: numbers, tables: tables)),
      ],
    );
  }
}

class ResourceTable extends StatelessWidget {
  final AccountStateCubit numbers;
  final GameTables tables;

  const ResourceTable({super.key, required this.numbers, required this.tables});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: numbers,
      builder: (context, state) {
        final capacity = ResourceCapacity.of(tables, state);
        if (capacity == null) {
          return const DataHint('Khởi động để xem tài nguyên.');
        }
        final bag = state.bag;
        int? stock(ResourceKind kind) => state.resources[kind]?.stock;
        int bagTotal(ResourceKind kind) =>
            BagResources.total(bag ?? const {}, tables, kind);
        return DataCard(
          title: 'Tài nguyên',
          trailing: const DataHint('Chưa tính trang bị, skin, buff'),
          child: GridTable(
            columns: const [
              GridColumn('Tài nguyên', flex: 2),
              GridColumn('Đang có', flex: 2, numeric: true),
              GridColumn('Trong túi', flex: 2, numeric: true),
              GridColumn('Tổng', flex: 2, numeric: true),
              GridColumn('Nhà (+15 000)', flex: 2, numeric: true),
              GridColumn('Nghiên cứu', width: 100, numeric: true),
              GridColumn('Sức chứa', flex: 2, numeric: true),
            ],
            rows: [
              for (final MapEntry(key: kind, value: c) in capacity.entries)
                GridRow([
                  AccountStateTexts.resource(kind),
                  thousands(stock(kind)),
                  thousands(bag == null ? null : bagTotal(kind)),
                  thousands(
                    bag == null ? null : (stock(kind) ?? 0) + bagTotal(kind),
                  ),
                  thousands(c.flat),
                  AccountStateTexts.percent(c.percent),
                  c.percent == null ? notRead : thousands(c.total),
                ]),
            ],
          ),
        );
      },
    );
  }
}
