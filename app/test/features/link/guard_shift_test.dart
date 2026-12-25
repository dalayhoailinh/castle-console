import 'dart:async';

import 'package:app/features/account_state/domain/entities/quests.dart';
import 'package:app/features/ledger/domain/entities/cargo_trade.dart';
import 'package:app/features/ledger/domain/repositories/ledger_store.dart';
import 'package:app/features/link/domain/entities/account_order.dart';
import 'package:app/features/link/domain/entities/account_view.dart';
import 'package:app/features/link/domain/entities/guard_memo.dart';
import 'package:app/features/link/domain/entities/link_report.dart';
import 'package:app/features/link/domain/entities/log_page.dart';
import 'package:app/features/link/domain/entities/pairing.dart';
import 'package:app/features/link/domain/entities/phone_self.dart';
import 'package:app/features/link/domain/entities/phone_vitals.dart';
import 'package:app/features/link/domain/repositories/guard_store.dart';
import 'package:app/features/link/domain/repositories/windows_link.dart';
import 'package:app/features/link/presentation/guard_shift.dart';
import 'package:app/features/link/presentation/windows_states.dart';
import 'package:app/features/logs/domain/entities/log_entry.dart';
import 'package:app/features/logs/domain/repositories/log_store.dart';
import 'package:app/features/session/domain/entities/session_status.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:app/features/account_state/domain/entities/resources.dart';
import 'package:flutter_test/flutter_test.dart';

const ref = '0001';
const user = 900010001;

class _Windows implements WindowsLink {
  LinkReport? answer;
  var phoneOnline = true;
  var home = true;
  var takesLogs = true;
  final pushed = <LogEntry>[];

  PhoneSelf? told;

  @override
  Future<LinkReport> report({PhoneSelf? self}) async {
    final there = answer;
    if (there == null) throw const LinkException(LinkFailure.unreachable);
    told = self;
    return there;
  }

  @override
  Future<bool> online() async => phoneOnline;

  @override
  Future<bool> installKit() async => home;

  @override
  Future<bool> installTables() async => home;

  @override
  Future<void> pushLog(String ref, List<LogEntry> lines) async {
    if (!takesLogs) throw const LinkException(LinkFailure.unreachable);
    pushed.addAll(lines);
  }

  final orders = <AccountOrder>[];
  final trades = <CargoTrade>[];
  final samples = <PhoneVitals>[];

  @override
  Future<void> order(String ref, AccountOrder order) async {
    if (answer == null) throw const LinkException(LinkFailure.unreachable);
    orders.add(order);
  }

  @override
  Future<AccountView> watch(String ref, ViewCursor from) =>
      throw UnimplementedError();

  @override
  Future<void> pushTrades(String ref, List<CargoTrade> trades) async =>
      this.trades.addAll(trades);

  @override
  Future<void> pushVitals(List<PhoneVitals> samples) async =>
      this.samples.addAll(samples);

  @override
  Future<bool> installIcons() async => true;

  @override
  Future<LogPage> older(String ref, LogCursor? before) =>
      throw UnimplementedError();

  @override
  Future<LogPage> newer(String ref, LogCursor after) =>
      throw UnimplementedError();
}

class _Store implements GuardStore {
  GuardConfig saved = const GuardConfig(enabled: true, send: true);
  GuardMemo kept = const GuardMemo();

  @override
  Future<GuardConfig> config() async => saved;

  @override
  Future<GuardMemo> memo() async => kept;

  @override
  Future<void> saveMemo(GuardMemo memo) async => kept = memo;

  @override
  Future<Map<String, int>> accounts() async => {ref: user};

  Map<String, Map<String, Object?>> edits = {};
  List<PhoneVitals> book = [];

  @override
  Future<Map<String, Map<String, Object?>>> pending() async => edits;

  @override
  Future<void> savePending(Map<String, Map<String, Object?>> edits) async =>
      this.edits = edits;

  @override
  Future<List<PhoneVitals>> vitals() async => book;

  @override
  Future<void> saveVitals(List<PhoneVitals> book) async => this.book = book;

  @override
  Future<Pairing?> pairing() async => null;

  @override
  Future<void> saveConfig(GuardConfig config) async => saved = config;

