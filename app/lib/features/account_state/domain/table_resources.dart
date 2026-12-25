import 'entities/resources.dart';

// Resource numbers of the tables and the saved ledger
abstract final class TableResources {
  static const _numbers = {
    ResourceKind.food: 0,
    ResourceKind.stone: 1,
    ResourceKind.wood: 2,
    ResourceKind.ore: 3,
    ResourceKind.gold: 4,
    ResourceKind.anima: 5,
  };

  static int? numberOf(ResourceKind? kind) => _numbers[kind];

  static ResourceKind? of(int? number) =>
      _numbers.entries.where((entry) => entry.value == number).firstOrNull?.key;
}
