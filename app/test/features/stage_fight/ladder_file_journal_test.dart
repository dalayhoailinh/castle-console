import 'dart:convert';
import 'dart:io';

import 'package:app/features/stage_fight/data/ladder_file_journal.dart';
import 'package:app/features/stage_fight/domain/entities/fight.dart';
import 'package:app/features/stage_fight/domain/entities/ladder_record.dart';
import 'package:app/features/stage_fight/domain/hero_ladder.dart';
import 'package:app/features/stage_fight/domain/ladder_climb.dart';
import 'package:app/features/stage_fight/domain/stage_search.dart';
import 'package:flutter_test/flutter_test.dart';

import 'hero_ladder_test.dart' show knight, stage;

const squire = 4;
const knightNow = HeroForm(10, 1, 1, 0);
const knightUp = HeroForm(20, 1, 1, 0);

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('ladder'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('a search and a fight, one JSON line each', () async {
    final at = stage(1, 9);
    const goal = SearchGoal(
      team: [knight],
      now: {knight: knightNow},
      steps: [],
      forms: {knight: knightUp},
    );
    const rated = Lineup([knight], 4, 10, 0, winsWithTimedUltras: true);
    final journal = LadderFileJournal(dir);
    await journal.add(
      7,
      LadderSearched(
        DateTime(2026, 12, 20, 9),
        27,
        [
          RungTry(
            at,
            1,
            rated,
            rated,
            0.2,
            forms: const {knight: knightUp, squire: knightUp},
            teams: const [
              (lineup: rated, days: 0.2),
              (lineup: Lineup([squire], 1, 10, 0), days: null),
            ],
          ),
        ],
        FightAim(
          at,
          LadderPick(
            rung: 1,
            wins: 3,
            days: 0.1,
            goal: goal,
            dropped: const [(knight, HeroPart.gear)],
          ),
        ),
      ),
    );
    await journal.add(
      7,
      LadderFought(DateTime(2026, 12, 20, 10), at, goal, true, false, 2),
    );

    final lines = File('${dir.path}/7/ladder.jsonl').readAsLinesSync();
    expect(lines, hasLength(2));
    final search = jsonDecode(lines[0]) as Map<String, Object?>;
    expect(search['kind'], 'search');
    expect(search['route'], 'aim');
    expect((search['pick'] as Map)['dropped'], [
      [knight, 'gear'],
    ]);
    final rung = (search['rungs'] as List).single as Map;
    expect(rung['teams'], [
      {
        'team': [knight],
        'wins': 4,
        'solved': true,
        'days': 0.2,
      },
      {
        'team': [squire],
        'wins': 1,
        'solved': false,
        'days': null,
      },
    ]);
    expect(rung['forms'], {
      '$knight': [20, 1, 1, 0],
      '$squire': [20, 1, 1, 0],
    });
    final fight = jsonDecode(lines[1]) as Map<String, Object?>;
    expect(fight, {
      'at': '2026-12-20T10:00:00.000',
      'kind': 'fight',
      'stage': [1, 9],
      'team': [knight],
      'forms': {
        '$knight': [10, 1, 1, 0],
      },
      'replayWon': true,
      'timed': false,
      'stars': 2,
    });
  });
}