  @override
  Future<void> savePairing(Pairing? pairing) async {}
}

class _Logs implements LogStore {
  final lines = <LogEntry>[];

  @override
  Future<void> append(int userId, LogEntry entry) async => lines.add(entry);

  @override
  Future<List<LogEntry>> read(int userId, DateTime day) async => [...lines];

  @override
  Future<DateTime?> dayBefore(int userId, DateTime day) async => null;

  @override
  Future<void> prune(int userId, DateTime before) async => lines.clear();

  @override
  Future<void> merge(int userId, List<LogEntry> lines) async {}
}

class _Ledger implements LedgerStore {
  var trades = <CargoTrade>[];

  @override
  Future<void> addCargo(int userId, CargoTrade trade) async =>
      trades.add(trade);

  @override
  Future<List<CargoTrade>> cargo(int userId) async => [...trades];

  @override
  Future<void> clearCargo(int userId) async => trades = [];
}

class _Post implements GuardPost {
  final orders = <AccountOrder>[];
  var works = false;

  @override
  var busy = false;

  @override
  void setMode({required bool send, required bool work}) => works = work;

  @override
  Future<void> obey(AccountOrder order) async => orders.add(order);

  @override
  String? get orderNote => null;

  @override
  AccountSettings get settings => const AccountSettings();

  final _Logs logs;
  final DateTime Function() now;
  var starts = 0;
  var closed = false;

  _Post(this.logs, this.now);

  @override
  SessionStatus status = const SessionStopped();

  @override
  void start() {
    starts++;
    status = SessionInGame(since: now());
  }

  @override
  void note(LogLevel level, String text) =>
      logs.lines.add(LogEntry(now(), level, text));

  @override
  Future<void> close() async => closed = true;
}

