part of 'guard_shift.dart';

extension on GuardShift {
  Future<void> _sample() async {
    try {
      final now = await vitals();
      if (now == null) return;
      final sample = _vitals = now.onDuty(_posts.length);
      final book = VitalsBook.add(await store.vitals(), sample);
      if (book != null) await store.saveVitals(book);
    } on Exception {
      return;
    }
  }

  Future<void> _handOver() async {
    try {
      for (final MapEntry(key: ref, value: userId)
          in (await store.accounts()).entries) {
        if (_posts.containsKey(ref)) continue;
        await _handLines(ref, userId);
        final trades = await ledger.cargo(userId);
        if (trades.isEmpty) continue;
        await link.pushTrades(ref, trades);
        await ledger.clearCargo(userId);
      }
      final sent = _memo.vitalsSent;
      final samples = [
        for (final v in await store.vitals())
          if (sent == null || v.at.isAfter(sent)) v,
      ];
      if (samples.isEmpty) return;
      await link.pushVitals(samples);
      _memo = _memo.copyWith(vitalsSent: samples.last.at);
    } on LinkException {
      return;
    }
  }

  Future<void> _handLines(String ref, int userId) async {
    final today = LogPager.dayOf(_now());
    final lines = <LogEntry>[];
    for (
      DateTime? day = today;
      day != null;
      day = await logs.dayBefore(userId, day)
    ) {
      lines.insertAll(0, await logs.read(userId, day));
    }
    if (lines.isEmpty) return;
    await link.pushLog(ref, [
      for (final e in lines)
        LogEntry(e.time, e.level, '${GuardShift.fromPhone}${e.text}'),
    ]);
    await logs.prune(userId, today.add(const Duration(days: 2)));
  }
}
