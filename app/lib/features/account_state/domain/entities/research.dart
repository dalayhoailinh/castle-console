import 'package:equatable/equatable.dart';

class ResearchState extends Equatable {
  final Map<int, int> levels; // research id -> level, zeros left out
  final int runningId; // 0 = idle
  final int targetLevel;
  final DateTime? endsAt;

  const ResearchState({
    required this.levels,
    required this.runningId,
    required this.targetLevel,
    this.endsAt,
  });

  bool get isBusy => runningId != 0 && endsAt != null;

  @override
  List<Object?> get props => [levels, runningId, targetLevel, endsAt];
}

class TalentState extends Equatable {
  final Map<int, int> levels; // talent id -> level, zeros left out
  final int unspent;

  const TalentState({required this.levels, required this.unspent});

  @override
  List<Object?> get props => [levels, unspent];
}
