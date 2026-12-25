part of 'autopilot.dart';

extension on Autopilot {
  bool _guard(DateTime now) {
    final s = settings();
    if (!s.flag(BoolSetting.sendActions)) return false;
    final intent = ProtectionPlanner.shield(
      numbers(),
      s,
      tables,
      now,
      _ownShield,
      _extraFor,
    ).where((i) => i.neverGivesUp && i.action != null).firstOrNull;
    if (intent == null || _givenUp.containsKey(intent.key)) return false;
    if (inStageFight()) {
      log(
        LogLevel.warning,
        'Bỏ trận ải đang đánh, đăng nhập lại để bật khiên: '
        '${AutopilotTexts.why(tables, intent.why)}',
      );
      leaveFight();
      return true;
    }
    _consider(intent, true, now);
    return false;
  }

  void _confirmShield(DateTime now, DateTime? heartbeat) {
    final sent = _shieldSent;
    if (sent == null) return;
    final state = numbers();
    final logged =
        state.shieldLog?.any(
          (e) =>
              e.itemId == sent.item &&
              !e.begin.isBefore(sent.at.subtract(AutoPlanner.logLag)),
        ) ??
        false;
    if (logged || (state.bag?[sent.item] ?? 0) < sent.count) {
      _shieldSent = null;
      _shieldRefused = 0;
      return;
    }
    if (heartbeat == null ||
        heartbeat.difference(sent.at) < Autopilot.heartbeatRound ||
        now.difference(sent.at) < Autopilot.shieldConfirm) {
      return;
    }
    _shieldNotTaken(now);
  }

  void _shieldNotTaken(DateTime now, [String? why]) {
    _shieldSent = null;
    _ownShield = null;
    _shieldRefused++;
    if (_shieldRefused == Autopilot.maxTries) {
      log(
        LogLevel.warning,
        'Server chưa nhận khiên sau ${Autopilot.maxTries} lần gửi'
        '${why == null ? '' : ': $why'}. Còn địch tới thì vẫn thử tiếp',
      );
    }
    if (_shieldRefused % Autopilot.maxTries == 0) {
      _givenUp['shield'] = now.add(Autopilot.refusedShieldRest);
    }
  }

  void _noteUsed(int itemId, DateTime now) {
    final shield = ProtectionPlanner.protectionMinutes(
      tables,
      itemId,
      AutoPlanner.effectShield,
    );
    if (shield != null) {
      _ownShield = Protection(now, now.add(Duration(minutes: shield)));
      _shieldSent = (item: itemId, count: numbers().bag?[itemId] ?? 0, at: now);
    }
    final anti = ProtectionPlanner.protectionMinutes(
      tables,
      itemId,
      AutoPlanner.effectAntiScout,
    );
    if (anti != null) {
      _ownAnti = Protection(now, now.add(Duration(minutes: anti)));
    }
  }

  void _blameCut() {
    final last = sender.lastSent;
    final now = _now();
    if (last == null || now.difference(last.at) > Autopilot.cutWithin) return;
    if (last.action is UseItemAction ||
        last.action is BuyItemAction ||
        last.action is ShelterAction) {
      return;
    }
    final kind = last.action.runtimeType;
    _cuts.removeWhere((_, cut) => now.difference(cut.at) > Autopilot.cutKept);
    final count = (_cuts[kind]?.count ?? 0) + 1;
    _cuts[kind] = (count: count, at: now);
    if (count < Autopilot.cutsInARowBeforeRest) return;
    log(
      LogLevel.warning,
      'Server ngắt kết nối ngay sau lệnh "'
      '${AutopilotTexts.action(tables, last.action)}" $count lần liền: '
      'nghỉ loại lệnh này ${Autopilot.cutRest.inMinutes} phút',
    );
  }

  bool _isPlay(AutoAction action) =>
      action is ArenaFightAction ||
      action is LabyrinthAction ||
      action is TycoonAction ||
      action is TycoonChestAction;

