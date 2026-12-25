import 'package:equatable/equatable.dart';

sealed class AccountOrder extends Equatable {
  const AccountOrder();

  @override
  List<Object?> get props => [];
}

final class StartOrder extends AccountOrder {
  const StartOrder();
}

final class StopOrder extends AccountOrder {
  const StopOrder();
}

final class StayStoppedOrder extends AccountOrder {
  const StayStoppedOrder();
}

final class ShieldOrder extends AccountOrder {
  final int item;

  const ShieldOrder(this.item);

  @override
  List<Object?> get props => [item];
}

final class SettingsOrder extends AccountOrder {
  final Map<String, Object?> changes;

  const SettingsOrder(this.changes);

  @override
  List<Object?> get props => [changes];
}

enum AskKind {
  mapZones,
  leaveMap,
  guildMembers,
  helpOthers,
  loadGifts,
  openGift,
  openAllGifts,
  deleteOpenedGifts,
  deleteBoughtGift,
  readMails,
  readReports,
}

final class AskOrder extends AccountOrder {
  final AskKind kind;
  final List<int> ids;

  const AskOrder(this.kind, [this.ids = const []]);

  @override
  List<Object?> get props => [kind, ids];
}
