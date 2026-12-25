import '../../../../core/tables/game_tables.dart';
import '../ladder_climb.dart';
import '../stage_search.dart';

sealed class LadderRecord {
  final DateTime at;

  const LadderRecord(this.at);
}

final class LadderSearched extends LadderRecord {
  final int lord;
  final List<RungTry> rungs;
  final LadderRoute route;

  const LadderSearched(super.at, this.lord, this.rungs, this.route);
}

final class LadderFought extends LadderRecord {
  final HeroStage stage;
  final SearchGoal goal;
  final bool replayWon;
  final bool timed;
  final int stars;

  const LadderFought(
    super.at,
    this.stage,
    this.goal,
    this.replayWon,
    this.timed,
    this.stars,
  );
}
