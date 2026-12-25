import 'dart:async';

import '../../../core/utils/format.dart';
import '../../ledger/domain/repositories/ledger_store.dart';
import '../../logs/domain/entities/log_entry.dart';
import '../../logs/domain/repositories/log_store.dart';
import '../../session/domain/entities/session_status.dart';
import '../../session/presentation/session_texts.dart';
import '../domain/duty_rules.dart';
import '../domain/entities/account_order.dart';
import '../domain/entities/guard_memo.dart';
import '../domain/entities/link_report.dart';
import '../domain/entities/phone_self.dart';
import '../domain/entities/phone_vitals.dart';
import '../domain/log_pager.dart';
import '../domain/repositories/guard_store.dart';
import '../domain/repositories/hosted_account.dart';
import '../domain/repositories/windows_link.dart';
import '../domain/vitals_book.dart';

part 'guard_shift_orders.dart';
part 'guard_shift_reports.dart';

abstract interface class GuardPost implements HostedAccount {
  void start();

  bool get busy;

  void setMode({required bool send, required bool work});

  void note(LogLevel level, String text);

  Future<void> close();
}

class GuardShift {
  static const fromPhone = 'Điện thoại: ';

  final WindowsLink link;
  final GuardStore store;
  final LogStore logs;
  final LedgerStore ledger;
  final Future<GuardPost> Function(int userId) post;
  final void Function(String line) show;
  final void Function(String text) alarm;
  final Future<PhoneVitals?> Function() vitals;
  final Future<void> Function(int userId, Map<String, Object?> changes) edit;
  final DateTime Function() _now;
  final _posts = <String, GuardPost>{};
  GuardMemo _memo = const GuardMemo();
  var _loaded = false;
  var _warnedUnready = false;
  final _pledged = <String, DateTime>{};
  PhoneVitals? _vitals;
  Future<void> _turn = Future.value();
  Future<void> _edits = Future.value();
  final _taking = <String>{};
  var _waiting = false;

