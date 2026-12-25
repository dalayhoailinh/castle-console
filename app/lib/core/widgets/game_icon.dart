import 'dart:io';

import 'package:flutter/material.dart';

import '../tables/game_tables.dart';

class GameIcon extends StatelessWidget {
  final GameTables tables;
  final String kind;
  final int id;
  final double size;

  const GameIcon({
    super.key,
    required this.tables,
    required this.kind,
    required this.id,
    this.size = 24,
  });

  GameIcon.building({
    super.key,
    required this.tables,
    required int buildId,
    required int level,
    this.size = 30,
  }) : kind = 'building',
       id = buildId * 10 + artStage(buildId, level);

  GameIcon.soldier({
    super.key,
    required this.tables,
    required int troop,
    required int tier,
    this.size = 24,
  }) : kind = 'soldier',
       id = tables.soldierKeys[(troop, tier)] ?? 0;

  // The game draws one picture for a range of levels
  static int artStage(int buildId, int level) {
    if (buildId >= 26 && buildId <= 31) return 1;
    final steps = buildId == 16 ? const [3, 6, 9] : const [9, 17, 25, 26];
    return 1 + steps.where((step) => level >= step).length;
  }

  @override
  Widget build(BuildContext context) {
    final dir = tables.iconDir;
    final name = tables.icons[(kind, id)];
    final blank = SizedBox.square(dimension: size);
    if (dir == null || name == null) return blank;
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Image.file(
        File('$dir${Platform.pathSeparator}$name.png'),
        width: size,
        height: size,
        cacheWidth: (size * 2).round(),
        errorBuilder: (_, _, _) => blank,
      ),
    );
  }
}

class IconName extends StatelessWidget {
  final GameIcon icon;
  final String name;

  const IconName({super.key, required this.icon, required this.name});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      icon,
      const SizedBox(width: 8),
      Expanded(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis)),
    ],
  );
}
