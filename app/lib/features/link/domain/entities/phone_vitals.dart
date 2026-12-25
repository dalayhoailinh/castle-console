import 'package:equatable/equatable.dart';

enum PhoneNet { none, wifi, mobile, other }

class PhoneExit extends Equatable {
  final DateTime at;
  final String reason;

  const PhoneExit(this.at, this.reason);

  @override
  List<Object?> get props => [at, reason];
}

class PhoneVitals extends Equatable {
  final DateTime at;
  final int battery; // percent
  final bool charging;
  final double? batteryCelsius;
  final PhoneNet net;
  final bool batterySaverOn;
  final bool dozing;
  final bool batterySaverExempt;
  final int memoryMb;
  final int guardStarts;
  final int accountsHeld;
  final List<PhoneExit> exits; // new since the last sample

  const PhoneVitals({
    required this.at,
    required this.battery,
    required this.charging,
    this.batteryCelsius,
    required this.net,
    this.batterySaverOn = false,
    this.dozing = false,
    this.batterySaverExempt = false,
    this.memoryMb = 0,
    this.guardStarts = 0,
    this.accountsHeld = 0,
    this.exits = const [],
  });

  PhoneVitals onDuty(int accounts) => PhoneVitals(
    at: at,
    battery: battery,
    charging: charging,
    batteryCelsius: batteryCelsius,
    net: net,
    batterySaverOn: batterySaverOn,
    dozing: dozing,
    batterySaverExempt: batterySaverExempt,
    memoryMb: memoryMb,
    guardStarts: guardStarts,
    accountsHeld: accounts,
    exits: exits,
  );

  List<Object?> get _marks => [
    charging,
    net,
    batterySaverOn,
    dozing,
    batterySaverExempt,
    guardStarts,
    accountsHeld,
  ];

  bool differsFrom(PhoneVitals other) =>
      exits.isNotEmpty || !_same(_marks, other._marks);

  static bool _same(List<Object?> a, List<Object?> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  List<Object?> get props => [
    at,
    battery,
    batteryCelsius,
    memoryMb,
    exits,
    ..._marks,
  ];
}
