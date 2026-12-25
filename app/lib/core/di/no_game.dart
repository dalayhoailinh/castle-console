import 'dart:async';

import '../../features/account_state/domain/entities/account_change.dart';
import '../../features/account_state/domain/repositories/game_requests.dart';
import '../../features/accounts/domain/repositories/lord_source.dart';
import '../../features/autopilot/domain/entities/intent.dart';
import '../../features/autopilot/domain/refusals.dart';
import '../../features/autopilot/domain/repositories/action_sender.dart';
import '../../features/link/domain/ask_game.dart';
import '../../features/link/domain/repositories/link_door.dart';
import '../../features/session/domain/entities/session_status.dart';
import '../../features/session/domain/repositories/game_opener.dart';
import '../../features/session/domain/repositories/session_repository.dart';
import '../../features/session/presentation/cubit/session_cubit.dart';
import '../../features/stage_fight/domain/entities/fight.dart';
import '../../features/stage_fight/domain/hero_ladder.dart';
import '../../features/stage_fight/domain/repositories/stage_fight_gateway.dart';
import '../../features/stage_fight/domain/stage_search.dart';
import 'closed_door.dart';
import 'game_line.dart';
import 'windows_game.dart';

// This repo has no game protocol: every account stays unconnected
class NoGame implements WindowsGame {
  const NoGame();

  @override
  LordSource get lords => const NoLords();

  @override
  GameOpener get opener => const NoOpener();

  @override
  LinkDoor get door => const ClosedDoor();

  @override
  GameLine line(int userId) => const NoGameLine();
}

class NoLords implements LordSource {
  const NoLords();

  @override
  Future<Map<int, RecordedLord>> latest(Set<int> userIds) async => const {};
}

class NoOpener implements GameOpener {
  const NoOpener();

  @override
  Future<GameOpenResult> openFor(int userId) async =>
      GameOpenResult.cannotStart;
}

class NoGameLine implements GameLine {
  const NoGameLine();

  @override
  SessionRepository get sessions => const NoSessions();

  @override
  Stream<AccountChange> get changes => const Stream.empty();

  @override
  Stream<FightReply> get fightReplies => const Stream.empty();

  @override
  StageFightGateway get fights => const NoFights();

  @override
  void follow(SessionCubit session) {}

  @override
  GameRequests requests({bool Function()? held}) =>
      RemoteRequests((order) => false);

  @override
  ActionSender sender({bool Function()? held}) => const NoSender();

  @override
  Future<void> close() async {}
}

class NoSessions implements SessionRepository {
  const NoSessions();

  @override
  Stream<SessionStatus> connect(int userId) => const Stream.empty();

  @override
  Future<int?> loginPatch(int userId) async => null;

  @override
  Future<bool> hasNetwork(int userId) async => false;

  @override
  Future<bool> isGameOpen() async => false;
}

class NoSender implements ActionSender {
  const NoSender();

  @override
  bool send(AutoAction action) => false;

  @override
  bool get hasWaiting => false;

  @override
  Stream<ActionAnswer> get answers => const Stream.empty();

  @override
  ({AutoAction action, DateTime at})? get lastSent => null;
}

class NoFights implements StageFightGateway {
  const NoFights();

  @override
  bool get canSimulate => false;

  @override
  Future<int> simVersion() async => 0;

  @override
  Future<List<int>> scores({
    required List<TeamLine> teams,
    required int kind,
    required int id,
    required int from,
    required int seeds,
  }) async => List.filled(teams.length, 0);

  @override
  Future<List<int>> winsOf({
    required List<TeamLine> teams,
    required int kind,
    required int id,
    bool quick = false,
    int? need,
    int seeds = HeroLadder.seeds,
  }) async => List.filled(teams.length, 0);

  @override
  Future<(FightResult, bool)> replay(FightStart start) =>
      Future.error(UnsupportedError('no battle simulator in this build'));

  @override
  bool enter(int mode, int point, List<int> team) => false;

  @override
  bool finish(int battleId, FightResult result) => false;
}
