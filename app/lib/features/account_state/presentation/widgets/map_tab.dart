import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/utils/coordinates.dart';
import '../../../../core/utils/format.dart';
import '../../domain/entities/account_state.dart';
import '../../domain/entities/lord_fate.dart';
import '../../domain/entities/world.dart';
import '../../domain/repositories/game_requests.dart';
import '../account_state_texts.dart';
import '../cubit/account_state_cubit.dart';
import 'data_parts.dart';

enum MapPart { map, reports }

class MapTab extends StatelessWidget {
  final MapPart part;
  final AccountStateCubit numbers;
  final GameTables tables;
  final GameRequests? requests;

  const MapTab({
    super.key,
    required this.part,
    required this.numbers,
    required this.tables,
    this.requests,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: numbers,
      builder: (context, state) {
        final map = state.map;
        if (map == const MapState()) {
          return const WaitingForData('Khởi động để xem bản đồ.');
        }
        final marches = map.marches;
        final prison = map.prison;
        final meta = map.reportMeta;
        final unread = meta?.where((r) => !r.isRead).length;
        final perKind = <int, int>{};
        for (final r in meta ?? const <ReportMeta>[]) {
          perKind[r.kind] = (perKind[r.kind] ?? 0) + 1;
        }
        return switch (part) {
          MapPart.map => DataPage(
            tiles: [
              StatTile(
                'Đoàn quân đang dùng',
                marches == null
                    ? notRead
                    : '${marches.where((m) => m.slot != March.huntSlot).length}'
                          ' / ${map.marchSlots ?? notRead}',
                Icons.directions_walk_rounded,
              ),
              StatTile(
                'Địch đang tới',
                '${map.watchLines.length}',
                Icons.warning_amber_rounded,
                warn: map.watchLines.isNotEmpty,
              ),
              StatTile(
                'Tù binh',
                prison == null ? notRead : '${prison.prisoners}',
                Icons.lock_rounded,
              ),
            ],
            cards: [
              DataCard(
                title: 'Đạo quân',
                child: EverySecond(
                  builder: (now) => GridTable(
                    columns: const [
                      GridColumn('Loại', flex: 3),
                      GridColumn('Điểm Đến', flex: 2),
                      GridColumn('Cấp', width: 48, numeric: true),
                      GridColumn('Quân Đội', flex: 2, numeric: true),
                      GridColumn('Thông tin điểm đến', flex: 4),
                      GridColumn('Thời Gian', width: 90, numeric: true),
                    ],
                    rows: [
                      for (final m in marches ?? const <March>[])
                        _march(m, map.tiles[(m.zone, m.point)], now),
                    ],
                    empty: marches == null
                        ? 'Chưa nhận gói đạo quân.'
                        : 'Không có đạo quân nào ngoài thành.',
                  ),
                ),
              ),
              DataCard(
                title: 'Tháp canh',
                child: GridTable(
                  columns: const [
                    GridColumn('Đang tới', flex: 3),
                    GridColumn('Tới lúc', flex: 2, numeric: true),
                  ],
                  rows: [
                    for (final line in map.watchLines)
                      GridRow([
                        AccountStateTexts.watchKind(line.kind) +
                            (line.slot == null ? '' : ' (đạo quân)'),
                        clockTime(line.arrivesAt),
                      ]),
                  ],
                  empty: 'Không có đạo quân địch nào đang tới.',
                ),
              ),
              DataCard(
                title: 'Nhà tù',
                child: GridTable(
                  columns: const [
                    GridColumn('Mục', flex: 3),
                    GridColumn('Giá trị', flex: 2, numeric: true),
                  ],
                  rows: [
                    GridRow([
                      'Tù binh đang giữ',
                      prison == null ? notRead : '${prison.prisoners}',
                    ]),
                    GridRow([
                      'Cấp tù binh cao nhất',
                      prison == null ? notRead : '${prison.highestLevel}',
                    ]),
                    GridRow([
                      'Lãnh chúa',
                      AccountStateTexts.lordFate(map.lord, DateTime.now()),
                    ]),
                    if (map.lord case LordCaptive(:final executableFrom?))
                      GridRow([
                        'Có thể bị hành quyết từ',
                        shortDateTime(executableFrom),
                      ]),
                  ],
                ),
              ),
            ],
          ),
          MapPart.reports => DataPage(
            tiles: [
              StatTile(
                'Báo cáo chưa đọc',
                unread == null ? notRead : '$unread / ${meta!.length}',
                Icons.description_rounded,
              ),
            ],
            cards: [
              DataCard(
                title: 'Hộp báo cáo',
                child: GridTable(
                  columns: const [
                    GridColumn('Loại', flex: 3),
                    GridColumn('Số', flex: 2, numeric: true),
                  ],
                  rows: [
                    for (final kind in perKind.keys.toList()..sort())
                      GridRow([
                        AccountStateTexts.reportKind(kind),
                        '${perKind[kind]}',
                      ]),
                  ],
                  empty: meta == null
                      ? 'Chưa nhận danh sách báo cáo.'
                      : 'Trống.',
                ),
              ),
            ],
            wideCards: [
              if (requests case final requests?)
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.tonalIcon(
                    onPressed: () {
                      final ids = GameRequests.newest([
                        for (final r in meta ?? const <ReportMeta>[]) r.id,
                      ]);
                      final ok = ids.isNotEmpty && requests.readReports(ids);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            ok
                                ? 'Đã xin ${ids.length} báo cáo mới nhất.'
                                : ids.isEmpty
                                ? 'Hộp báo cáo trống.'
                                : 'Phiên chưa vào game: bấm Khởi động trước.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('Đọc 10 báo cáo mới nhất'),
                  ),
                ),
              DataCard(
                title: 'Báo cáo mới nhận trong phiên',
                child: GridTable(
                  columns: const [
                    GridColumn('Loại', width: 90),
                    GridColumn('Ai / gì', flex: 4),
                    GridColumn('Nơi', flex: 2),
                    GridColumn('Kết quả', flex: 2),
                    GridColumn('Lúc', width: 100, numeric: true),
                  ],
                  rows: [for (final r in map.reports) _report(r)],
                  empty: 'Chưa có báo cáo mới.',
                ),
              ),
            ],
          ),
        };
      },
    );
  }

