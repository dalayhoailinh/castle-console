import '../../account_state/domain/repositories/game_requests.dart';
import 'entities/account_order.dart';

abstract final class AskGame {
  static bool run(GameRequests game, AskOrder order) {
    final ids = order.ids;
    return switch (order.kind) {
      AskKind.mapZones => ids.isNotEmpty && game.mapZones(ids),
      AskKind.leaveMap => game.leaveMap(),
      AskKind.guildMembers => game.guildMembers(),
      AskKind.helpOthers => ids.isNotEmpty && game.helpOthers(ids),
      AskKind.loadGifts => game.loadGifts(),
      AskKind.openGift => ids.length == 1 && game.openGift(ids.single),
      AskKind.openAllGifts => game.openAllGifts(),
      AskKind.deleteOpenedGifts => game.deleteOpenedGifts(),
      AskKind.deleteBoughtGift =>
        ids.length == 1 && game.deleteBoughtGift(ids.single),
      AskKind.readMails => ids.isNotEmpty && game.readMails(ids),
      AskKind.readReports => ids.isNotEmpty && game.readReports(ids),
    };
  }
}

class RemoteRequests implements GameRequests {
  final bool Function(AskOrder order) ask;

  const RemoteRequests(this.ask);

  @override
  bool mapZones(List<int> zones) => ask(AskOrder(AskKind.mapZones, zones));

  @override
  bool leaveMap() => ask(const AskOrder(AskKind.leaveMap));

  @override
  bool guildMembers() => ask(const AskOrder(AskKind.guildMembers));

  @override
  bool helpOthers(List<int> serials) =>
      ask(AskOrder(AskKind.helpOthers, serials));

  @override
  bool loadGifts() => ask(const AskOrder(AskKind.loadGifts));

  @override
  bool openGift(int serial) => ask(AskOrder(AskKind.openGift, [serial]));

  @override
  bool openAllGifts() => ask(const AskOrder(AskKind.openAllGifts));

  @override
  bool deleteOpenedGifts() => ask(const AskOrder(AskKind.deleteOpenedGifts));

  @override
  bool deleteBoughtGift(int serial) =>
      ask(AskOrder(AskKind.deleteBoughtGift, [serial]));

  @override
  bool readMails(List<int> ids) => ask(AskOrder(AskKind.readMails, ids));

  @override
  bool readReports(List<int> ids) => ask(AskOrder(AskKind.readReports, ids));
}
