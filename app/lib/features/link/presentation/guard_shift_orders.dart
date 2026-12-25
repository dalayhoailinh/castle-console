part of 'guard_shift.dart';

extension ShiftOrders on GuardShift {
  static const _pledge = Duration(minutes: 4);

  HostedAccount? host(String ref) => _posts[ref];

  bool _promised(String ref) =>
      (_posts[ref]?.busy ?? false) || (_pledged[ref]?.isAfter(_now()) ?? false);

  Future<bool> obey(String ref, AccountOrder order) async {
    final userId = (await store.accounts())[ref];
    if (userId == null) return false;
    final held = _posts[ref];
    switch (order) {
      case SettingsOrder(:final changes):
        await _editPending(
          (edits) => {
            ...edits,
            ref: {...?edits[ref], ...changes},
          },
        );
        await (held == null ? edit(userId, changes) : held.obey(order));
        return true;
      case StartOrder() || ShieldOrder():
        if (held != null && order is ShieldOrder) {
          await held.obey(order);
          return true;
        }
        final windows =
            order is StartOrder &&
            _memo.knock == Knock.answered &&
            GuardShift._windowsHolds(ref, _memo.report);
        if (windows || !_memo.ready || held != null) return false;
        unawaited(_takeByHand(ref, userId, order));
        return true;
      case StopOrder() || StayStoppedOrder():
        if (held == null) return false;
        unawaited(_dismiss(ref));
        return true;
      case AskOrder():
        await held?.obey(order);
        return held != null;
    }
  }

  Future<void> _takeByHand(String ref, int userId, AccountOrder order) async {
    _pledged[ref] = _now().add(_pledge);
    _memo = _memo.copyWith(restUntil: {..._memo.restUntil}..remove(ref));
    if (_posts[ref] == null) {
      await _take(ref, userId, send: (await store.config()).send);
    }
    if (order is ShieldOrder) await _posts[ref]?.obey(order);
    await _keep();
  }

  Future<void> _dismiss(String ref) async {
    final yields = _memo.report?.of(ref)?.yields ?? DutyRules.refusedLoginRest;
    final until = _now().add(yields);
    _pledged.remove(ref);
    _memo = _memo.copyWith(restUntil: {..._memo.restUntil, ref: until});
    await _leave(ref, 'bạn bấm Dừng, nghỉ tới ${clockTime(until)}');
    await _keep();
  }

  Future<void> _editPending(
    Map<String, Map<String, Object?>> Function(
      Map<String, Map<String, Object?>> edits,
    )
    change,
  ) {
    final done = _edits.then(
      (_) async => store.savePending(change(await store.pending())),
    );
    _edits = done.catchError((Object _) {});
    return done;
  }

  Future<bool> _deliverEdits() async {
    await _edits;
    for (final MapEntry(key: ref, value: sent)
        in (await store.pending()).entries) {
      try {
        await link.order(ref, SettingsOrder(sent));
      } on LinkException catch (e) {
        if (e.failure != LinkFailure.absent) return false;
      }
      await _editPending((edits) {
        final left = {
          for (final MapEntry(:key, :value) in (edits[ref] ?? const {}).entries)
            if (!sent.containsKey(key) || '${sent[key]}' != '$value')
              key: value,
        };
        final others = {...edits}..remove(ref);
        return left.isEmpty ? others : {...others, ref: left};
      });
    }
    return true;
  }
}