  GuardShift({
    required this.link,
    required this.store,
    required this.logs,
    required this.ledger,
    required this.post,
    required this.show,
    required this.alarm,
    required this.vitals,
    required this.edit,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  GuardMemo get memo => _memo;

  Future<void> _inTurn(Future<void> Function() job) {
    final done = _turn.then((_) => job());
    _turn = done.catchError((Object _) {});
    return done;
  }

  Future<void> beat() async {
    if (_waiting) return;
    _waiting = true;
    await _inTurn(() async {
      _waiting = false;
      if (!_loaded) _memo = await store.memo();
      _loaded = true;
      await _sample();
      await _knock();
      await _shifts();
      if (_memo.knock == Knock.answered) await _handOver();
      await _keep();
    });
  }

  Future<void> _keep() async {
    _memo = _memo.copyWith(
      duty: {
        for (final MapEntry(key: ref, value: held) in _posts.entries)
          ref: held.status is SessionStopped
              ? 'Đang vào game'
              : SessionTexts.label(held.status),
      },
    );
    await store.saveMemo(_memo);
    show(_line());
  }

  void _measureGap(DateTime now) {
    final before = _memo.beatAt;
    if (before == null) return;
    final gap = now.difference(before);
    if (gap <= _memo.longestGap) return;
    _memo = _memo.copyWith(longestGap: gap, gapFrom: before);
  }

  Future<void> _knock() async {
    final now = _now();
    _measureGap(now);
    LinkReport? report;
    try {
      report = await link.report(self: await _self());
    } on LinkException {
      report = null;
    }
    if (report != null) {
      _memo = _memo.copyWith(
        beatAt: now,
        knock: Knock.answered,
        silent: 0,
        answeredAt: now,
        report: report,
        restUntil: {
          for (final MapEntry(key: ref, value: until)
              in _memo.restUntil.entries)
            if (!_windowsHolds(ref, report)) ref: until,
        },
      );
      if (await _deliverEdits()) await _refreshKit(report);
      return;
    }
    final online = await link.online();
    _memo = _memo.copyWith(
      beatAt: now,
      knock: online ? Knock.silent : Knock.phoneOffline,
      silent: online ? _memo.silent + 1 : 0,
    );
  }

  Future<PhoneSelf> _self() async {
    final config = await store.config();
    return PhoneSelf(
      enabled: config.enabled,
      send: config.send,
      ready: _memo.ready,
      longestGap: _memo.longestGap,
      duty: _memo.duty,
      work: config.dailyWork,
      vitals: _vitals,
    );
  }

  void _warnUnready() {
    final unable = !_memo.ready && _memo.silent >= DutyRules.silentKnocksInARow;
    if (unable && !_warnedUnready) {
      alarm('Laptop im nhưng điện thoại CHƯA CANH ĐƯỢC: chưa có gói canh');
    }
    _warnedUnready = unable;
  }

  Future<void> _refreshKit(LinkReport report) async {
    if (_memo.tablesHash != report.tablesHash && await link.installTables()) {
      _memo = _memo.copyWith(tablesHash: report.tablesHash);
    }
    if (_memo.kitHash != report.kitHash && await link.installKit()) {
      _memo = _memo.copyWith(kitHash: report.kitHash);
    }
  }

  Future<void> _shifts() async {
    _warnUnready();
    final knock = _memo.knock;
    if (knock == null || !_memo.ready) return;
    final config = await store.config();
    final accounts = await store.accounts();
    for (final ref in {..._posts.keys}.difference({...accounts.keys})) {
      await _leave(ref, 'tài khoản không còn trên laptop');
    }
    for (final MapEntry(key: ref, value: userId) in accounts.entries) {
      _noticeEnd(ref);
      final held = _posts[ref];
      final wanted =
          config.enabled &&
          (_promised(ref) ||
              DutyRules.wanted(
                knock: knock,
                silent: _memo.silent,
                last: _memo.report?.of(ref),
                onDuty: held != null,
                restUntil: _memo.restUntil[ref],
                now: _now(),
              ));
      if (wanted && held == null) {
        await _take(ref, userId, send: config.send);
      } else if (!wanted && held != null) {
        await _leave(
          ref,
          _resting(ref)
              ? 'nghỉ tới ${clockTime(_memo.restUntil[ref]!)}'
              : !config.enabled
              ? 'tắt "Canh giúp"'
              : 'laptop đã chạy lại',
        );
      } else if (held != null && _paused(held.status)) {
        held.start();
      }
      _posts[ref]?.setMode(
        send: config.send,
        work:
            config.dailyWork &&
            DutyRules.works(
              knock: knock,
              last: _memo.report?.of(ref),
              answeredAt: _memo.answeredAt,
              now: _now(),
            ),
      );
    }
  }

  static bool _windowsHolds(String ref, LinkReport? report) =>
      report?.of(ref)?.state == WindowsState.inGame;

  bool _paused(SessionStatus status) => switch (status) {
    SessionStopped() => true,
    SessionWaiting(:final retryAt) =>
      _memo.knock != Knock.phoneOffline &&
          retryAt.isAfter(_now().add(const Duration(minutes: 1))),
    _ => false,
  };

  bool _resting(String ref) => _memo.restUntil[ref]?.isAfter(_now()) ?? false;

  void _noticeEnd(String ref) {
    final ended = switch (_posts[ref]?.status) {
      final SessionEnded e => e,
      SessionWaiting(:final ended)
          when ended.reason == SessionEndReason.kickedElsewhere =>
        ended,
      _ => null,
    };
    if (ended == null) return;
    final holds = _windowsHolds(ref, _memo.report);
    if (_memo.knock == Knock.answered && holds) return;
    final kicked = ended.reason == SessionEndReason.kickedElsewhere;
    final yields = _memo.report?.of(ref)?.yields;
    final until = _now().add(
      kicked && yields != null ? yields : DutyRules.refusedLoginRest,
    );
    alarm(
      '${_name(ref)}: thôi canh tới ${clockTime(until)}. '
      '${SessionTexts.endReason(ended)}',
    );
    _memo = _memo.copyWith(restUntil: {..._memo.restUntil, ref: until});
  }

  String _name(String ref) => _memo.report?.of(ref)?.name ?? ref;

  Future<void> _take(String ref, int userId, {required bool send}) async {
    if (_posts.containsKey(ref) || !_taking.add(ref)) return;
    final GuardPost held;
    try {
      held = await post(userId);
    } finally {
      _taking.remove(ref);
    }
    _posts[ref] = held;
    final why = _promised(ref)
        ? 'bạn bấm trên điện thoại'
        : _memo.knock == Knock.silent
        ? 'laptop im ${_memo.silent} phút'
        : 'laptop mất mạng hoặc chưa chạy lại';
    held.note(
      LogLevel.warning,
      'Bắt đầu canh: $why${send ? '' : ' (chỉ ghi log, chưa gửi thật)'}.',
    );
    alarm('${_name(ref)}: $why, điện thoại vào canh');
    held.start();
  }

  Future<void> _leave(String ref, String why) async {
    final held = _posts.remove(ref);
    if (held == null) return;
    held.note(LogLevel.info, 'Thôi canh: $why.');
    await held.close();
  }

  String _line() {
    if (_posts.isNotEmpty) {
      return 'Đang canh: ${_posts.keys.map(_name).join(', ')}';
    }
    if (!_memo.ready) return 'CHƯA CANH ĐƯỢC: đang lấy gói canh từ laptop';
    return switch (_memo.knock) {
      Knock.answered => 'Laptop đang chạy tốt, điện thoại chỉ trông',
      Knock.silent => 'Laptop không trả lời ${_memo.silent} phút',
      Knock.phoneOffline => 'Điện thoại đang không có mạng',
      null => 'Đang hỏi laptop',
    };
  }

  Future<void> close() => _inTurn(_close);

  Future<void> _close() async {
    for (final ref in [..._posts.keys]) {
      await _leave(ref, 'tắt "Canh giúp"');
    }
    if (_memo.knock == Knock.answered) await _handOver();
    _memo = _memo.rested();
    await store.saveMemo(_memo);
  }
}
