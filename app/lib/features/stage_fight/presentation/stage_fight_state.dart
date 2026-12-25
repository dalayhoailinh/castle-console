part of 'stage_fighter.dart';

class StageFightState {
  final HeroStage? aim;
  final SearchGoal? aimGoal;
  final HeroStage? target;
  final Lineup? lineup;
  final SearchGoal? goal;
  final Map<int, HeroGoal> goals;
  final GoalNode? tree;
  final (int, HeroStage?)? working;
  final bool growing;
  final bool searching;
  final String? note;
  final String? ladder;

  const StageFightState({
    this.aim,
    this.aimGoal,
    this.target,
    this.lineup,
    this.goal,
    this.goals = const {},
    this.tree,
    this.working,
    this.growing = false,
    this.searching = false,
    this.note,
    this.ladder,
  });

  StageFightState copy({
    GoalNode? tree,
    bool? searching,
    Lineup? lineup,
    String? ladder,
    (int, HeroStage?)? working,
    bool idle = false,
  }) => StageFightState(
    aim: aim,
    aimGoal: aimGoal,
    target: target,
    lineup: lineup ?? this.lineup,
    goal: goal,
    goals: goals,
    tree: tree ?? this.tree,
    working: idle ? null : working ?? this.working,
    growing: tree == null && growing,
    searching: searching ?? this.searching,
    note: note,
    ladder: ladder ?? this.ladder,
  );
}
