part of 'autopilot.dart';

class _ShieldOrder {
  final int item;
  final DateTime at;
  DateTime? boughtAt;
  DateTime? usedAt;
  int owned = 0;

  _ShieldOrder(this.item, this.at);
}

extension ShieldOrders on Autopilot {
  static const wait = Duration(minutes: 3);
  static const reply = Duration(seconds: 10);

  bool get hasOrder => _order != null;

  void orderShield(int item) {
    if (_order != null) return;
    _order = _ShieldOrder(item, _now());
    orderNote = 'Đang chờ bật ${_name(item)}';
  }

  String _name(int item) => tables.itemNames[item] ?? 'khiên #$item';

  bool _serveOrder(DateTime now) {
    final order = _order;
    if (order == null) return false;
    final name = _name(order.item);
    if (_orderTaken(order)) {
      final minutes = ProtectionPlanner.protectionMinutes(
        tables,
        order.item,
        AutoPlanner.effectShield,
      );
      final end = now.add(Duration(minutes: minutes ?? 0));
      _endOrder(LogLevel.info, 'Đã bật $name, hết lúc ${shortDateTime(end)}');
      return true;
    }
    if (now.difference(order.at) > wait) {
      _endOrder(LogLevel.warning, 'Không bật được $name: chưa vào được game');
      return false;
    }
    final ready = _readyAt;
    final inGame = status() is SessionInGame;
    if (!inGame || ready == null || now.isBefore(ready)) return false;
    if (inStageFight()) {
      orderNote = 'Chờ đánh xong trận ải rồi bật $name';
      return false;
    }
    final bag = numbers().bag;
    if (bag == null) return false;
    if (order.usedAt case final at?) {
      if (now.difference(at) > reply) {
        _endOrder(LogLevel.warning, 'Đã gửi $name nhưng server chưa nhận');
      }
      return true;
    }
    if ((bag[order.item] ?? 0) > 0) {
      order.owned = bag[order.item]!;
      _orderSend(UseItemAction(order.item, 1), 'bật $name');
      order.usedAt = now;
      _noteUsed(order.item, now);
      return true;
    }
    if (order.boughtAt case final at?) {
      if (now.difference(at) > reply) {
        _endOrder(LogLevel.warning, 'Đã mua $name nhưng chưa thấy trong túi');
      }
      return true;
    }
    final buy = ItemPlanner.gemOffer(tables, order.item);
    final gems = numbers().gems;
    if (buy == null) {
      _endOrder(LogLevel.warning, 'Túi hết $name, cửa hàng không bán');
    } else if (gems == null || gems < buy.price) {
      _endOrder(
        LogLevel.warning,
        'Túi hết $name, không đủ Ngọc: cần ${thousands(buy.price)}, '
        'có ${thousands(gems)}',
      );
    } else {
      order.boughtAt = now;
      _orderSend(buy, 'mua $name bằng ${thousands(buy.price)} Ngọc');
    }
    return true;
  }

  void _orderSend(AutoAction action, String text) {
    orderNote = 'Đang $text';
    log(LogLevel.info, 'Bạn bấm: $text');
    sender.send(action);
  }

  bool _orderTaken(_ShieldOrder order) {
    final since = order.at.subtract(AutoPlanner.logLag);
    final state = numbers();
    final logged =
        state.shieldLog?.any(
          (e) => e.itemId == order.item && !e.begin.isBefore(since),
        ) ??
        false;
    final spent =
        order.usedAt != null && (state.bag?[order.item] ?? 0) < order.owned;
    return logged || spent;
  }

  void _endOrder(LogLevel level, String text) {
    _order = null;
    orderNote = text;
    log(level, text);
  }

  bool _orderAnswered(ActionAnswer answer) {
    final order = _order;
    final ours = switch (answer.action) {
      UseItemAction(:final itemId) =>
        order?.usedAt != null && itemId == order?.item,
      BuyItemAction(:final item) =>
        order?.boughtAt != null && item == order?.item,
      _ => false,
    };
    if (!ours) return false;
    if (answer.taken) return true;
    _shieldSent = null;
    _ownShield = null;
    _endOrder(
      LogLevel.warning,
      'Server từ chối ${_name(order!.item)}: '
      '${RefusalTexts.of(answer.reply, answer.code)}',
    );
    return true;
  }
}
