part of 'account_change.dart';

final class GuildIdLoaded extends SocialChange {
  final int id;
  final int? coins;

  const GuildIdLoaded({required this.id, this.coins});
}

final class GuildMainLoaded extends SocialChange {
  final GuildMain guild;

  const GuildMainLoaded(this.guild);
}

final class GuildMembersLoaded extends SocialChange {
  final List<GuildMember> members;

  const GuildMembersLoaded(this.members);
}

final class GuildHelpsLoaded extends SocialChange {
  final List<HelpRequest> helps;

  const GuildHelpsLoaded(this.helps);
}

final class GuildHelpAdded extends SocialChange {
  final HelpRequest help;

  const GuildHelpAdded(this.help);
}

final class GuildHelped extends SocialChange {
  final List<int> serials;
  final int coinsToday;
  final int coins;

  const GuildHelped({
    required this.serials,
    required this.coinsToday,
    required this.coins,
  });
}

final class GuildHelpProgress extends SocialChange {
  final int serial;
  final int helped;

  const GuildHelpProgress(this.serial, this.helped);
}

final class GuildHelpGone extends SocialChange {
  final int serial;

  const GuildHelpGone(this.serial);
}

final class GuildGiftsLoaded extends SocialChange {
  final List<GuildGift> gifts;
  final bool firstPage;

  const GuildGiftsLoaded(this.gifts, {required this.firstPage});
}

final class GuildGiftAdded extends SocialChange {
  final GuildGift gift;
  final int dropSerial;

  const GuildGiftAdded(this.gift, {required this.dropSerial});
}

final class GuildGiftsDeleted extends SocialChange {
  final List<int> serials;

  const GuildGiftsDeleted(this.serials);
}

final class GuildGiftsOpened extends SocialChange {
  final List<GuildGift> gifts;
  final int gems;
  final int coins;
  final Map<int, int> items;

  const GuildGiftsOpened(
    this.gifts, {
    required this.gems,
    required this.coins,
    this.items = const {},
  });
}

final class CryptLoaded extends SocialChange {
  final Crypt crypt;

  const CryptLoaded(this.crypt);
}

final class CryptStarted extends SocialChange {
  final Crypt crypt;
  final int gems;

  const CryptStarted(this.crypt, {required this.gems});
}

final class CryptCollected extends SocialChange {
  final int gems;

  const CryptCollected({required this.gems});
}

final class ShieldLogLoaded extends SocialChange {
  final List<ShieldLogEntry> entries;
  final Buff? running; // newest row as a shield buff; null = none

  const ShieldLogLoaded(this.entries, {this.running});
}

final class CastleAttacked extends SocialChange {
  final SoldierGrid castle;
  final SoldierGrid injured;
  final Map<ResourceKind, int> stocks;
  final Resource food;

  const CastleAttacked({
    required this.castle,
    required this.injured,
    required this.stocks,
    required this.food,
  });
}

final class EnergyHunted extends SocialChange {
  final int points;
  final DateTime at;
  final March? march;
  final List<int> heroes;

  const EnergyHunted(
    this.points,
    this.at, {
    this.march,
    this.heroes = const [],
  });
}

final class MoonstoneLoaded extends SocialChange {
  final int stock;
  final int perHour;
  final int gear;

  const MoonstoneLoaded({
    required this.stock,
    required this.perHour,
    required this.gear,
  });
}

final class ManaLoaded extends SocialChange {
  final int stock;
  final int perHour;
  final int core;
  final int steel;

  const ManaLoaded({
    required this.stock,
    required this.perHour,
    required this.core,
    required this.steel,
  });
}

final class NoticeReceived extends SocialChange {
  final NoticeSummary notice;
  final Map<int, int> items;

  const NoticeReceived(this.notice, {this.items = const {}});
}

final class MapTilesReceived extends SocialChange {
  final List<MapTile> tiles;
  final List<MapTile> updates;
  final List<int> wholeZones;
  final List<MapLine> lines;
  final List<int> linesGone;
  final List<(int, int, double)> health; // monster zone, point, percent
  final List<(int, int)> deletedPoints;
  final bool endsReply;
  final bool stoppedAtUnknownRecord;

  const MapTilesReceived({
    required this.tiles,
    required this.updates,
    this.wholeZones = const [],
    this.lines = const [],
    this.linesGone = const [],
    this.health = const [],
    this.deletedPoints = const [],
    this.endsReply = false,
    this.stoppedAtUnknownRecord = false,
  });
}
