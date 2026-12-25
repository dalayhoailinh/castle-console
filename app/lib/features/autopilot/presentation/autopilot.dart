import 'dart:async';
import 'dart:math' hide log;

import '../../../core/tables/game_tables.dart';
import '../../../core/utils/format.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/map_scan.dart';
import '../../account_state/domain/repositories/game_requests.dart';
import '../../account_state/presentation/cubit/map_scan_cubit.dart';
import '../../logs/domain/entities/log_entry.dart';
import '../../session/domain/entities/session_status.dart';
import '../../settings/domain/entities/account_settings.dart';
import '../domain/action_outcome.dart';
import '../domain/auto_planner.dart';
import '../domain/protection_planner.dart';
import '../domain/entities/intent.dart';
import '../domain/item_planner.dart';
import '../domain/refusals.dart';
import '../domain/repositories/action_sender.dart';
import 'autopilot_texts.dart';
import 'refusal_texts.dart';

part 'autopilot_orders.dart';
part 'autopilot_replies.dart';

class Autopilot {
  static const settle = Duration(seconds: 8);
  static const urgentDelayMs = (500, 2000);
  static const normalDelayMs = (3000, 15000);
  static const urgentCooldown = Duration(seconds: 20);
  static const insistCooldown = Duration(seconds: 5);
  // the log follows a use within 0.3 s
  static const shieldConfirm = Duration(seconds: 5);
  // a reply this late is to a later heartbeat
  static const heartbeatRound = Duration(seconds: 2);
  static const normalCooldown = Duration(minutes: 2);
  static const refusedShieldRest = Duration(minutes: 10);
  static const dryCooldown = Duration(minutes: 10);
  static const maxRoutinePerMinute = 4;
  static const routineRetry = Duration(seconds: 20);
  static const maxTries = 3;
  static const sentKept = Duration(minutes: 1);
  static const triesKept = Duration(minutes: 30);
  static const cutWithin = Duration(seconds: 2);
  static const cutsInARowBeforeRest = 2;
  static const cutRest = Duration(minutes: 30);
  static const cutKept = Duration(hours: 1);
  static const mapFresh = Duration(minutes: 3);
  static const mapGap = Duration(seconds: 5);
  static const playGap = Duration(seconds: 3);

  final AccountSettings Function() settings;
  final AccountState Function() numbers;
  final SessionStatus Function() status;
  final ActionSender sender;
  final GameRequests requests;
  final void Function(LogLevel level, String text) log;
  final GameTables tables;
  final bool Function() inStageFight;
  final void Function() leaveFight;
  final Random _rng;
  final DateTime Function() _now;
  late final StreamSubscription<SessionStatus> _statuses;
  late final StreamSubscription<Object?> _clock;
  late final MapScanCubit _scanner;
  late final StreamSubscription<MapScanState> _scans;
  late final StreamSubscription<ActionAnswer> _answers;

  DateTime? _readyAt;
  Protection? _ownShield;
  Protection? _ownAnti;
  ({int item, int count, DateTime at})? _shieldSent;
  var _shieldRefused = 0;
  var _wasSending = false;
  final _due = <String, DateTime>{};
  final _cooldown = <String, DateTime>{};
  final _tries = <String, ({int count, DateTime at, AutoAction action})>{};
  final _done = <String>{};
  final _blockedLogged = <String, (Blocked, DateTime, bool)>{};
  final _extra = <String, Duration>{};
  var _routineSent = <DateTime>[];
  final _givenUp = <String, DateTime?>{}; // retry after; null = next login
  final _gearSkipped = <(int, int)>{};
  final _helpSent = <int>{}; // like the game: sent once, not waited for
  final _boostUntil = <int, DateTime>{}; // effect -> end of a boost used
  var _shelterByApp = false;
  final _sentFor = <AutoAction, ({Intent intent, String text, DateTime at})>{};
  final _rests = RefusalRests();
  final _paused = <Type, DateTime>{};
  var _halted = false;
  final _cuts = <Type, ({int count, DateTime at})>{};
  DateTime? _scannedAt;
  DateTime? _recalledAt;
  DateTime? _playedAt;
  DateTime? _mapAnsweredAt;
  late final StreamSubscription<void> _mapReplies;
  _ShieldOrder? _order;

  String? orderNote;

  Autopilot({
    required this.settings,
    required this.numbers,
    required this.status,
    required Stream<SessionStatus> statuses,
    required this.sender,
    required this.requests,
    required this.log,
    required this.tables,
    required Stream<Object?> clock,
    required Stream<void> mapReplies,
    bool Function()? busy,
    this.leaveFight = _stay,
    Random? rng,
    DateTime Function()? now,
  }) : inStageFight = busy ?? _idle,
       _rng = rng ?? Random(),
       _now = now ?? DateTime.now {
    _statuses = statuses.listen(_onStatus);
    _clock = clock.listen((_) => tick());
    _answers = sender.answers.listen(_onAnswer);
    _scanner = MapScanCubit(
      requests: requests,
      held: inStageFight,
      replies: mapReplies,
    );
    _mapReplies = mapReplies.listen((_) => _mapAnsweredAt = _now());
    var running = false;
    _scans = _scanner.stream.listen((scan) {
      final done = !scan.failed && scan.sent == scan.total;
      if (running && !scan.running && done) _scannedAt = _now();
      running = scan.running;
    });
  }

