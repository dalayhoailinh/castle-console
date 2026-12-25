import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import '../../../core/tables/game_tables.dart';
import '../domain/entities/fight.dart';
import '../domain/entities/ladder_record.dart';
import '../domain/ladder_climb.dart';
import '../domain/repositories/ladder_journal.dart';

class LadderFileJournal implements LadderJournal {
  final Directory folder;

  const LadderFileJournal(this.folder);

  @override
  Future<void> add(int userId, LadderRecord record) async {
    final line = jsonEncode(toJson(record));
    try {
      final file = File(
        [folder.path, '$userId', 'ladder.jsonl'].join(Platform.pathSeparator),
      );
      await file.parent.create(recursive: true);
      await file.writeAsString('$line\n', mode: FileMode.append, flush: true);
    } on FileSystemException catch (e) {
      developer.log('ladder line not written', name: 'ladder', error: e);
    }
  }

  static Map<String, Object?> toJson(LadderRecord record) => switch (record) {
    LadderSearched(:final at, :final lord, :final rungs, :final route) => {
      'at': at.toIso8601String(),
      'kind': 'search',
      'lord': lord,
      'aim': _stage(route.aim),
      ..._route(route),
      'rungs': [for (final r in rungs) _rung(r)],
    },
    LadderFought(
      :final at,
      :final stage,
      :final goal,
      :final replayWon,
      :final timed,
      :final stars,
    ) =>
      {
        'at': at.toIso8601String(),
        'kind': 'fight',
        'stage': _stage(stage),
        'team': goal.team,
        'forms': _forms(goal.now, goal.team),
        'replayWon': replayWon,
        'timed': timed,
        'stars': stars,
      },
  };

  static List<int> _stage(HeroStage s) => [s.mode, s.point];

  static Map<String, Object?> _route(LadderRoute route) => switch (route) {
    FightAim(:final pick) => {'route': 'aim', 'pick': _pick(route.aim, pick)},
    FightOnTheWay(:final aimPick, :final stage, :final pick) => {
      'route': 'way',
      'pick': _pick(stage, pick),
      'aimPick': _pick(route.aim, aimPick),
    },
    LordShort(:final other) => {
      'route': 'lord',
      if (other != null) 'needs': _stage(other),
    },
  };

  static Map<String, Object?> _pick(HeroStage stage, LadderPick pick) => {
    'stage': _stage(stage),
    'rung': pick.rung,
    'team': pick.goal.team,
    'wins': pick.wins,
    'days': pick.days,
    'forms': _forms(pick.goal.forms, pick.goal.team),
    'dropped': [
      for (final (hero, part) in pick.dropped) [hero, part.name],
    ],
    'through': [for (final s in pick.through) _stage(s)],
  };

  static Map<String, Object?> _rung(RungTry r) {
    final heroes = {
      for (final t in r.teams) ...t.lineup.team,
      ...?r.best?.team,
    };
    return {
      'stage': _stage(r.stage),
      'rung': r.rung,
      'best': r.best?.team,
      'passed': r.passed?.team,
      'days': r.days,
      'forms': _forms(r.forms, heroes),
      'teams': [
        for (final (:lineup, :days) in r.teams)
          {
            'team': lineup.team,
            'wins': lineup.wins,
            'solved': lineup.winsWithTimedUltras,
            'days': days,
          },
      ],
    };
  }

  // hero id -> [level, rank, star, gear mask]
  static Map<String, List<int>> _forms(
    Map<int, HeroForm> forms,
    Iterable<int> heroes,
  ) => {
    for (final h in heroes)
      if (forms[h] case final f?) '$h': [f.level, f.rank, f.star, f.mask],
  };
}
