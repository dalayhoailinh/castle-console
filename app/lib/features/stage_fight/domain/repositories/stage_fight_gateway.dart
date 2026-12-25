import '../entities/fight.dart';
import '../hero_ladder.dart';
import '../stage_search.dart';

sealed class FightReply {
  const FightReply();
}

final class SimVersionSeen extends FightReply {
  final int version;

  const SimVersionSeen(this.version);
}

final class FightStarted extends FightReply {
  final FightStart? start;

  const FightStarted(this.start);
}

final class FightEnded extends FightReply {
  final int stars;

  const FightEnded(this.stars);
}

abstract interface class StageFightGateway {
  bool get canSimulate;

  Future<int> simVersion();

  Future<List<int>> scores({
    required List<TeamLine> teams,
    required int kind,
    required int id,
    required int from,
    required int seeds,
  });

  Future<List<int>> winsOf({
    required List<TeamLine> teams,
    required int kind,
    required int id,
    bool quick = false,
    int? need,
    int seeds = HeroLadder.seeds,
  });

  Future<(FightResult, bool)> replay(FightStart start);

  bool enter(int mode, int point, List<int> team);

  bool finish(int battleId, FightResult result);
}
