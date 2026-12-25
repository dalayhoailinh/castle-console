import 'package:equatable/equatable.dart';

enum WindowsState {
  inGame,
  away, // running, but out of the game: network or server
  elsewhere,
  trouble,
  stopped,
  idle,
}

class AccountReport extends Equatable {
  final String ref;
  final String name;
  final WindowsState state;
  final DateTime since;
  final DateTime? restartAt;
  final Duration yields;

  const AccountReport({
    required this.ref,
    required this.name,
    required this.state,
    required this.since,
    this.restartAt,
    this.yields = const Duration(minutes: 30),
  });

  @override
  List<Object?> get props => [ref, name, state, since, restartAt, yields];
}

class LinkReport extends Equatable {
  final DateTime at;
  final List<AccountReport> accounts;
  final String kitHash;
  final String tablesHash;
  final List<String> addresses;

  const LinkReport({
    required this.at,
    required this.accounts,
    required this.kitHash,
    required this.tablesHash,
    required this.addresses,
  });

  AccountReport? of(String ref) =>
      accounts.where((a) => a.ref == ref).firstOrNull;

  @override
  List<Object?> get props => [at, accounts, kitHash, tablesHash, addresses];
}