  void _onStatus(SessionStatus next) {
    switch (next) {
      case SessionConnecting(step: LoginStep.loginServer):
        _reset();
      case SessionInGame() when _readyAt == null:
        _readyAt = _now().add(settle);
      case SessionEnded(reason: SessionEndReason.serverClosed):
        _blameCut();
      default:
    }
  }

  void _reset() {
    _readyAt = null;
    _ownShield = null;
    _ownAnti = null;
    _shieldSent = null;
    _shieldRefused = 0;
    _due.clear();
    _cooldown.clear();
    _tries.clear();
    _done.clear();
    _extra.clear();
    _routineSent = [];
    _givenUp.removeWhere((_, until) => until == null);
    _gearSkipped.clear();
    _helpSent.clear();
    _boostUntil.clear();
    _shelterByApp = false;
    _sentFor.clear();
    _paused.clear();
    _scannedAt = null;
    _recalledAt = null;
    _scanner.stop();
  }

  static bool _idle() => false;
  static void _stay() {}

  void tick() {
    final now = _now();
    final ready = _readyAt;
    final current = status();
    if (_serveOrder(now)) return;
    if (current is! SessionInGame) return;
    final s = settings();
    final sending = s.flag(BoolSetting.sendActions);
    if (sending && !_wasSending) {
      _cooldown.clear();
      _blockedLogged.clear();
      _givenUp.clear();
      _gearSkipped.clear();
      _halted = false;
      _cuts.clear();
      _paused.clear();
      _rests.clear();
    }
    _wasSending = sending;
    _confirmShield(now, current.lastHeartbeat);
    _clearSurvived(now);
    _givenUp.removeWhere((_, until) => until != null && !until.isAfter(now));
    _paused.removeWhere((_, until) => !until.isAfter(now));
    if (_guard(now) || inStageFight()) return;
    if (ready == null || now.isBefore(ready)) return;
    if (_halted) return;
    final helps = numbers().social.helps;
    _helpSent.retainWhere(
      (serial) => helps?.any((h) => h.serial == serial) ?? false,
    );
    final intents = {
      for (final intent in AutoPlanner.decide(
        state: numbers(),
        settings: s,
        tables: tables,
        now: now,
        lordName: current.lord?.name,
        ownShield: _ownShield,
        ownAnti: _ownAnti,
        extraFor: _extraFor,
        mapFresh: _mapFresh(now, sending),
        givenUp: _givenUp.keys.toSet(),
        resting: {..._paused.keys, ..._cutKinds(now)},
        recalledAt: _recalledAt,
        lordLevel: current.lord?.level,
        lordKingdom: current.lord?.kingdom,
        gearSkipped: _gearSkipped,
        helpSent: _helpSent,
        boostUntil: _boostUntil,
        shelterByApp: _shelterByApp,
      ))
        intent.key: intent,
    };
    _due.removeWhere((key, _) => !intents.containsKey(key));
    _tries.removeWhere(
      (key, tried) =>
          !intents.containsKey(key) &&
          (ActionOutcome.took(tried.action, numbers()) ||
              now.difference(tried.at) >= triesKept),
    );
    _blockedLogged.removeWhere((key, v) => v.$3 && !intents.containsKey(key));
    final ordered = intents.values.toList()
      ..sort((a, b) => (b.urgent ? 1 : 0) - (a.urgent ? 1 : 0));
    for (final intent in ordered) {
      _consider(intent, sending, now);
    }
  }

  bool _mapFresh(DateTime now, bool sending) {
    final at = _scannedAt;
    if (at == null || _scanner.state.running) return false;
    return now.difference(at) < (sending ? mapFresh : dryCooldown);
  }

  Duration _extraFor(String key, int maxMinutes) => _extra.putIfAbsent(
    key,
    () => Duration(seconds: _rng.nextInt(maxMinutes * 60 + 1)),
  );

