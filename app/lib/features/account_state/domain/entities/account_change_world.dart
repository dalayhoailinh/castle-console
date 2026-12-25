part of 'account_change.dart';

final class HeroesPartLoaded extends WorldChange {
  final bool first;
  final List<OwnedHero> heroes;

  const HeroesPartLoaded({required this.first, required this.heroes});
}

final class DefendersLoaded extends WorldChange {
  final List<int> heroIds;

  const DefendersLoaded(this.heroIds);
}

final class MarchesLoaded extends WorldChange {
  final List<March> marches;
  final int? slots;

  const MarchesLoaded(this.marches, {this.slots});
}

final class MarchStarted extends WorldChange {
  final March march;
  final SoldierGrid sent;

  const MarchStarted(this.march, {this.sent = const {}});
}

final class MarchGathering extends WorldChange {
  final int slot;
  final int kind;
  final DateTime begin;
  final DateTime endsAt;
  final int capacity;

  const MarchGathering({
    required this.slot,
    required this.kind,
    required this.begin,
    required this.endsAt,
    required this.capacity,
  });
}

final class MarchTurned extends WorldChange {
  final int slot;
  final int kind;
  final DateTime begin;
  final DateTime endsAt;

  const MarchTurned({
    required this.slot,
    required this.kind,
    required this.begin,
    required this.endsAt,
  });
}

final class MarchHome extends WorldChange {
  final int slot;
  final SoldierGrid? castle;
  final Map<ResourceKind, int> stocks;

  const MarchHome(this.slot, {this.castle, this.stocks = const {}});
}

final class PrisonersLoaded extends WorldChange {
  final Prison prison;

  const PrisonersLoaded(this.prison);
}

final class LordMoved extends WorldChange {
  final LordFate fate;

  const LordMoved(this.fate);
}

final class WatchLineAdded extends WorldChange {
  final WatchLine line;

  const WatchLineAdded(this.line);
}

final class WatchLinesLoaded extends WorldChange {
  final List<WatchLine> lines;

  const WatchLinesLoaded(this.lines);
}

final class WatchListEnded extends WorldChange {
  const WatchListEnded();
}

final class WatchLineMoved extends WorldChange {
  final int lineId;
  final DateTime arrivesAt;

  const WatchLineMoved(this.lineId, this.arrivesAt);
}

final class WatchLineRemoved extends WorldChange {
  final int lineId;

  const WatchLineRemoved(this.lineId);
}

final class ReportMetaLoaded extends WorldChange {
  final List<ReportMeta> reports;

  const ReportMetaLoaded(this.reports);
}

final class ReportReceived extends WorldChange {
  final ReportSummary report;

  const ReportReceived(this.report);
}

final class MailMetaLoaded extends WorldChange {
  final List<MailMeta> mails;

  const MailMetaLoaded(this.mails);
}

final class NoticeMetaLoaded extends WorldChange {
  final List<MailMeta> notices;

  const NoticeMetaLoaded(this.notices);
}

final class MailReceived extends WorldChange {
  final MailSummary mail;

  const MailReceived(this.mail);
}

final class RealmAccessLoaded extends WorldChange {
  final DateTime until;

  const RealmAccessLoaded(this.until);
}

final class RealmLoaded extends WorldChange {
  final RealmMonster monster;
  final List<int> team;

  const RealmLoaded(this.monster, this.team);
}

final class AnnouncementShown extends WorldChange {
  final String text;

  const AnnouncementShown(this.text);
}

final class RealmSummoned extends WorldChange {
  final int id;
  final int level;
  final int serial;

  const RealmSummoned({
    required this.id,
    required this.level,
    required this.serial,
  });
}

final class RealmMonsterHit extends WorldChange {
  final double hpPercent;
  final int serial;
  final int autoHits;

  const RealmMonsterHit(this.hpPercent, this.serial, this.autoHits);
}
