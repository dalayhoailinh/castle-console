import '../../features/account_state/domain/entities/account_change.dart';
import '../../features/account_state/domain/repositories/game_requests.dart';
import '../../features/autopilot/domain/repositories/action_sender.dart';
import '../../features/session/domain/repositories/session_repository.dart';
import '../../features/session/presentation/cubit/session_cubit.dart';
import '../../features/stage_fight/domain/repositories/stage_fight_gateway.dart';

// One account's connection to the game
abstract interface class GameLine {
  SessionRepository get sessions;

  Stream<AccountChange> get changes;

  Stream<FightReply> get fightReplies;

  StageFightGateway get fights;

  // Called once, before the first request
  void follow(SessionCubit session);

  // While `held`, nothing is sent
  GameRequests requests({bool Function() held});

  ActionSender sender({bool Function() held});

  Future<void> close();
}
