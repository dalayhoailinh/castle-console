import 'dart:math';

import 'package:equatable/equatable.dart';

// In the order the screens show them
enum ResourceKind { food, stone, wood, ore, gold, anima }

class Resource extends Equatable {
  final int stock;
  final int perHour; // below 0: troops eat more than farms

  final DateTime? toldAt;

  const Resource({required this.stock, required this.perHour, this.toldAt});

  Resource drainedTo(DateTime now) {
    final since = toldAt;
    if (since == null || perHour >= 0) return this;
    final seconds = now.difference(since).inSeconds;
    if (seconds <= 0) return this;
    return Resource(
      stock: max(0, stock + perHour * seconds ~/ 3600),
      perHour: perHour,
      toldAt: now,
    );
  }

  @override
  List<Object?> get props => [stock, perHour, toldAt];
}

enum BuffKind { shield, antiScout, other }

class Buff extends Equatable {
  final int buffId;
  final int itemId;
  final BuffKind kind;
  final String? name;
  final DateTime endsAt;

  const Buff({
    required this.buffId,
    required this.itemId,
    required this.kind,
    required this.endsAt,
    this.name,
  });

  @override
  List<Object?> get props => [buffId, itemId, kind, name, endsAt];
}

class Energy extends Equatable {
  final int points;
  final DateTime recoveredAt;
  final int msPerPoint;

  const Energy({
    required this.points,
    required this.recoveredAt,
    required this.msPerPoint,
  });

  int at(DateTime now) {
    final elapsed = now.difference(recoveredAt).inMilliseconds;
    return elapsed <= 0 ? points : points + elapsed ~/ msPerPoint;
  }

  @override
  List<Object?> get props => [points, recoveredAt, msPerPoint];
}

class OtherResources extends Equatable {
  final int? moonstone;
  final int? moonstonePerHour;
  final int? lunarGear;
  final int? mana;
  final int? manaPerHour;
  final int? manaCore;
  final int? manaSteel;

  const OtherResources({
    this.moonstone,
    this.moonstonePerHour,
    this.lunarGear,
    this.mana,
    this.manaPerHour,
    this.manaCore,
    this.manaSteel,
  });

  OtherResources withMoonstone(int stock, int perHour, int gear) =>
      OtherResources(
        moonstone: stock,
        moonstonePerHour: perHour,
        lunarGear: gear,
        mana: mana,
        manaPerHour: manaPerHour,
        manaCore: manaCore,
        manaSteel: manaSteel,
      );

  OtherResources withMana(int stock, int perHour, int core, int steel) =>
      OtherResources(
        moonstone: moonstone,
        moonstonePerHour: moonstonePerHour,
        lunarGear: lunarGear,
        mana: stock,
        manaPerHour: perHour,
        manaCore: core,
        manaSteel: steel,
      );

  @override
  List<Object?> get props => [
    moonstone,
    moonstonePerHour,
    lunarGear,
    mana,
    manaPerHour,
    manaCore,
    manaSteel,
  ];
}
