import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/guard_memo.dart';
import '../../domain/entities/link_report.dart';
import '../../domain/entities/pairing.dart';
import '../../domain/entities/phone_vitals.dart';
import '../../domain/repositories/guard_store.dart';
import '../../domain/repositories/windows_link.dart';
import '../phone_service.dart';

class PhoneState extends Equatable {
  final bool loading;
  final bool paired;
  final GuardConfig config;
  final GuardMemo memo;
  final LinkReport? report;
  final LinkFailure? failure;
  final bool running;
  final bool exempt;
  final bool samsung;
  final List<PhoneVitals> vitals;

  const PhoneState({
    this.loading = true,
    this.paired = false,
    this.config = const GuardConfig(),
    this.memo = const GuardMemo(),
    this.report,
    this.failure,
    this.running = false,
    this.exempt = true,
    this.samsung = false,
    this.vitals = const [],
  });

  @override
  List<Object?> get props => [
    loading,
    paired,
    config,
    memo,
    report,
    failure,
    running,
    exempt,
    samsung,
    vitals,
  ];
}

class PhoneCubit extends Cubit<PhoneState> {
  final GuardStore store;
  final PhoneService service;
  final WindowsLink Function(Pairing pairing, List<String> addresses) connect;
  late final StreamSubscription<Object?> _clock;
  WindowsLink? _link;
  var _busy = false;
  var _icons = false;

  PhoneCubit({
    required this.store,
    required this.service,
    required this.connect,
    required Stream<Object?> clock,
  }) : super(const PhoneState()) {
    _clock = clock.listen((_) => refresh());
    unawaited(refresh());
  }

  WindowsLink? get link => _link;

  Future<void> refresh() async {
    if (_busy || isClosed) return;
    _busy = true;
    try {
      final pairing = await store.pairing();
      final memo = await store.memo();
      final link = pairing == null
          ? null
          : _link ??= connect(pairing, memo.report?.addresses ?? const []);
      LinkReport? report;
      LinkFailure? failure;
      try {
        report = await link?.report();
      } on LinkException catch (e) {
        failure = e.failure;
      }
      final next = PhoneState(
        loading: false,
        paired: pairing != null,
        config: await store.config(),
        memo: memo,
        report: report,
        failure: failure,
        running: await service.running(),
        exempt: await service.exempt(),
        samsung: (await service.maker()).toLowerCase() == 'samsung',
        vitals: await store.vitals(),
      );
      if (!isClosed) emit(next);
      if (report != null) unawaited(_fetchIcons());
    } finally {
      _busy = false;
    }
  }

  Future<void> _fetchIcons() async {
    if (_icons) return;
    _icons = true;
    _icons = await _link?.installIcons() ?? false;
  }

  Future<bool> pair(String text) async {
    final pairing = Pairing.decode(text);
    if (pairing == null) return false;
    await _forget(pairing);
    return true;
  }

  Future<void> unpair() => _forget(null);

  Future<void> _forget(Pairing? next) async {
    await service.stop();
    await store.savePairing(next);
    _link = null;
    if ((await store.config()).enabled) await service.start();
    await refresh();
  }

  Future<void> setEnabled(bool on) async {
    await store.saveConfig(state.config.copyWith(enabled: on));
    on ? await service.start() : await service.stop();
    await refresh();
  }

  Future<void> setSend(bool on) async {
    await store.saveConfig(state.config.copyWith(send: on));
    await refresh();
  }

  Future<void> setWork(bool on) async {
    await store.saveConfig(state.config.copyWith(work: on));
    await refresh();
  }

  Future<void> openAppSettings() => service.openAppSettings();

  Future<void> askExempt() => service.askExempt();

  @override
  Future<void> close() async {
    await _clock.cancel();
    return super.close();
  }
}
