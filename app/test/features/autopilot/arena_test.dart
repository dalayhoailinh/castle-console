import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/hero.dart';
import 'package:app/features/autopilot/domain/arena_planner.dart';
import 'package:flutter_test/flutter_test.dart';

OwnedHero hero(int id, {int level = 60, int rank = 7, int star = 3}) =>
    OwnedHero(
      heroId: id,
      level: level,
      exp: 0,
      enhance: rank,
      star: star,
      equipMask: 0,
      skills: const [1, 1, 1, 1],
    );

void main() {
  test('a team goes out front to back by Heros.Pos, as every sample', () {
    const tables = GameTables(
      heroPositions: {10: 200, 17: 380, 16: 400, 20: 420, 15: 770},
    );
    final team = ArenaPlanner.lineUp([
      for (final id in [15, 10, 20, 17, 16]) hero(id),
    ], tables);
    expect([for (final h in team) h.heroId], [10, 17, 16, 20, 15]);
  });

  test('team: topic heroes, then more stars, rank, level', () {
    final heroes = [
      hero(1, star: 1),
      hero(2, star: 5),
      hero(3, star: 3, rank: 8),
      hero(4, star: 3, rank: 6),
      hero(5, star: 3, rank: 8, level: 50),
      hero(6, star: 4),
    ];
    final team = ArenaPlanner.bestTeam(heroes, (_) => false);
    expect([for (final h in team) h.heroId], [2, 6, 3, 5, 4]);
    final topic = ArenaPlanner.bestTeam(heroes, (id) => id == 1);
    expect(
      [for (final h in topic) h.heroId],
      [1, 2, 6, 3, 5],
      reason: 'the gold star of the game first',
    );
  });
}