  // "cấp 1 · còn 48%"
  String _hit(ReportSummary r) {
    final level = r.monsterLevel == null ? '' : 'cấp ${r.monsterLevel}';
    final after = r.healthAfter;
    final max = r.healthMax;
    if (after == null || max == null || max == 0) return level;
    return after == 0
        ? '$level · đã hạ'
        : '$level · còn ${(after * 100 / max).toStringAsFixed(0)}%';
  }

  GridRow _march(March m, MapTile? tile, DateTime now) {
    final carried = m.carried(now);
    final hunt = m.slot == March.huntSlot;
    final level = hunt ? tile?.level : m.pointLevel;
    final load = carried == null
        ? ''
        : m.maxLoad == 0 || m.loot != null
        ? ' ${thousands(carried)}'
        : ' ${thousands(carried)} / ${thousands(m.maxLoad)}';
    final health = tile?.health;
    final info = hunt
        ? tile?.monster == null
              ? ''
              : '${AccountStateTexts.monster(tables, tile!.monster)}'
                    '${health == null ? '' : ', máu ${health.toStringAsFixed(2)}%'}'
        : MapTile.resourceKinds.contains(m.pointKind)
        ? '${AccountStateTexts.mineResource(m.pointKind)}$load'
        : '';
    return GridRow([
      AccountStateTexts.marchKind(m.kind),
      tileText(m.zone, m.point),
      level == null || level == 0 ? '' : '$level',
      hunt ? '' : thousands(m.troops),
      info,
      countdown(m.endsAt.difference(now)),
    ]);
  }

  GridRow _report(ReportSummary r) {
    final place = tileText(r.zone, r.point);
    final at = shortDateTime(r.at);
    return switch (r.kind) {
      ReportKind.scout => GridRow(['Do thám', r.lord, place, '', at]),
      ReportKind.gather => GridRow([
        'Thu hoạch',
        AccountStateTexts.pointKind(r.pointKind ?? 0),
        place,
        '+${thousands(r.amount)}',
        at,
      ]),
      ReportKind.combat => GridRow([
        'Trận',
        '${r.lord} đánh ${r.defender}',
        place,
        AccountStateTexts.combatResult(r.result),
        at,
      ]),
      ReportKind.monster => GridRow([
        'Quái',
        AccountStateTexts.monster(tables, r.monsterId),
        place,
        _hit(r),
        at,
      ]),
    };
  }
}
