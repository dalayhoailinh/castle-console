part of 'world_map_tab.dart';

class _ScanBox extends StatelessWidget {
  final MapScanState scan;
  final int? range;
  final int seen;
  final int zones;
  final bool follow;
  final ValueChanged<int?> onRange;
  final VoidCallback onStart;
  final VoidCallback onStop;
  final VoidCallback onHome;
  final VoidCallback onWhole;
  final ValueChanged<bool> onFollow;

  const _ScanBox({
    required this.scan,
    required this.range,
    required this.seen,
    required this.zones,
    required this.follow,
    required this.onRange,
    required this.onStart,
    required this.onStop,
    required this.onHome,
    required this.onWhole,
    required this.onFollow,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(Gap.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CompactDropdown<int?>(
                value: range,
                width: 180,
                entries: WorldMapTab.ranges,
                onChanged: scan.running ? (_) {} : onRange,
              ),
              const Spacer(),
              scan.running
                  ? OutlinedButton(onPressed: onStop, child: const Text('Dừng'))
                  : FilledButton.tonalIcon(
                      onPressed: onStart,
                      icon: const Icon(Icons.radar_rounded, size: 18),
                      label: const Text('Quét'),
                    ),
            ],
          ),
          const SizedBox(height: Gap.s),
          LinearProgressIndicator(
            value: scan.total == 0 ? 0 : scan.sent / scan.total,
          ),
          const SizedBox(height: Gap.xs),
          DataHint(
            scan.failed
                ? 'Dừng giữa chừng: đã rời game, hoặc đang đánh ải.'
                : 'Đã gửi ${scan.sent} / ${scan.total} lần · $zones vùng · $seen ô',
          ),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton(onPressed: onHome, child: const Text('Về thành')),
              TextButton(
                onPressed: onWhole,
                child: const Text('Cả vương quốc'),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Checkbox(
                    value: follow,
                    visualDensity: VisualDensity.compact,
                    onChanged: (v) => onFollow(v ?? false),
                  ),
                  const Flexible(child: Text('Theo dõi vùng đang xem')),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Filters extends StatelessWidget {
  final List<MapTile> all;
  final int marches;
  final Set<MapLayer> layers;
  final ValueChanged<MapLayer> onToggle;
  final ValueChanged<String> onQuery;

  const _Filters({
    required this.all,
    required this.marches,
    required this.layers,
    required this.onToggle,
    required this.onQuery,
  });

  @override
  Widget build(BuildContext context) {
    final counts = <MapLayer, int>{MapLayer.march: marches};
    for (final t in all) {
      final layer = MapLayer.of(t.kind);
      counts[layer] = (counts[layer] ?? 0) + 1;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Gap.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: Gap.xs,
            runSpacing: Gap.xs,
            children: [
              for (final layer in MapLayer.values)
                if ((counts[layer] ?? 0) > 0)
                  FilterChip(
                    visualDensity: VisualDensity.compact,
                    avatar: CircleAvatar(
                      backgroundColor: layer.color,
                      radius: 5,
                    ),
                    label: Text('${layer.label} ${counts[layer]}'),
                    selected: layers.contains(layer),
                    showCheckmark: false,
                    onSelected: (_) => onToggle(layer),
                  ),
            ],
          ),
          const SizedBox(height: Gap.s),
          TextField(
            decoration: const InputDecoration(
              isDense: true,
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.search_rounded, size: 18),
              hintText: 'Tên hoặc tag bang',
            ),
            onChanged: onQuery,
          ),
          const SizedBox(height: Gap.s),
        ],
      ),
    );
  }
}

class _Picked extends StatelessWidget {
  final (int, int) at;
  final MapTile? tile;
  final GameTables tables;
  final DateTime now;

  const _Picked({
    required this.at,
    required this.tile,
    required this.tables,
    required this.now,
  });

  @override
  Widget build(BuildContext context) {
    final tile = this.tile;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Gap.m),
      child: DataCard(
        title: tile == null
            ? 'Ô trống'
            : AccountStateTexts.tileName(tables, tile),
        child: DataHint(
          tile == null
              ? tileText(at.$1, at.$2)
              : AccountStateTexts.tileDetail(tile, now),
        ),
      ),
    );
  }
}

class _Nearest extends StatelessWidget {
  static const _shown = 200;

  final List<MapTile> tiles;
  final (int, int)? home;
  final GameTables tables;
  final ValueChanged<MapTile> onPick;

  const _Nearest({
    required this.tiles,
    required this.home,
    required this.tables,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final home = this.home;
    int distance(MapTile t) {
      if (home == null) return 0;
      final (x, y) = tileXY(t.zone, t.point);
      return (x - home.$1).abs() + (y - home.$2).abs();
    }

    final sorted = [...tiles]
      ..sort((a, b) => distance(a).compareTo(distance(b)));
    final rows = sorted.take(_shown).toList();
    if (rows.isEmpty) {
      return const WaitingForData('Chưa có ô nào: bấm Quét.');
    }
    return ListView.builder(
      itemCount: rows.length,
      itemBuilder: (context, i) => ListTile(
        dense: true,
        leading: CircleAvatar(
          backgroundColor: MapLayer.of(rows[i].kind).color,
          radius: 5,
        ),
        title: Text(
          AccountStateTexts.tileName(tables, rows[i]),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          AccountStateTexts.tileDetail(rows[i], DateTime.now()),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        onTap: () => onPick(rows[i]),
      ),
    );
  }
}
