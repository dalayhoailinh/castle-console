import 'dart:io';

import 'package:app/core/di/game_line.dart';
import 'package:app/core/di/injection.dart';
import 'package:app/core/di/windows_game.dart';
import 'package:app/core/di/no_game.dart';
import 'package:app/core/paths/repo_paths.dart';
import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/accounts/presentation/account_runtimes.dart';
import 'package:app/features/autopilot/domain/repositories/action_sender.dart';
import 'package:app/features/session/presentation/cubit/session_cubit.dart';
import 'package:app/features/stage_fight/domain/repositories/stage_fight_gateway.dart';
import 'package:flutter_test/flutter_test.dart';

final asked = <String>[];

class _Line extends NoGameLine {
  const _Line();

  @override
  void follow(SessionCubit session) => asked.add('journal');

  @override
  Stream<AccountChange> get changes {
    asked.add('numbers');
    return super.changes;
  }

  @override
  Stream<FightReply> get fightReplies {
    asked.add('fights');
    return super.fightReplies;
  }

  @override
  ActionSender sender({bool Function()? held}) {
    asked.add('sender');
    return super.sender(held: held);
  }
}

class _Game extends NoGame implements WindowsGame {
  const _Game();

  @override
  GameLine line(int userId) => const _Line();
}

void main() {
  test('one packet reaches the numbers before the fight and the sender', () {
    final folder = Directory.systemTemp.createTempSync('order');
    addTearDown(() => folder.deleteSync(recursive: true));
    addTearDown(getIt.reset);
    configureDependencies(RepoPaths(folder), const GameTables(), const _Game());
    getIt<AccountRuntimes>().of(1);
    expect(asked, ['journal', 'numbers', 'fights', 'sender']);
  });
}
