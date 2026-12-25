import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../account_state/domain/entities/account_change.dart';
import '../../../account_state/domain/entities/quests.dart';
import '../../domain/entities/cargo_trade.dart';
import '../../domain/repositories/ledger_store.dart';

class LedgerCubit extends Cubit<List<CargoTrade>> {
  final int userId;
  final LedgerStore store;
  final CargoShip? Function() ship;
  final DateTime Function() _now;
  late final StreamSubscription<AccountChange> _changes;
  late final Future<void> loaded;
  Future<void> _writing = Future.value();

  LedgerCubit({
    required this.userId,
    required this.store,
    required Stream<AccountChange> changes,
    required this.ship,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       super(const []) {
    loaded = _load();
    _changes = changes.listen(_onChange);
  }

  Future<void> _load() async {
    final saved = await store.cargo(userId);
    if (!isClosed) emit([...saved, ...state]);
  }

  void _onChange(AccountChange change) {
    if (change is! CargoTraded) return;
    final offers = ship()?.offers ?? const <CargoOffer>[];
    final matches = [
      for (final (slot, o) in offers.indexed)
        if (o.item == change.item &&
            o.count == change.count &&
            o.pay == change.pay)
          (slot, o),
    ];
    if (matches.isEmpty) return;
    final (_, offer) = matches.firstWhere(
      (m) => change.status & (1 << m.$1) != 0,
      orElse: () => matches.first,
    );
    final trade = CargoTrade(_now(), offer);
    _writing = _writing
        .then((_) => loaded)
        .then((_) => store.addCargo(userId, trade));
    emit([...state, trade]);
  }

  Future<void> adopt(List<CargoTrade> trades) async {
    await loaded;
    final known = {...state};
    final fresh = [
      for (final t in trades)
        if (known.add(t)) t,
    ];
    if (isClosed || fresh.isEmpty) return;
    emit([...state, ...fresh]..sort((a, b) => a.at.compareTo(b.at)));
    await (_writing = _writing.then((_) async {
      for (final trade in fresh) {
        await store.addCargo(userId, trade);
      }
    }));
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    await _writing;
    return super.close();
  }
}