  bool _mustWait(AutoAction action, DateTime now) {
    // the game leaves its map, then opens the hospital
    if (action is HealAction) {
      return _scanner.state.running ||
          _within(_mapAnsweredAt, Autopilot.mapGap, now);
    }
    if (action is ScanMapAction) return sender.hasWaiting;
    return _isPlay(action) && _within(_playedAt, Autopilot.playGap, now);
  }

  static bool _within(DateTime? at, Duration gap, DateTime now) =>
      at != null && now.difference(at) < gap;

  Set<Type> _cutKinds(DateTime now) => {
    for (final MapEntry(:key, value: cut) in _cuts.entries)
      if (cut.count >= Autopilot.cutsInARowBeforeRest &&
          cut.at.add(Autopilot.cutRest).isAfter(now))
        key,
  };

  void _clearSurvived(DateTime now) {
    final last = sender.lastSent;
    if (last == null || now.difference(last.at) <= Autopilot.cutWithin) return;
    final cut = _cuts[last.action.runtimeType];
    if (cut != null && cut.at.isBefore(last.at)) {
      _cuts.remove(last.action.runtimeType);
    }
  }

  void _onAnswer(ActionAnswer refusal) {
    _cuts.remove(refusal.action.runtimeType);
    if (_orderAnswered(refusal)) return;
    final sent = _sentFor.remove(refusal.action);
    if (sent == null) return;
    if (refusal.taken) {
      _rests.taken(sent.intent.key);
      if (sent.intent.why is SanctuaryWaiting) _tries.remove(sent.intent.key);
      return;
    }
    final now = _now();
    final (:intent, :text, at: _) = sent;
    final action = refusal.action;
    final why = RefusalTexts.of(refusal.reply, refusal.code);
    _undo(action);
    _done.remove(intent.key);
    _tries.remove(intent.key);
    _cooldown.remove(intent.key);
    final flagged = refusal.cause == RefusalCause.flagged;
    if (flagged && !_halted) {
      _halted = true;
      log(
        LogLevel.error,
        'Dừng mọi việc tự động (trừ khiên): $text: $why. '
        'Tắt rồi bật lại "Gửi thật" để chạy tiếp',
      );
    }
    if (action is UseItemAction && action.itemId == _shieldSent?.item) {
      _shieldNotTaken(now, why);
      _cooldown[intent.key] = now.add(Autopilot.insistCooldown);
      return;
    }
    if (flagged) {
      _givenUp[intent.key] = now.add(Autopilot.refusedShieldRest);
      return;
    }
    if (action is WearGearAction) {
      _gearSkipped.add((action.slot, action.serial));
      log(LogLevel.warning, 'Server từ chối: $text: $why');
      return;
    }
    final rest = _rests.next(
      intent.key,
      refusal.cause,
      now,
      urgent: intent.urgent,
    );
    final until = rest == null ? _nextDay(now) : now.add(rest);
    final blocked = refusal.cause == RefusalCause.state;
    final field = action is GatherAction || action is HuntAction;
    if (blocked && field) {
      _paused[action.runtimeType] = now.add(RefusalRests.state);
    }
    if (!blocked || !field || rest == null) _givenUp[intent.key] = until;
    log(
      blocked ? LogLevel.warning : LogLevel.info,
      'Server từ chối: $text: $why, '
      '${rest == null ? 'thử lại ngày sau' : 'nghỉ ${_restText(rest)}'}',
    );
  }

  static String _restText(Duration rest) =>
      rest.inMinutes > 0 ? '${rest.inMinutes} phút' : '${rest.inSeconds} giây';

  void _undo(AutoAction action) {
    switch (action) {
      case UseItemAction(:final itemId):
        final anti = ProtectionPlanner.protectionMinutes(
          tables,
          itemId,
          AutoPlanner.effectAntiScout,
        );
        if (anti != null) _ownAnti = null;
        _boostUntil.remove(tables.boostItems[itemId]?.$1);
      case ShelterAction(:final slot):
        _shelterByApp = slot == null;
      default:
    }
  }
}
