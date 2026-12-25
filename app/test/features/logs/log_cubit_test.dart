import 'dart:async';
import 'dart:io';

import 'package:app/features/logs/data/datasources/log_file_store.dart';
import 'package:app/features/logs/domain/entities/log_entry.dart';
import 'package:app/features/logs/presentation/cubit/log_cubit.dart';
import 'package:app/features/session/domain/entities/session_status.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final at = DateTime(2026, 12, 1, 13, 15, 46);
  late Directory folder;

  setUp(() async => folder = await Directory.systemTemp.createTemp('logs'));
  tearDown(() => folder.delete(recursive: true));

  test(
    'file store: one folder per account, one file per day, time + level + text',
    () async {
      final store = LogFileStore(folder);

      await store.append(42, LogEntry(at, LogLevel.warning, 'Đã ngắt'));
      await store.append(42, LogEntry(at, LogLevel.info, 'Đang hỏi'));

      final file = File('${folder.path}/42/2026-12-01.log');
      expect(file.readAsLinesSync(), [
        '13:15:46 [Cảnh báo] Đã ngắt',
        '13:15:46 [Thông tin] Đang hỏi',
      ]);
    },
  );

  test(
    'cubit: session changes become lines on screen and in the file, in order',
    () async {
      final sessions = StreamController<SessionStatus>();
      final store = LogFileStore(folder);
      final cubit = LogCubit(
        userId: 7,
        sessions: sessions.stream,
        current: const SessionStopped(),
        store: store,
        now: () => at,
      );

      sessions
        ..add(const SessionConnecting(LoginStep.loginServer))
        ..add(const SessionConnecting(LoginStep.gameServer))
        ..add(SessionInGame(since: at))
        ..add(SessionInGame(since: at, lastHeartbeat: at))
        ..add(const SessionEnded(SessionEndReason.serverClosed));
      await pumpEventQueue();
      await cubit.close();

      expect(cubit.state.map((e) => e.text), [
        'Đang hỏi server đăng nhập…',
        'Đang vào server game…',
        'Vào game',
        'Đã ngắt. Server đóng kết nối.',
      ]);
      expect(store.fileFor(7, at).readAsLinesSync(), hasLength(4));
    },
  );

  test('reopened: the file of today first, the day before on asking', () async {
    final store = LogFileStore(folder);
    final yesterday = DateTime(2026, 11, 30, 22);
    await store.append(7, LogEntry(yesterday, LogLevel.warning, 'hôm qua'));
    await store.append(7, LogEntry(at, LogLevel.info, 'sáng nay'));
    final sessions = StreamController<SessionStatus>();
    final cubit = LogCubit(
      userId: 7,
      sessions: sessions.stream,
      current: const SessionStopped(),
      store: store,
      now: () => at,
    );
    await cubit.stream.first;
    sessions.add(const SessionConnecting(LoginStep.loginServer));
    await pumpEventQueue();
    expect(cubit.state.map((e) => e.text), [
      'sáng nay',
      'Đang hỏi server đăng nhập…',
    ]);
    await cubit.loadOlder();
    expect(cubit.state.first, LogEntry(yesterday, LogLevel.warning, 'hôm qua'));
    expect(cubit.hasOlder, isTrue);
    await cubit.loadOlder();
    expect(cubit.hasOlder, isFalse);
    expect(cubit.state, hasLength(3));
    await cubit.close();
    expect(
      store.fileFor(7, at).readAsLinesSync(),
      hasLength(2),
      reason: 'read lines are not written again',
    );
  });

  test(
    'Nhật Ký: files older than N days go, no file when asked, every line kept',
    () async {
      final store = LogFileStore(folder);
      for (final day in [26, 30, 1]) {
        final when = DateTime(2026, day == 1 ? 12 : 11, day, 9);
        await store.append(7, LogEntry(when, LogLevel.info, 'x'));
      }
      var settings = const AccountSettings().withNumber(
        IntSetting.logKeepDays,
        2,
      );
      final sessions = StreamController<SessionStatus>();
      final cubit = LogCubit(
        userId: 7,
        sessions: sessions.stream,
        current: const SessionStopped(),
        store: store,
        settings: () => settings,
        now: () => at,
      );
      await cubit.stream.first;
      expect(
        Directory('${folder.path}/7')
            .listSync()
            .map((f) => f.uri.pathSegments.last)
            .toList()
          ..sort(),
        ['2026-11-30.log', '2026-12-01.log'],
      );

      settings = settings
          .withFlag(BoolSetting.saveLogFile, false)
          .withFlag(BoolSetting.keepLogLines, true);
      for (var i = 0; i <= LogCubit.maxShown; i++) {
        cubit.note(LogLevel.info, 'dòng $i');
      }
      await cubit.close();
      expect(
        cubit.state,
        hasLength(LogCubit.maxShown + 2),
        reason: 'the line read from the file of today too',
      );
      expect(
        File('${folder.path}/7/2026-12-01.log').readAsLinesSync(),
        hasLength(1),
      );
    },
  );
}
