import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/ledger/data/ledger_file_store.dart';
import '../../features/link/data/phone_codec.dart';
import '../../features/link/domain/phone_logs.dart';
import '../../features/link/presentation/android_phone_service.dart';
import '../../features/link/presentation/cubit/phone_cubit.dart';
import '../../features/link/presentation/guard_shift.dart';
import '../../features/link/presentation/on_screen.dart';
import '../../features/link/presentation/pages/phone_page.dart';
import '../../features/logs/data/datasources/log_file_store.dart';
import '../../features/settings/data/settings_file_store.dart';
import '../../features/settings/domain/settings_changes.dart';
import '../paths/repo_paths.dart';
import '../theme/app_theme.dart';
import 'phone_game.dart';
import 'phone_screen_injection.dart';

Future<void> runPhoneApp(PhoneGame game) async {
  WidgetsFlutterBinding.ensureInitialized();
  const service = AndroidPhoneService();
  final paths = RepoPaths(Directory(await service.folder()));
  final store = game.store(paths);
  runApp(
    BlocProvider(
      create: (_) => PhoneCubit(
        store: store,
        service: service,
        connect: (pairing, learned) => game.windows(paths, pairing, learned),
        clock: ticksOnScreen(const Duration(seconds: 15)),
      ),
      child: MaterialApp(
        title: 'Canh thành',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        home: PhonePage(
          open: PhoneScreens(paths, service: game.service).open,
          shifts: PhoneLogs(
            store: store,
            logs: LogFileStore(paths.logs),
            now: DateTime.now,
          ),
        ),
      ),
    ),
  );
}

// Runs in the Android service, with no screen
Future<void> runGuard(List<String> args, PhoneGame game) async {
  WidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('guard/service');
  final paths = RepoPaths(Directory(args.first));
  final store = game.store(paths);
  final pairing = await store.pairing();
  if (pairing == null) {
    await channel.invokeMethod<void>('finished');
    return;
  }
  void alarm(String text) =>
      unawaited(channel.invokeMethod<void>('alarm', text));
  final learned = (await store.memo()).report?.addresses ?? const [];
  final shift = GuardShift(
    link: game.windows(paths, pairing, learned),
    store: store,
    logs: LogFileStore(paths.logs),
    post: (userId) => game.post(userId, paths: paths, alarm: alarm),
    show: (line) => unawaited(channel.invokeMethod<void>('show', line)),
    alarm: alarm,
    ledger: LedgerFileStore(paths.ledger),
    vitals: () async {
      final now = await channel.invokeMethod<Map<Object?, Object?>>('vitals');
      return now == null ? null : PhoneCodec.readVitals(now);
    },
    edit: (userId, changes) async {
      final files = SettingsFileStore(paths.settings);
      final saved = await files.load(userId);
      await files.save(userId, SettingsChanges.apply(saved, changes));
    },
  );
  final stopServing = game.serve(shift);
  Future<void> beat() async {
    try {
      await shift.beat();
      await channel.invokeMethod<void>('duty', shift.memo.duty.isNotEmpty);
    } on Exception catch (e) {
      await channel.invokeMethod<void>('show', 'Lỗi: ${e.runtimeType}');
    }
  }

  final clock = Timer.periodic(const Duration(minutes: 1), (_) => beat());
  channel.setMethodCallHandler((call) async {
    if (call.method != 'quit') return;
    clock.cancel();
    stopServing();
    await shift.close();
    await channel.invokeMethod<void>('finished');
  });
  unawaited(game.cleanUp(paths));
  await beat();
}
