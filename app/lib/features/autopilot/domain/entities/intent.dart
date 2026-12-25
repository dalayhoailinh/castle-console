import 'package:equatable/equatable.dart';

import '../../../account_state/domain/entities/adventure.dart';
import '../../../account_state/domain/entities/army.dart';
import '../../../account_state/domain/entities/quests.dart';
import '../../../account_state/domain/entities/resources.dart';

part 'intent_actions_castle.dart';
part 'intent_actions_heroes.dart';
part 'intent_actions_world.dart';
part 'intent_whys_castle.dart';
part 'intent_whys_field.dart';
part 'intent_whys_daily.dart';
part 'intent_whys_growth.dart';

sealed class AutoAction extends Equatable {
  const AutoAction();
}

sealed class Why extends Equatable {
  const Why();

  @override
  List<Object?> get props => [];
}

enum Cover { shield, antiScout, withdraw }

sealed class Blocked extends Equatable {
  const Blocked();

  @override
  List<Object?> get props => [];
}

final class NoneInBag extends Blocked {
  final Cover cover;

  const NoneInBag(this.cover);

  @override
  List<Object?> get props => [cover];
}

final class CoverUnknown extends Blocked {
  const CoverUnknown();
}

final class HoldingPrisoners extends Blocked {
  final int count;

  const HoldingPrisoners(this.count);

  @override
  List<Object?> get props => [count];
}

final class NoMineNear extends Blocked {
  const NoMineNear();
}

final class LostTooOften extends Blocked {
  final AdventureKind kind;
  final int losses;

  const LostTooOften(this.kind, this.losses);

  @override
  List<Object?> get props => [kind, losses];
}

final class NoTroopsHome extends Blocked {
  const NoTroopsHome();
}

final class NoMonsterNear extends Blocked {
  const NoMonsterNear();
}

final class NoHeroes extends Blocked {
  const NoHeroes();
}

final class HuntResearchMissing extends Blocked {
  final int level;

  const HuntResearchMissing(this.level);

  @override
  List<Object?> get props => [level];
}

final class TooStrong extends Blocked {
  final int? hits;
  final int cost;
  final int available;

  const TooStrong(this.hits, this.cost, this.available);

  @override
  List<Object?> get props => [hits, cost, available];
}

final class DailyTargetDone extends Blocked {
  final int kills;

  const DailyTargetDone(this.kills);

  @override
  List<Object?> get props => [kills];
}

class Intent extends Equatable {
  final String key;
  final AutoAction? action;
  final Why why;
  final Blocked? blocked;
  final bool urgent;
  final bool neverGivesUp;
  final bool oncePerSession;
  final bool sentInDryRun;
  final Duration? delay;

  const Intent({
    required this.key,
    required this.why,
    this.action,
    this.blocked,
    this.urgent = false,
    this.neverGivesUp = false,
    this.oncePerSession = false,
    this.sentInDryRun = false,
    this.delay,
  });

  @override
  List<Object?> get props => [
    key,
    action,
    why,
    blocked,
    urgent,
    neverGivesUp,
    oncePerSession,
    sentInDryRun,
    delay,
  ];
}

class Protection extends Equatable {
  final DateTime begin;
  final DateTime end;

  const Protection(this.begin, this.end);

  @override
  List<Object?> get props => [begin, end];
}
