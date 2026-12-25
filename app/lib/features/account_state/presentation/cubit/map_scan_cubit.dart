import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/game_requests.dart';

class MapScanState extends Equatable {
  final int sent;
  final int total;
  final bool running;
  final bool failed;

  const MapScanState({
    this.sent = 0,
    this.total = 0,
    this.running = false,
    this.failed = false,
  });

  @override
  List<Object?> get props => [sent, total, running, failed];
}

class MapScanCubit extends Cubit<MapScanState> {
  final GameRequests requests;
  final bool Function() held;
  final Duration wait;
  late final StreamSubscription<void> _replies;
  Timer? _timer;
  List<List<int>> _left = const [];
  var _mapUpdatesOn = false;

  MapScanCubit({
    required this.requests,
    required Stream<void> replies,
    bool Function()? held,
    this.wait = const Duration(milliseconds: 1500),
  }) : held = held ?? _never,
       super(const MapScanState()) {
    _replies = replies.listen((_) {
      if (state.running) _next();
    });
  }

  static bool _never() => false;

  void start(List<List<int>> requests) {
    _timer?.cancel();
    _left = requests;
    emit(MapScanState(total: requests.length, running: requests.isNotEmpty));
    if (requests.isNotEmpty) _next();
  }

  void watch(List<int> block) {
    if (state.running) return;
    _request(block);
  }

  void stop() {
    _timer?.cancel();
    if (isClosed) return;
    leave();
    emit(MapScanState(sent: state.sent, total: state.total));
  }

  void leave() {
    if (!_mapUpdatesOn) return;
    _mapUpdatesOn = false;
    if (!held()) requests.leaveMap();
  }

  bool _request(List<int> zones) {
    final ok = !held() && requests.mapZones(zones);
    if (ok) _mapUpdatesOn = true;
    return ok;
  }

  void _next() {
    _timer?.cancel();
    if (_left.isEmpty) return stop();
    if (!_request(_left.first)) {
      emit(MapScanState(sent: state.sent, total: state.total, failed: true));
      return;
    }
    _left = _left.sublist(1);
    emit(MapScanState(sent: state.sent + 1, total: state.total, running: true));
    _timer = Timer(wait, _next);
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    leave();
    unawaited(_replies.cancel());
    return super.close();
  }
}
