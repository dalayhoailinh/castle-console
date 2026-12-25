import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import '../../account_state/domain/entities/quests.dart';
import '../../account_state/domain/table_resources.dart';
import '../domain/entities/cargo_trade.dart';
import '../domain/repositories/ledger_store.dart';

class LedgerFileStore implements LedgerStore {
  final Directory folder;

  const LedgerFileStore(this.folder);

  File _cargoFile(int userId) => File(
    [folder.path, '$userId', 'cargo.jsonl'].join(Platform.pathSeparator),
  );

  @override
  Future<List<CargoTrade>> cargo(int userId) async {
    try {
      final file = _cargoFile(userId);
      if (!file.existsSync()) return const [];
      return [for (final line in await file.readAsLines()) ?_trade(line)];
    } on FileSystemException catch (e) {
      developer.log('ledger not read', name: 'ledger', error: e);
      return const [];
    }
  }

  @override
  Future<void> addCargo(int userId, CargoTrade trade) async {
    final CargoTrade(:at, :offer) = trade;
    final line = jsonEncode({
      'at': at.toIso8601String(),
      'item': offer.item,
      'count': offer.count,
      'pay': TableResources.numberOf(offer.pay),
      'amount': offer.payAmount,
      'stars': offer.stars,
    });
    try {
      final file = _cargoFile(userId);
      await file.parent.create(recursive: true);
      await file.writeAsString('$line\n', mode: FileMode.append, flush: true);
    } on FileSystemException catch (e) {
      developer.log('trade not written', name: 'ledger', error: e);
    }
  }

  @override
  Future<void> clearCargo(int userId) async {
    try {
      final file = _cargoFile(userId);
      if (file.existsSync()) await file.delete();
    } on FileSystemException catch (e) {
      developer.log('ledger not cleared', name: 'ledger', error: e);
    }
  }

  CargoTrade? _trade(String line) {
    try {
      if (jsonDecode(line)
          case {
            'at': final String at,
            'item': final int item,
            'count': final int count,
            'pay': final int pay,
            'amount': final int amount,
            'stars': final int stars,
          }
          when pay >= 0 && pay < 5) {
        return CargoTrade(
          DateTime.parse(at),
          CargoOffer(
            item: item,
            count: count,
            pay: TableResources.of(pay),
            payAmount: amount,
            stars: stars,
          ),
        );
      }
    } on FormatException catch (e) {
      developer.log('bad ledger line', name: 'ledger', error: e);
    }
    return null;
  }
}
