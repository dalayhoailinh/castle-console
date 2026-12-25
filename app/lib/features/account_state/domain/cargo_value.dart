import '../../../core/tables/game_tables.dart';
import 'entities/account_state.dart';
import 'entities/quests.dart';
import 'table_resources.dart';

abstract final class CargoValue {
  static const _perGold = {
    ResourceKind.food: 6.4,
    ResourceKind.stone: 4.27,
    ResourceKind.wood: 4.27,
    ResourceKind.ore: 4.27,
    ResourceKind.gold: 1.0,
  };
  static const _gains = [1.0, 10 / 7, 10 / 6, 2.0]; // by stars

  static (ResourceKind, int)? boxes(GameTables tables, CargoOffer offer) {
    final box = tables.resourceItems[offer.item];
    if (box == null) return null;
    final kind = TableResources.of(box.$1);
    if (!_perGold.containsKey(kind)) return null;
    return (kind!, box.$2 * offer.count);
  }

  static double paidGold(CargoOffer offer) =>
      offer.payAmount / (_perGold[offer.pay] ?? 1);

  static double worthGold(GameTables tables, CargoOffer offer) {
    if (boxes(tables, offer) case (final kind, final amount)) {
      return amount / _perGold[kind]!;
    }
    return paidGold(offer) * (_gains.elementAtOrNull(offer.stars) ?? 1);
  }

  static double gain(GameTables tables, CargoOffer offer) =>
      worthGold(tables, offer) / paidGold(offer);
}
