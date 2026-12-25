import 'dart:async';

import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/repositories/game_requests.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/autopilot/domain/refusals.dart';
import 'package:app/features/autopilot/domain/repositories/action_sender.dart';
import 'package:app/features/autopilot/domain/shield_choices.dart';
import 'package:app/features/autopilot/presentation/autopilot.dart';
import 'package:app/features/link/domain/ask_game.dart';
import 'package:app/features/session/domain/entities/session_status.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

const shield = 1052;
const tables = GameTables(
  itemNames: {shield: 'Khiên (24 giờ)'},
  itemEffects: {
    shield: ItemEffect(14, 1, 1440),
    1146: ItemEffect(14, 1, 240),
    1302: ItemEffect(14, 1, 10),
  },
  storeItems: [StoreItem(id: 93, item: shield, count: 1, gems: 1000, coins: 0)],
);

class _Sender implements ActionSender {
  final sent = <AutoAction>[];
  final replies = StreamController<ActionAnswer>.broadcast(sync: true);

  @override
  bool get hasWaiting => false;

  @override
  Stream<ActionAnswer> get answers => replies.stream;

  @override
  ({AutoAction action, DateTime at})? lastSent;

  @override
  bool send(AutoAction action) {
    sent.add(action);
    return true;
  }
}

void main() {
  late DateTime now;
  late _Sender sender;
  late AccountState numbers;
  late SessionStatus status;
  late StreamController<SessionStatus> statuses;
  late Autopilot autopilot;
  var busy = false;

  AccountState holding(Map<int, int> bag, {int gems = 5000}) =>
      const AccountState()
          .apply(const BuffsLoaded([]))
          .apply(BagPartLoaded(first: true, items: bag))
          .apply(GemsChanged(gems));

  void enter() {
    status = SessionInGame(since: now);
    statuses.add(status);
  }

  void seconds(int count) {
    for (var i = 0; i < count; i++) {
      now = now.add(const Duration(seconds: 1));
      autopilot.tick();
    }
  }

  setUp(() {
    now = DateTime(2030, 1, 2, 12);
    busy = false;
    sender = _Sender();
    status = const SessionStopped();
    statuses = StreamController.broadcast(sync: true);
    numbers = holding({shield: 2});
    autopilot = Autopilot(
      settings: () => const AccountSettings(),
      numbers: () => numbers,
      status: () => status,
      statuses: statuses.stream,
      sender: sender,
      requests: RemoteRequests((_) => false) as GameRequests,
      log: (_, _) {},
      tables: tables,
      clock: const Stream.empty(),
      mapReplies: const Stream.empty(),
      busy: () => busy,
      now: () => now,
    );
  });

  tearDown(() => autopilot.close());

  test('used once, done when the bag has one less', () {
    enter();
    autopilot
      ..orderShield(shield)
      ..orderShield(shield);
    seconds(12);
    expect(sender.sent, [const UseItemAction(shield, 1)]);
    numbers = holding({shield: 1});
    seconds(5);
    expect(sender.sent, hasLength(1));
    expect(autopilot.hasOrder, isFalse);
    expect(autopilot.orderNote, 'Đã bật Khiên (24 giờ), hết lúc 03/01 12:00');
  });

  test('none in the bag: one bought with gems, then used', () {
    numbers = holding({});
    enter();
    autopilot.orderShield(shield);
    seconds(12);
    expect(sender.sent.single, isA<BuyItemAction>());
    expect((sender.sent.single as BuyItemAction).price, 1000);
    numbers = holding({shield: 1}, gems: 4000);
    seconds(2);
    expect(sender.sent.last, const UseItemAction(shield, 1));
    numbers = holding({}, gems: 4000);
    seconds(60);
    expect(sender.sent, hasLength(2), reason: 'never a second one');
  });

  test('bought but never seen: no second purchase', () {
    numbers = holding({});
    enter();
    autopilot.orderShield(shield);
    seconds(60);
    expect(sender.sent, hasLength(1));
    expect(autopilot.orderNote, contains('chưa thấy trong túi'));
  });

  test('too few gems, or not for sale: nothing is sent', () {
    numbers = holding({}, gems: 999);
    enter();
    autopilot.orderShield(shield);
    seconds(12);
    expect(autopilot.orderNote, contains('cần 1,000, có 999'));
    autopilot.orderShield(1146);
    seconds(12);
    expect(autopilot.orderNote, contains('cửa hàng không bán'));
    expect(sender.sent, isEmpty);
  });

  test('waits for the game and for a fight, but not for ever', () {
    autopilot.orderShield(shield);
    seconds(30);
    enter();
    busy = true;
    seconds(20);
    expect(sender.sent, isEmpty);
    busy = false;
    seconds(2);
    expect(sender.sent, hasLength(1));

    status = const SessionStopped();
    numbers = holding({shield: 1});
    seconds(1);
    autopilot.orderShield(shield);
    seconds(200);
    expect(autopilot.hasOrder, isFalse);
    expect(sender.sent, hasLength(1));
  });

  test('a refusal ends the order with the server\'s word', () {
    enter();
    autopilot.orderShield(shield);
    seconds(10);
    sender.replies.add(
      const ActionAnswer(
        action: UseItemAction(shield, 1),
        reply: ActionReply.useItem,
        code: 99,
        cause: RefusalCause.state,
      ),
    );
    expect(autopilot.hasOrder, isFalse);
    expect(autopilot.orderNote, contains('mã 99'));
  });

  test('choices: owned or for sale, the preferred one first', () {
    final choices = ShieldChoice.of(const {1146: 3}, tables);
    expect(choices, const [
      ShieldChoice(1146, 240, 3, null),
      ShieldChoice(shield, 1440, 0, 1000),
    ]);
    expect(ShieldChoice.first(choices, shield)?.item, shield);
    expect(ShieldChoice.first(choices, 0)?.item, 1146);
    expect(ShieldChoice.of(null, tables).single.owned, isNull);
  });
}
