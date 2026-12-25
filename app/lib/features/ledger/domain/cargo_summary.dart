import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/cargo_value.dart';
import '../../account_state/domain/entities/account_state.dart';
import 'entities/cargo_trade.dart';

class CargoSummary {
  final int trades;
  final Map<ResourceKind, int> paid;
  final Map<ResourceKind, int> received;
  final Map<int, int> items; // anything else: item -> count
  final double profitGold;

  const CargoSummary({
    required this.trades,
    required this.paid,
    required this.received,
    required this.items,
    required this.profitGold,
  });

  factory CargoSummary.of(
    List<CargoTrade> all,
    GameTables tables,
    DateTime from,
  ) {
    var trades = 0;
    final paid = <ResourceKind, int>{};
    final received = <ResourceKind, int>{};
    final items = <int, int>{};
    var profit = 0.0;
    for (final CargoTrade(:at, :offer) in all) {
      if (at.isBefore(from)) continue;
      trades++;
      if (offer.pay case final pay?) {
        paid[pay] = (paid[pay] ?? 0) + offer.payAmount;
      }
      if (CargoValue.boxes(tables, offer) case (final kind, final amount)) {
        received[kind] = (received[kind] ?? 0) + amount;
      } else {
        items[offer.item] = (items[offer.item] ?? 0) + offer.count;
      }
      profit +=
          CargoValue.worthGold(tables, offer) - CargoValue.paidGold(offer);
    }
    return CargoSummary(
      trades: trades,
      paid: paid,
      received: received,
      items: items,
      profitGold: profit,
    );
  }
}
