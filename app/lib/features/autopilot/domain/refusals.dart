import 'package:equatable/equatable.dart';

import 'entities/intent.dart';

enum ActionReply {
  useItem,
  buy,
  speedup,
  fromBag,
  buildRefused,
  rentQueue,
  training,
  march,
  marchReturn,
  heal,
  hunt,
  research,
  technolabe,
  talents,
  gear,
  shelter,
  aid,
  sanctuaryRevive,
  sanctuaryHeal,
  shelterOut,
  cargo,
  labyrinth,
  tycoon,
  tycoonChest,
  familiarTrain,
  pactCraft,
  familiarSkill,
  adventureStart,
  adventureAttack,
  adventureHunt,
  forgeGift,
  realmMarch,
  realmHunt,
  realmSummon,
  heroWear,
  heroLevel,
  heroDraw,
  combine,
  sweep,
}

enum RefusalCause {
  rate,
  target,
  state,
  flagged, // the server refuses this session
}

class ActionAnswer extends Equatable {
  final AutoAction action;
  final ActionReply reply;
  final int code; // 0 = taken
  final RefusalCause cause;

  const ActionAnswer({
    required this.action,
    required this.reply,
    required this.code,
    required this.cause,
  });

  bool get taken => code == 0;

  @override
  List<Object?> get props => [action, reply, code, cause];
}

class RefusalRests {
  static const rate = Duration(minutes: 1);
  static const target = Duration(minutes: 30);
  static const state = Duration(minutes: 10);
  static const urgentRate = Duration(seconds: 5);
  static const urgentState = Duration(seconds: 20);
  static const refusalsInARow = 3;
  static const memory = Duration(hours: 6);

  final _seen = <String, (int, DateTime)>{};

  Duration? next(
    String key,
    RefusalCause cause,
    DateTime now, {
    required bool urgent,
  }) {
    final fast = cause == RefusalCause.rate;
    if (urgent) return fast ? urgentRate : urgentState;
    if (cause == RefusalCause.target) return target;
    if (fast) return rate;
    _seen.removeWhere((_, seen) => now.difference(seen.$2) >= memory);
    final times = (_seen[key]?.$1 ?? 0) + 1;
    if (times >= refusalsInARow) {
      _seen.remove(key);
      return null;
    }
    _seen[key] = (times, now);
    return state;
  }

  void taken(String key) => _seen.remove(key);

  void clear() => _seen.clear();
}
