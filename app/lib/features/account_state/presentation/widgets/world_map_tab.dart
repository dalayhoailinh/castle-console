import 'dart:ui' show PointMode;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/widgets/narrow.dart';
import '../../../../core/widgets/tab_strip.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/coordinates.dart';
import '../../domain/entities/account_change.dart';
import '../../domain/entities/account_state.dart';
import '../../domain/entities/world.dart';
import '../../domain/map_scan.dart';
import '../../domain/repositories/game_requests.dart';
import '../account_state_texts.dart';
import '../cubit/account_state_cubit.dart';
import '../cubit/map_scan_cubit.dart';
import 'data_parts.dart';

part 'world_map_view.dart';
part 'world_map_panels.dart';

enum MapLayer {
  castle('Thành', MapPalette.castle),
  march('Đạo quân', MapPalette.march),
  monster('Quái', MapPalette.monster),
  darknest('Darknest', MapPalette.darknest),
  food('Lương thực', MapPalette.food),
  stone('Đá', MapPalette.stone),
  ore('Quặng', MapPalette.ore),
  wood('Gỗ', MapPalette.wood),
  gold('Vàng', MapPalette.gold),
  gem('Ngọc', MapPalette.gem),
  other('Khác', MapPalette.other);

  final String label;
  final Color color;

  const MapLayer(this.label, this.color);

  static MapLayer of(int kind) => switch (kind) {
    8 => castle,
    10 => monster,
    11 || 14 => darknest,
    1 => food,
    2 => stone,
    3 => ore,
    4 => wood,
    5 => gold,
    6 => gem,
    _ => other,
  };
}

class WorldMapTab extends StatefulWidget {
  static const ranges = <(int?, String)>[
    (60, 'Quanh thành (~60 ô)'),
    (160, 'Rộng (~160 ô)'),
    (null, 'Cả vương quốc'),
  ];

  final AccountStateCubit numbers;
  final GameTables tables;
  final GameRequests requests;

  const WorldMapTab({
    super.key,
    required this.numbers,
    required this.tables,
    required this.requests,
  });

  @override
  State<WorldMapTab> createState() => _WorldMapTabState();
}

