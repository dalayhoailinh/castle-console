part of 'world_map_tab.dart';

class _MapView extends StatelessWidget {
  static const column = 0.8660254037844386;
  static const corner = 0.5773502691896257;
  static const width = 512 * column;
  static const height = 512.0;
  static const bounds = Rect.fromLTRB(
    -corner,
    -0.5,
    511 * column + corner,
    height,
  );
  static const cell = 8.0; // pixels per map unit at zoom 1
  static const minZoom = 0.05;
  static const maxZoom = 8.0;

  final TransformationController view;
  final Size viewport;
  final List<MapTile> tiles;
  final List<MapLine> lines;
  final Set<int> zones;
  final (int, int)? home;
  final (int, int)? selected;
  final ValueListenable<DateTime> clock;
  final GameTables tables;
  final ValueChanged<(int, int)> onPick;
  final VoidCallback onMoved;

  const _MapView({
    required this.view,
    required this.viewport,
    required this.tiles,
    required this.lines,
    required this.zones,
    required this.home,
    required this.selected,
    required this.clock,
    required this.tables,
    required this.onPick,
    required this.onMoved,
  });

  static Offset place(int x, int y) => Offset(x * column, y / 2);

  static Offset placeTile((int, int) tile) {
    final (x, y) = tileXY(tile.$1, tile.$2);
    return place(x, y);
  }

  static Rect zoneRect(int zone) => Rect.fromLTWH(
    ((zone % 16) * 32 - 0.5) * column,
    (zone >> 4) * 8.0 - 0.25,
    32 * column,
    8,
  );