void main() {
  late DateTime now;
  late _Windows windows;
  late _Store store;
  late _Logs logs;
  late List<_Post> posts;
  late List<String> alarms;
  late GuardShift shift;
  late _Ledger ledger;
  late List<Map<String, Object?>> edited;
  PhoneVitals? vitals;

  LinkReport report(WindowsState state, {DateTime? since}) => LinkReport(
    at: now,
    kitHash: 'kit',
    tablesHash: 'tables',
    addresses: const [],
    accounts: [
      AccountReport(
        ref: ref,
        name: 'Lord',
        state: state,
        since: since ?? now,
        yields: const Duration(minutes: 10),
      ),
    ],
  );

  GuardShift open() => GuardShift(
    link: windows,
    store: store,
    logs: logs,
    post: (id) async {
      expect(id, user);
      final post = _Post(logs, () => now);
      posts.add(post);
      return post;
    },
    show: (_) {},
    alarm: alarms.add,
    ledger: ledger,
    vitals: () async => vitals,
    edit: (_, changes) async => edited.add(changes),
    now: () => now,
  );

  Future<void> minutes(int count) async {
    for (var i = 0; i < count; i++) {
      now = now.add(const Duration(minutes: 1));
      await shift.beat();
    }
  }

  setUp(() {
    now = DateTime(2030, 1, 2, 12);
    windows = _Windows()..answer = report(WindowsState.inGame);
    store = _Store();
    logs = _Logs();
    posts = [];
    alarms = [];
    ledger = _Ledger();
    edited = [];
    vitals = null;
    shift = open();
  });

  test('gone, guarded, back, and the log goes home', () async {
    await minutes(5);
    expect(posts, isEmpty);

    windows.answer = null;
    await minutes(2);
    expect(posts, isEmpty);
    await minutes(1);
    expect(posts.single.starts, 1);
    expect(alarms.single, contains('laptop im 3 phút'));
    await minutes(10);
    expect(posts, hasLength(1), reason: 'one shift, not one a minute');
    expect(windows.pushed, isEmpty);

    windows.answer = report(WindowsState.inGame);
    windows.takesLogs = false;
    await minutes(1);
    expect(posts.single.closed, isTrue);
    expect(logs.lines, isNotEmpty, reason: 'kept until the laptop has them');
    windows.takesLogs = true;
    await minutes(1);
    expect(windows.pushed.first.text, startsWith('Điện thoại: Bắt đầu canh'));
    expect(logs.lines, isEmpty);
  });

  test('minutes without network on the phone do not count', () async {
    await minutes(1);
    windows
      ..answer = null
      ..phoneOnline = false;
    await minutes(10);
    windows.phoneOnline = true;
    await minutes(2);
    expect(posts, isEmpty);
    await minutes(1);
    expect(posts, hasLength(1));
  });

  test('switch off, or no kit yet: the phone only watches', () async {
    store.saved = const GuardConfig();
    await minutes(1);
    windows.answer = null;
    await minutes(5);
    expect(posts, isEmpty);

    store = _Store();
    windows
      ..answer = report(WindowsState.inGame)
      ..home = false;
    shift = open();
    await minutes(1);
    expect(windows.told?.ready, isFalse);
    windows.answer = null;
    await minutes(5);
    expect(posts, isEmpty);
    expect(alarms.single, contains('CHƯA CANH ĐƯỢC'));

    windows
      ..answer = report(WindowsState.inGame)
      ..home = true;
    await minutes(2);
    expect(windows.told?.ready, isTrue);
  });

  test(
    'someone logs in elsewhere: off for the minutes set, then back',
    () async {
      await minutes(1);
      windows.answer = null;
      await minutes(3);
      posts.single.status = SessionWaiting(
        const SessionEnded(SessionEndReason.kickedElsewhere),
        retryAt: now.add(const Duration(days: 1)),
        attempt: 1,
      );
      await minutes(1);
      expect(posts.single.closed, isTrue);
      await minutes(9);
      expect(posts, hasLength(1));
      await minutes(1);
      expect(posts, hasLength(2));
    },
  );

  test('kicked by the laptop itself: ready again at once', () async {
    await minutes(1);
    windows.answer = null;
    await minutes(3);
    posts.single.status = const SessionEnded(SessionEndReason.kickedElsewhere);
    windows.answer = report(WindowsState.inGame);
    await minutes(1);
    expect(posts.single.closed, isTrue);
    windows.answer = null;
    await minutes(3);
    expect(posts, hasLength(2));
  });

  test('a dead token rests instead of knocking each minute', () async {
    await minutes(1);
    windows.answer = null;
    await minutes(3);
    posts.single.status = const SessionEnded(SessionEndReason.loginRejected);
    await minutes(10);
    expect(posts, hasLength(1));
    expect(alarms.last, contains('thôi canh'));
  });

  test('a long pause of the session is cut short', () async {
    await minutes(1);
    windows.answer = null;
    await minutes(3);
    posts.single.status = SessionWaiting(
      const SessionEnded(SessionEndReason.cannotConnect),
      retryAt: now.add(const Duration(minutes: 9)),
      attempt: 6,
    );
    await minutes(1);
    expect(posts.single.starts, 2);
  });

  test('killed in the middle: the next run goes on from the memo', () async {
    await minutes(1);
    windows.answer = null;
    await minutes(3);
    shift = open();
    await minutes(1);
    expect(posts, hasLength(2));
  });

  test('the longest silence of the service itself is kept', () async {
    await minutes(3);
    now = now.add(const Duration(minutes: 40));
    final from = store.kept.beatAt;
    shift = open();
    await minutes(3);
    expect(store.kept.longestGap, const Duration(minutes: 41));
    expect(store.kept.gapFrom, from);
    await shift.close();
    expect(store.kept.longestGap, Duration.zero);
    expect(store.kept.kitHash, 'kit');
  });

  test('a shield by hand: the phone goes in at once, then lets go', () async {
    windows.answer = report(WindowsState.idle);
    await minutes(1);
    expect(posts, isEmpty);
    expect(await shift.obey(ref, const ShieldOrder(1052)), isTrue);
    await pumpEventQueue();
    expect(posts.single.starts, 1);
    expect(posts.single.orders, [const ShieldOrder(1052)]);
    expect(store.kept.duty, contains(ref));

    windows.answer = null;
    await minutes(3);
    expect(posts.single.closed, isFalse, reason: 'held for the order');
    posts.single.busy = true;
    await minutes(5);
    expect(posts.single.closed, isFalse, reason: 'the order is not done');
    posts.single.busy = false;
    await minutes(1);
    expect(posts.single.closed, isTrue);
  });

  test('the laptop just died: a shield does not wait for a knock', () async {
    await minutes(1);
    expect(await shift.obey(ref, const StartOrder()), isFalse);
    await pumpEventQueue();
    expect(posts, isEmpty);
    expect(await shift.obey(ref, const ShieldOrder(1052)), isTrue);
    await pumpEventQueue();
    expect(posts.single.starts, 1);
  });

  test('Stop by hand: off for the minutes set', () async {
    await minutes(1);
    windows.answer = null;
    await minutes(3);
    expect(await shift.obey(ref, const StopOrder()), isTrue);
    await pumpEventQueue();
    expect(posts.single.closed, isTrue);
    await minutes(9);
    expect(posts, hasLength(1));
    await minutes(1);
    expect(posts, hasLength(2));
  });

  test('edits made while the laptop is gone reach it first', () async {
    await minutes(1);
    windows.answer = null;
    await minutes(1);
    await shift.obey(ref, const SettingsOrder({'a': 1, 'b': 1}));
    await shift.obey(ref, const SettingsOrder({'b': 2}));
    expect(edited, hasLength(2), reason: 'the phone uses them at once');
    await minutes(3);
    await shift.obey(ref, const SettingsOrder({'c': 3}));
    expect(posts.single.orders, [
      const SettingsOrder({'c': 3}),
    ]);
    windows.answer = report(WindowsState.inGame);
    await minutes(1);
    expect(windows.orders, [
      const SettingsOrder({'a': 1, 'b': 2, 'c': 3}),
    ]);
    expect(store.edits, isEmpty);
  });

  test('daily work: only switched on, and only after half an hour', () async {
    await minutes(1);
    windows.answer = null;
    await minutes(40);
    expect(posts.single.works, isFalse);
    store.saved = store.saved.copyWith(work: true);
    await minutes(1);
    expect(posts.single.works, isTrue);

    windows.answer = report(WindowsState.inGame);
    await minutes(1);
    windows.answer = null;
    await minutes(28);
    expect(posts.last.works, isFalse);
    await minutes(2);
    expect(posts.last.works, isTrue);
  });

  test('trades and samples go home once', () async {
    PhoneVitals sample({bool charging = false}) => PhoneVitals(
      at: now,
      battery: 80,
      charging: charging,
      net: PhoneNet.wifi,
    );
    ledger.trades = [
      CargoTrade(
        now,
        const CargoOffer(
          item: 1,
          count: 2,
          pay: ResourceKind.food,
          payAmount: 3,
          stars: 1,
        ),
      ),
    ];
    vitals = sample();
    await minutes(1);
    expect(windows.trades, hasLength(1));
    expect(windows.samples, hasLength(1));
    expect(windows.told?.vitals?.battery, 80);
    vitals = sample();
    await minutes(1);
    expect(windows.samples, hasLength(1), reason: 'the same, too soon');
    vitals = sample(charging: true);
    await minutes(1);
    expect(windows.samples, hasLength(2));
    expect(windows.trades, hasLength(1));
  });

  test('laptop states: tries keep the cause and its time', () async {
    final statuses = StreamController<SessionStatus>(sync: true);
    final states = WindowsStates(
      statuses: statuses.stream,
      current: const SessionStopped(),
      now: () => now,
    );
    AccountReport read() => states.report(ref, 'Lord', yields: Duration.zero);
    expect(read().state, WindowsState.idle);
    statuses.add(SessionInGame(since: now));
    expect(read().state, WindowsState.inGame);
    now = now.add(const Duration(minutes: 5));
    final lost = now;
    const ended = SessionEnded(SessionEndReason.serverClosed);
    statuses.add(ended);
    now = now.add(const Duration(minutes: 2));
    statuses
      ..add(SessionWaiting(ended, retryAt: now, attempt: 1))
      ..add(const SessionConnecting(LoginStep.loginServer));
    expect(read().state, WindowsState.away);
    expect(read().since, lost);
    final restart = now.add(const Duration(hours: 1));
    statuses.add(SessionStopped(restartAt: restart));
    expect(read().state, WindowsState.stopped);
    expect(read().restartAt, restart);
    await states.close();
  });
}
