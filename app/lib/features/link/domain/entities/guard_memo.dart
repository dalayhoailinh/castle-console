import 'package:equatable/equatable.dart';

import '../duty_rules.dart';
import 'link_report.dart';

class GuardConfig extends Equatable {
  final bool enabled;
  final bool send;
  final bool dailyWork;

  const GuardConfig({
    this.enabled = false,
    this.send = false,
    this.dailyWork = false,
  });

  GuardConfig copyWith({bool? enabled, bool? send, bool? work}) => GuardConfig(
    enabled: enabled ?? this.enabled,
    send: send ?? this.send,
    dailyWork: work ?? dailyWork,
  );

  @override
  List<Object?> get props => [enabled, send, dailyWork];
}

class GuardMemo extends Equatable {
  final DateTime? beatAt;
  final Knock? knock;
  final int silent;
  final DateTime? answeredAt;
  final LinkReport? report;
  final String? kitHash;
  final String? tablesHash;
  final Map<String, DateTime> restUntil;
  final Map<String, String> duty; // account ref -> its session, in words
  final Duration longestGap;
  final DateTime? gapFrom;
  final DateTime? vitalsSent;

  const GuardMemo({
    this.beatAt,
    this.knock,
    this.silent = 0,
    this.answeredAt,
    this.report,
    this.kitHash,
    this.tablesHash,
    this.restUntil = const {},
    this.duty = const {},
    this.longestGap = Duration.zero,
    this.gapFrom,
    this.vitalsSent,
  });

  bool get ready => kitHash != null && tablesHash != null;

  GuardMemo copyWith({
    DateTime? beatAt,
    Knock? knock,
    int? silent,
    DateTime? answeredAt,
    LinkReport? report,
    String? kitHash,
    String? tablesHash,
    Map<String, DateTime>? restUntil,
    Map<String, String>? duty,
    Duration? longestGap,
    DateTime? gapFrom,
    DateTime? vitalsSent,
  }) => GuardMemo(
    beatAt: beatAt ?? this.beatAt,
    knock: knock ?? this.knock,
    silent: silent ?? this.silent,
    answeredAt: answeredAt ?? this.answeredAt,
    report: report ?? this.report,
    kitHash: kitHash ?? this.kitHash,
    tablesHash: tablesHash ?? this.tablesHash,
    restUntil: restUntil ?? this.restUntil,
    duty: duty ?? this.duty,
    longestGap: longestGap ?? this.longestGap,
    gapFrom: gapFrom ?? this.gapFrom,
    vitalsSent: vitalsSent ?? this.vitalsSent,
  );

  GuardMemo rested() => GuardMemo(
    answeredAt: answeredAt,
    report: report,
    kitHash: kitHash,
    tablesHash: tablesHash,
    restUntil: restUntil,
    vitalsSent: vitalsSent,
  );

  @override
  List<Object?> get props => [
    beatAt,
    knock,
    silent,
    answeredAt,
    report,
    kitHash,
    tablesHash,
    restUntil,
    duty,
    longestGap,
    gapFrom,
    vitalsSent,
  ];
}