  // Hex rounding: axial q = X, r = (Y-X)/2
  static (int, int)? tileUnder(Offset units) {
    final q = units.dx / column;
    final r = units.dy - q / 2;
    final t = -q - r;
    var x = q.round();
    var row = r.round();
    final third = t.round();
    final dq = (x - q).abs();
    final dr = (row - r).abs();
    final dt = (third - t).abs();
    if (dq > dr && dq > dt) {
      x = -row - third;
    } else if (dr > dt) {
      row = -x - third;
    }
    return tileAt(x, 2 * row + x);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRect(
      child: InteractiveViewer(
        transformationController: view,
        constrained: false,
        boundaryMargin: EdgeInsets.all(viewport.longestSide),
        minScale: minZoom,
        maxScale: maxZoom,
        onInteractionEnd: (_) => onMoved(),
        child: GestureDetector(
          onTapUp: (d) {
            final tile = tileUnder(d.localPosition / cell);
            if (tile != null) onPick(tile);
          },
          child: SizedBox(
            width: width * cell,
            height: height * cell,
            child: CustomPaint(
              painter: _MapPainter(
                view: view,
                viewport: viewport,
                tiles: tiles,
                lines: lines,
                zones: zones,
                home: home,
                selected: selected,
                clock: clock,
                tables: tables,
                ground: scheme.surfaceContainerHighest,
                scanned: scheme.surface,
                text: scheme.onSurface,
                picked: scheme.brightness == Brightness.dark
                    ? MapPalette.pickedOnDark
                    : MapPalette.picked,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  static const _dotPixels = 5.0;
  static const _headPixels = 7.0;
  static const _ringPixels = 2.0;
  static const _fillScale = 0.92;
  static const _fillFrom = 8.0; // hexagon width in pixels
  static const _labelFrom = 40.0;
  static const _labelsMax = 400;
  static const _labelSize = 11.0;

  final TransformationController view;
  final Size viewport;
  final List<MapTile> tiles;
  final List<MapLine> lines;
  final Set<int> zones;
  final (int, int)? home;
  final (int, int)? selected;
  final ValueListenable<DateTime> clock;
  final GameTables tables;
  final Color ground;
  final Color scanned;
  final Color text;
  final Color picked;

  _MapPainter({
    required this.view,
    required this.viewport,
    required this.tiles,
    required this.lines,
    required this.zones,
    required this.home,
    required this.selected,
    required this.clock,
    required this.tables,
    required this.ground,
    required this.scanned,
    required this.text,
    required this.picked,
  }) : super(repaint: Listenable.merge([view, clock]));

  static Path _hex(Offset c, [double scale = 1]) {
    final side = _MapView.corner * scale;
    final half = 0.5 * scale;
    return Path()..addPolygon([
      c.translate(-side, 0),
      c.translate(-side / 2, -half),
      c.translate(side / 2, -half),
      c.translate(side, 0),
      c.translate(side / 2, half),
      c.translate(-side / 2, half),
    ], true);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final zoom = view.value.getMaxScaleOnAxis();
    final pixel = 1 / (_MapView.cell * zoom);
    final hexPixels = 2 * _MapView.corner * _MapView.cell * zoom;
    final seen = MatrixUtils.transformRect(
      Matrix4.inverted(view.value),
      Offset.zero & viewport,
    );
    final visible = Rect.fromLTRB(
      seen.left / _MapView.cell - 1,
      seen.top / _MapView.cell - 1,
      seen.right / _MapView.cell + 1,
      seen.bottom / _MapView.cell + 1,
    ).intersect(_MapView.bounds);
    if (visible.isEmpty) return;
    canvas.scale(_MapView.cell);
    canvas.drawRect(_MapView.bounds, Paint()..color = ground);
    final zonePaint = Paint()..color = scanned;
    for (final z in zones) {
      final r = _MapView.zoneRect(z);
      if (r.overlaps(visible)) canvas.drawRect(r, zonePaint);
    }

    final shown = [
      for (final t in tiles)
        if (visible.contains(_MapView.placeTile((t.zone, t.point)))) t,
    ];
    if (hexPixels >= _fillFrom) {
      final byLayer = <MapLayer, Path>{};
      for (final t in shown) {
        final c = _MapView.placeTile((t.zone, t.point));
        (byLayer[MapLayer.of(t.kind)] ??= Path()).addPath(
          _hex(c, _fillScale),
          Offset.zero,
        );
      }
      for (final MapEntry(key: layer, value: path) in byLayer.entries) {
        canvas.drawPath(path, Paint()..color = layer.color);
      }
    } else {
      final byLayer = <MapLayer, List<double>>{};
      for (final t in shown) {
        final at = _MapView.placeTile((t.zone, t.point));
        (byLayer[MapLayer.of(t.kind)] ??= []).addAll([at.dx, at.dy]);
      }
      for (final MapEntry(key: layer, value: xy) in byLayer.entries) {
        canvas.drawRawPoints(
          PointMode.points,
          Float32List.fromList(xy),
          Paint()
            ..color = layer.color
            ..strokeWidth = _dotPixels * pixel
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    final path = Paint()
      ..color = MapPalette.march.withValues(alpha: 0.5)
      ..strokeWidth = 1.2 * pixel;
    final heads = <double>[];
    final now = clock.value;
    for (final l in lines) {
      if (!l.end.isAfter(now)) continue;
      final from = _MapView.placeTile(l.from);
      final to = _MapView.placeTile(l.to);
      canvas.drawLine(from, to, path);
      final at = Offset.lerp(from, to, l.progress(now))!;
      heads.addAll([at.dx, at.dy]);
    }
    canvas.drawRawPoints(
      PointMode.points,
      Float32List.fromList(heads),
      Paint()
        ..color = MapPalette.march
        ..strokeWidth = _headPixels * pixel
        ..strokeCap = StrokeCap.round,
    );

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _ringPixels * pixel;
    if (home case (final x, final y)) {
      canvas.drawPath(
        _hex(_MapView.place(x, y)),
        ring..color = MapPalette.home,
      );
    }
    if (selected case final tile?) {
      canvas.drawPath(_hex(_MapView.placeTile(tile)), ring..color = picked);
    }
    if (hexPixels >= _labelFrom) _labels(canvas, shown, pixel);
  }

  void _labels(Canvas canvas, List<MapTile> shown, double pixel) {
    final style = TextStyle(color: text, fontSize: _labelSize * pixel);
    for (final t in shown.take(_labelsMax)) {
      final label = switch (t.kind) {
        8 => AccountStateTexts.guildName(t.ownerTag, t.owner),
        _ when t.level != null => '${t.level}',
        _ => '',
      };
      if (label.isEmpty) continue;
      final painter = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: 2 * _MapView.column);
      final c = _MapView.placeTile((t.zone, t.point));
      painter.paint(
        canvas,
        c - Offset(painter.width / 2, 0.5 + painter.height),
      );
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) =>
      old.tiles != tiles ||
      old.lines != lines ||
      old.zones != zones ||
      old.home != home ||
      old.selected != selected ||
      old.viewport != viewport ||
      old.ground != ground;
}
