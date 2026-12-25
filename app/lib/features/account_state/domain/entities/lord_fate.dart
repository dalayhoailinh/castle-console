import 'package:equatable/equatable.dart';

sealed class LordFate extends Equatable {
  const LordFate();

  bool isAway(DateTime now) => switch (this) {
    LordAtHome() => false,
    LordCaptive() => true,
    LordReturning(:final at) => at.isAfter(now),
    LordDead(:final until) => until.isAfter(now),
  };

  @override
  List<Object?> get props => [];
}

final class LordAtHome extends LordFate {
  const LordAtHome();
}

final class LordCaptive extends LordFate {
  static const executionWindow = Duration(hours: 6);

  final String captor;
  final String captorTag;
  final int kingdom;
  final DateTime endsAt;
  final bool waitsRelease;

  const LordCaptive({
    required this.captor,
    required this.captorTag,
    required this.kingdom,
    required this.endsAt,
    this.waitsRelease = false,
  });

  DateTime? get executableFrom =>
      waitsRelease ? null : endsAt.subtract(executionWindow);

  @override
  List<Object?> get props => [captor, captorTag, kingdom, endsAt, waitsRelease];
}

final class LordReturning extends LordFate {
  final DateTime at;

  const LordReturning(this.at);

  @override
  List<Object?> get props => [at];
}

final class LordDead extends LordFate {
  final DateTime until;

  const LordDead(this.until);

  @override
  List<Object?> get props => [until];
}
