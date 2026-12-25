import 'package:equatable/equatable.dart';

import 'phone_vitals.dart';

class PhoneSelf extends Equatable {
  final bool enabled;
  final bool send;
  final bool ready;
  final Duration longestGap;
  final Map<String, String> duty; // account ref -> its session
  final bool work;
  final PhoneVitals? vitals;

  const PhoneSelf({
    required this.enabled,
    required this.send,
    required this.ready,
    this.longestGap = Duration.zero,
    this.duty = const {},
    this.work = false,
    this.vitals,
  });

  @override
  List<Object?> get props => [
    enabled,
    send,
    ready,
    longestGap,
    duty,
    work,
    vitals,
  ];
}
