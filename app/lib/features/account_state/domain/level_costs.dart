import '../../../core/tables/game_tables.dart';
import 'entities/account_state.dart';

abstract final class LevelCosts {
  static Map<ResourceKind, int> amounts(LevelCost cost) => {
    ResourceKind.food: cost.food,
    ResourceKind.stone: cost.stone,
    ResourceKind.wood: cost.wood,
    ResourceKind.ore: cost.ore,
    ResourceKind.gold: cost.gold,
  };

  static Map<ResourceKind, int> shortBy(
    LevelCost cost,
    Map<ResourceKind, Resource> stock,
  ) => {
    for (final MapEntry(key: kind, value: amount) in amounts(cost).entries)
      if (amount > (stock[kind]?.stock ?? 0))
        kind: amount - (stock[kind]?.stock ?? 0),
  };
}