  void _consider(Intent intent, bool sending, DateTime now) {
    final action = intent.action;
    final blocked = intent.blocked;
    if (action == null) {
      if (blocked != null) _logBlocked(intent, blocked, now);
      return;
    }
    if (_givenUp.containsKey(intent.key)) return;
    if (_cutKinds(now).contains(action.runtimeType)) return;
    final until = _cooldown[intent.key];
    if (until != null && until.isAfter(now)) return;
    final refused = _done.contains(intent.key);
    final research = action is ResearchAction || action is TechnolabeAction;
    if (refused && !research) return;
    final text =
        '${AutopilotTexts.action(tables, action)}: ${AutopilotTexts.why(tables, intent.why)}';
    final tries = _tries[intent.key]?.count ?? 0;
    final endless = intent.neverGivesUp && action is UseItemAction;
    if (refused || (tries >= maxTries && !endless)) {
      final lasting = !intent.urgent && action is! WearGearAction;
      _givenUp[intent.key] = intent.neverGivesUp
          ? now.add(refusedShieldRest)
          : lasting
          ? _nextDay(now)
          : null;
      if (intent.neverGivesUp) _tries.remove(intent.key);
      if (action is WearGearAction) {
        _gearSkipped.add((action.slot, action.serial));
      }
      log(
        LogLevel.warning,
        'Không làm được: $text: đã gửi $tries lần, server vẫn chưa nhận'
        '${lasting ? ', thử lại ngày sau' : ''}',
      );
      return;
    }
    final due = _due[intent.key];
    if (due == null) {
      final (low, high) = intent.urgent ? urgentDelayMs : normalDelayMs;
      _due[intent.key] = now.add(
        intent.delay ??
            Duration(milliseconds: low + _rng.nextInt(high - low + 1)),
      );
      return;
    }
    if (due.isAfter(now) || _mustWait(action, now)) return;
    _due.remove(intent.key);

    if (!sending && !intent.sentInDryRun) {
      log(LogLevel.info, '[Thử, chưa gửi] $text');
      _cooldown[intent.key] = now.add(dryCooldown);
      if (action is WearGearAction) {
        _gearSkipped.add((action.slot, action.serial));
      }
      return;
    }
    _routineSent = [
      for (final at in _routineSent)
        if (now.difference(at) < const Duration(minutes: 1)) at,
    ];
    final routine = !intent.urgent && action is! WearGearAction;
    if (routine && _routineSent.length >= maxRoutinePerMinute) {
      _due[intent.key] = now.add(routineRetry);
      return;
    }
    if (!_send(action)) {
      log(LogLevel.warning, 'Không gửi được (phiên chưa vào game): $text');
      _cooldown[intent.key] = now.add(urgentCooldown);
      return;
    }
    if (routine) _routineSent.add(now);
    if (_isPlay(action)) _playedAt = now;
    _sentFor
      ..removeWhere((_, s) => now.difference(s.at) > sentKept)
      ..[action] = (intent: intent, text: text, at: now);
    _blockedLogged.remove(intent.key);
    _tries[intent.key] = (count: tries + 1, at: now, action: action);
    if (intent.oncePerSession) _done.add(intent.key);
    _cooldown[intent.key] = now.add(switch (intent) {
      Intent(neverGivesUp: true, action: UseItemAction()) => insistCooldown,
      Intent(urgent: true) => urgentCooldown,
      _ => normalCooldown,
    });
    if (action is UseItemAction) _noteUsed(action.itemId, now);
    if (action is HelpOthersAction) _helpSent.addAll(action.serials);
    if (action is ShelterAction) _shelterByApp = action.slot != null;
    if (action is UseItemAction) {
      if (tables.boostItems[action.itemId] case (final e, final minutes, _)) {
        _boostUntil[e] = now.add(Duration(minutes: minutes));
      }
    }
    final fled = action is RecallAction || action is WithdrawAction;
    if (fled && intent.urgent) _recalledAt = now;
    final repeated =
        intent.neverGivesUp && max(tries, _shieldRefused) >= maxTries;
    if (!repeated) log(LogLevel.info, 'Đã gửi: $text');
  }

  bool _send(AutoAction action) => switch (action) {
    ScanMapAction(:final zone, :final point, :final factor) => _scan(
      zone,
      point,
      factor,
    ),
    _ => sender.send(action),
  };

  bool _scan(int zone, int point, int factor) {
    if (status() is! SessionInGame) return false;
    _scanner.start(MapScan.square(zone, point, factor));
    return true;
  }

  void _logBlocked(Intent intent, Blocked blocked, DateTime now) {
    final last = _blockedLogged[intent.key];
    final known = last?.$1.runtimeType == blocked.runtimeType;
    if (last != null && known && last.$2.isAfter(now)) return;
    _blockedLogged[intent.key] = (blocked, _nextDay(now), intent.urgent);
    log(
      LogLevel.warning,
      'Không làm được: ${AutopilotTexts.why(tables, intent.why)}, '
      'nhưng ${AutopilotTexts.blocked(blocked)}',
    );
  }

  DateTime _nextDay(DateTime now) {
    final reset = numbers().heroGacha?.resetAt;
    return reset != null && reset.isAfter(now)
        ? reset
        : now.add(const Duration(days: 1));
  }

  Future<void> close() async {
    await _clock.cancel();
    await _statuses.cancel();
    await _scans.cancel();
    await _mapReplies.cancel();
    await _answers.cancel();
    await _scanner.close();
  }
}
