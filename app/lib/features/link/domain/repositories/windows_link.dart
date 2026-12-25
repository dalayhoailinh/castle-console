import '../../../ledger/domain/entities/cargo_trade.dart';
import '../../../logs/domain/entities/log_entry.dart';
import '../entities/link_report.dart';
import '../entities/phone_self.dart';
import '../entities/phone_vitals.dart';
import 'account_line.dart';
import 'log_source.dart';

enum LinkFailure { unreachable, refused, absent }

class LinkException implements Exception {
  final LinkFailure failure;

  const LinkException(this.failure);

  @override
  String toString() => 'LinkException(${failure.name})';
}

abstract interface class WindowsLink implements LogSource, AccountLine {
  Future<LinkReport> report({PhoneSelf? self});

  Future<void> pushLog(String ref, List<LogEntry> lines);

  Future<void> pushTrades(String ref, List<CargoTrade> trades);

  Future<void> pushVitals(List<PhoneVitals> samples);

  Future<bool> installIcons();

  Future<bool> installKit();

  Future<bool> installTables();

  Future<bool> online();
}
