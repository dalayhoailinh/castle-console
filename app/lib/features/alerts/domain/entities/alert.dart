import 'package:equatable/equatable.dart';

enum AlertKind {
  scoutComing,
  attackComing,
  rallyComing, // not seen in a real attack yet
  attacked,
  lordCaptured,
  lordExecuted,
  shieldEnding,
  shieldGone,
}

// One warning; `until` = no longer current (null = history)
class Alert extends Equatable {
  final String key;
  final AlertKind kind;
  final DateTime raisedAt;
  final DateTime? until;
  final bool unshielded;
  final bool aimedAtMarch;
  final DateTime? executableFrom;

  const Alert({
    required this.key,
    required this.kind,
    required this.raisedAt,
    this.until,
    this.unshielded = false,
    this.aimedAtMarch = false,
    this.executableFrom,
  });

  @override
  List<Object?> get props => [
    key,
    kind,
    raisedAt,
    until,
    unshielded,
    aimedAtMarch,
    executableFrom,
  ];
}
