import '../entities/cargo_trade.dart';

abstract interface class LedgerStore {
  Future<List<CargoTrade>> cargo(int userId);

  Future<void> addCargo(int userId, CargoTrade trade);

  Future<void> clearCargo(int userId);
}
