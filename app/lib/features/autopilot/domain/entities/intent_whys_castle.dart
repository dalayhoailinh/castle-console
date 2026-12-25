part of 'intent.dart';

final class ThreatComing extends Why {
  final int lineKind;
  final Duration left;

  const ThreatComing(this.lineKind, this.left);

  @override
  List<Object?> get props => [lineKind, left];
}

final class AlwaysOnMissing extends Why {
  const AlwaysOnMissing();
}

final class MaintenanceComing extends Why {
  final DateTime start;
  final DateTime end;

  const MaintenanceComing(this.start, this.end);

  @override
  List<Object?> get props => [start, end];
}

final class EndingSoon extends Why {
  final Duration left;
  final int redeployMinutes;

  const EndingSoon(this.left, this.redeployMinutes);

  @override
  List<Object?> get props => [left, redeployMinutes];
}

final class QueueRunning extends Why {
  final int helpKind;

  const QueueRunning(this.helpKind);

  @override
  List<Object?> get props => [helpKind];
}

final class OthersAsking extends Why {
  final int count;
  final bool slow;

  const OthersAsking(this.count, {this.slow = false});

  @override
  List<Object?> get props => [count, slow];
}

final class GiftsUnknown extends Why {
  const GiftsUnknown();
}

final class GiftWaiting extends Why {
  final String sender;

  const GiftWaiting(this.sender);

  @override
  List<Object?> get props => [sender];
}

final class GiftsWaiting extends Why {
  final int count;

  const GiftsWaiting(this.count);

  @override
  List<Object?> get props => [count];
}

final class GiftsDone extends Why {
  final int count;

  const GiftsDone(this.count);

  @override
  List<Object?> get props => [count];
}

final class UpgradeReady extends Why {
  final int seconds;
  final bool fromBag;

  const UpgradeReady(this.seconds, {this.fromBag = false});

  @override
  List<Object?> get props => [seconds, fromBag];
}

final class QueueRentNeeded extends Why {
  final int seconds;

  const QueueRentNeeded(this.seconds);

  @override
  List<Object?> get props => [seconds];
}

final class FurnitureShort extends Why {
  final int done;
  final int open;
  final Map<ResourceKind, int> cost;

  const FurnitureShort(this.done, this.open, this.cost);

  @override
  List<Object?> get props => [done, open, cost];
}

final class ResearchReady extends Why {
  final int seconds;
  final bool fromBag;

  const ResearchReady(this.seconds, {this.fromBag = false});

  @override
  List<Object?> get props => [seconds, fromBag];
}

final class TechnolabeReady extends Why {
  final int level;
  final int top;
  final int power;

  const TechnolabeReady(this.level, this.top, this.power);

  @override
  List<Object?> get props => [level, top, power];
}

final class TalentPointsFree extends Why {
  final int points;

  const TalentPointsFree(this.points);

  @override
  List<Object?> get props => [points];
}

final class CargoOffered extends Why {
  final int stars;

  const CargoOffered(this.stars);

  @override
  List<Object?> get props => [stars];
}

final class MineContested extends Why {
  final String rival;

  const MineContested(this.rival);

  @override
  List<Object?> get props => [rival];
}

final class ShelterWanted extends Why {
  final bool always;

  const ShelterWanted({required this.always});

  @override
  List<Object?> get props => [always];
}

final class AttackOver extends Why {
  const AttackOver();
}