class _WorldMapTabState extends State<WorldMapTab>
    with SingleTickerProviderStateMixin {
  static const _homeSpan = 60;

  late final _scan = MapScanCubit(
    requests: widget.requests,
    replies: widget.numbers.changes.where(
      (c) => c is MapTilesReceived && c.endsReply,
    ),
  );
  late final Ticker _ticker;
  final _view = TransformationController();
  final _layers = {...MapLayer.values};
  var _query = '';
  var _range = WorldMapTab.ranges.first.$1;
  final _clock = ValueNotifier(DateTime.now());
  var _follow = false;
  var _centered = false;
  var _viewport = Size.zero;
  List<int>? _watched;
  (int, int)? _selected;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((_) {
      final now = DateTime.now();
      if (now.difference(_clock.value).inSeconds >= 1) _clock.value = now;
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _view.dispose();
    _clock.dispose();
    _scan.close();
    super.dispose();
  }

  void _start(AccountState state) {
    final zone = state.castleZone;
    final point = state.castlePoint;
    if (zone == null || point == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chưa biết vị trí thành: bấm Khởi động trước.'),
        ),
      );
      return;
    }
    _scan.start(MapScan.requests(zone, point, _range));
  }

  Offset _unitsAt(Offset viewSpot) =>
      MatrixUtils.transformPoint(Matrix4.inverted(_view.value), viewSpot) /
      _MapView.cell;

  void _centerOn(Offset units, double spanUnits) {
    if (_viewport.isEmpty) return;
    final zoom = (_viewport.width / (spanUnits * _MapView.cell)).clamp(
      _MapView.minZoom,
      _MapView.maxZoom,
    );
    final at = units * _MapView.cell;
    _view.value = Matrix4.identity()
      ..translateByDouble(_viewport.width / 2, _viewport.height / 2, 0, 1)
      ..scaleByDouble(zoom, zoom, zoom, 1)
      ..translateByDouble(-at.dx, -at.dy, 0, 1);
  }

  void _goHome((int, int)? home) {
    if (home == null) return;
    _centerOn(
      _MapView.place(home.$1, home.$2),
      _homeSpan * 2 * _MapView.column,
    );
  }

  void _wholeKingdom() => _centerOn(
    const Offset(_MapView.width / 2, _MapView.height / 2),
    _MapView.height,
  );

  void _watchView() {
    if (!_follow) return;
    final at = _unitsAt(_viewport.center(Offset.zero));
    final tile = _MapView.tileUnder(at);
    if (tile == null) return;
    final block = MapScan.zonesAround(tile.$1, tile.$2);
    if (_watched != null && _sameBlock(_watched!, block)) return;
    _watched = block;
    _scan.watch(block);
  }

  void _onFollow(bool on) {
    setState(() {
      _follow = on;
      _watched = null;
    });
    if (on) {
      _watchView();
    } else if (!_scan.state.running) {
      _scan.leave();
    }
  }

  static bool _sameBlock(List<int> a, List<int> b) =>
      a.length == b.length && a.every(b.contains);

  bool _matches(MapTile t) {
    if (!_layers.contains(MapLayer.of(t.kind))) return false;
    if (_query.isEmpty) return true;
    return '${t.owner} ${t.ownerTag} ${t.gatherer} ${t.gathererTag}'
        .toLowerCase()
        .contains(_query.toLowerCase());
  }

  bool _lineMatches(MapLine l) {
    if (!_layers.contains(MapLayer.march)) return false;
    if (_query.isEmpty) return true;
    return '${l.owner} ${l.ownerTag}'.toLowerCase().contains(
      _query.toLowerCase(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: widget.numbers,
      builder: (context, state) {
        final map = state.map;
        final all = map.tiles.values.toList();
        final shown = [
          for (final t in all)
            if (_matches(t)) t,
        ];
        final lines = [
          for (final l in map.lines.values)
            if (_lineMatches(l)) l,
        ];
        final zone = state.castleZone;
        final point = state.castlePoint;
        final home = zone == null || point == null ? null : tileXY(zone, point);
        final picked = _selected;
        final view = LayoutBuilder(
          builder: (context, box) {
            _viewport = box.biggest;
            if (!_centered && home != null) {
              _centered = true;
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => _goHome(home),
              );
            }
            return _MapView(
              view: _view,
              viewport: box.biggest,
              tiles: shown,
              lines: lines,
              zones: map.scannedZones,
              home: home,
              selected: picked,
              clock: _clock,
              tables: widget.tables,
              onPick: (tile) => setState(() => _selected = tile),
              onMoved: _watchView,
            );
          },
        );
        final side = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BlocConsumer<MapScanCubit, MapScanState>(
              bloc: _scan,
              listenWhen: (a, b) => a.running && !b.running,
              listener: (_, _) {
                _watched = null;
                _watchView();
              },
              builder: (context, scan) => _ScanBox(
                scan: scan,
                range: _range,
                seen: all.length,
                zones: map.scannedZones.length,
                follow: _follow,
                onRange: (r) => setState(() => _range = r),
                onStart: () => _start(state),
                onStop: _scan.stop,
                onHome: () => _goHome(home),
                onWhole: _wholeKingdom,
                onFollow: _onFollow,
              ),
            ),
            ValueListenableBuilder(
              valueListenable: _clock,
              builder: (context, now, _) => _Filters(
                all: all,
                marches: map.lines.values
                    .where((l) => l.end.isAfter(now))
                    .length,
                layers: _layers,
                onToggle: (layer) => setState(
                  () => _layers.contains(layer)
                      ? _layers.remove(layer)
                      : _layers.add(layer),
                ),
                onQuery: (q) => setState(() => _query = q.trim()),
              ),
            ),
            if (picked != null)
              ValueListenableBuilder(
                valueListenable: _clock,
                builder: (context, now, _) => _Picked(
                  at: picked,
                  tile: map.tiles[picked],
                  tables: widget.tables,
                  now: now,
                ),
              ),
            Expanded(
              child: _Nearest(
                tiles: shown,
                home: home,
                tables: widget.tables,
                onPick: (t) => setState(() => _selected = (t.zone, t.point)),
              ),
            ),
          ],
        );
        if (isNarrow(context)) {
          return TabStrip(
            tabs: [TabEntry('Bản đồ', view), TabEntry('Quét, lọc, tìm', side)],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: view),
            const VerticalDivider(width: 1),
            SizedBox(width: 340, child: side),
          ],
        );
      },
    );
  }
}
