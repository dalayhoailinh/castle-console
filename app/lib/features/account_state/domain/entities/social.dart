import 'package:equatable/equatable.dart';

class MailMeta extends Equatable {
  final int id;
  final bool isRead;

  const MailMeta({required this.id, required this.isRead});

  @override
  List<Object?> get props => [id, isRead];
}

class MailSummary extends Equatable {
  final int id;
  final DateTime at;
  final String sender;
  final String title;
  final String content;

  const MailSummary({
    required this.id,
    required this.at,
    required this.sender,
    required this.title,
    this.content = '',
  });

  @override
  List<Object?> get props => [id, at, sender, title, content];
}

class NoticeSummary extends Equatable {
  final int id;
  final DateTime at;
  final int kind;
  final bool isRead;

  const NoticeSummary({
    required this.id,
    required this.at,
    required this.kind,
    required this.isRead,
  });

  @override
  List<Object?> get props => [id, at, kind, isRead];
}

class GuildMain extends Equatable {
  final String name;
  final String tag;
  final String leader;
  final int power;
  final int memberCount;

  const GuildMain({
    required this.name,
    required this.tag,
    required this.leader,
    required this.power,
    required this.memberCount,
  });

  @override
  List<Object?> get props => [name, tag, leader, power, memberCount];
}

class GuildMember extends Equatable {
  final String name;
  final int rank; // 1..5, 5 = leader
  final int power;
  final int kills;

  const GuildMember({
    required this.name,
    required this.rank,
    required this.power,
    required this.kills,
  });

  @override
  List<Object?> get props => [name, rank, power, kills];
}

class HelpRequest extends Equatable {
  static const maxPerRequest = 30; // the game splits a longer list

  final int serial;
  final String player;
  final int kind;
  final int eventId;
  final int level;
  final int helped;
  final int helpMax;

  const HelpRequest({
    required this.serial,
    required this.player,
    required this.kind,
    required this.eventId,
    required this.level,
    required this.helped,
    required this.helpMax,
  });

  HelpRequest withHelped(int value) => HelpRequest(
    serial: serial,
    player: player,
    kind: kind,
    eventId: eventId,
    level: level,
    helped: value,
    helpMax: helpMax,
  );

  @override
  List<Object?> get props => [
    serial,
    player,
    kind,
    eventId,
    level,
    helped,
    helpMax,
  ];
}

class GuildGift extends Equatable {
  static const unopened = 0;
  static const opened = 1;
  static const openAllFromVip = 12; // the game shows "open all" above VIP 11

  final int serial;
  final int status;
  final DateTime receivedAt;
  final int boxId;
  final int itemId;
  final int count;
  final String sender;

  const GuildGift({
    required this.serial,
    required this.status,
    required this.receivedAt,
    required this.boxId,
    required this.itemId,
    required this.count,
    required this.sender,
  });

  bool get isUnopened => status == unopened;

  @override
  List<Object?> get props => [
    serial,
    status,
    receivedAt,
    boxId,
    itemId,
    count,
    sender,
  ];
}

class Crypt extends Equatable {
  static const minimum = 10000;
  static const maximum = 65535; // one deposit
  static const thirtyDays = 3;
  static const _days = {1: 7, 2: 14, 3: 30};

  final int gems;
  final DateTime? depositedAt;
  final int kind;

  const Crypt({
    required this.gems,
    required this.depositedAt,
    required this.kind,
  });

  bool get isEmpty => gems == 0 || depositedAt == null;

  DateTime? get endsAt => switch ((depositedAt, _days[kind])) {
    (final at?, final days?) => at.add(Duration(days: days)),
    _ => null,
  };

  @override
  List<Object?> get props => [gems, depositedAt, kind];
}

class SocialState extends Equatable {
  static const announcementsKept = 5;

  final List<MailMeta>? mails;
  final List<MailMeta>? notices;
  final List<MailSummary> received;
  final List<NoticeSummary> noticesReceived;
  final List<String> announcements;
  final int? guildId;
  final int? guildCoins;
  final GuildMain? guild;
  final List<GuildMember>? members;
  final List<HelpRequest>? helps;
  final int? helpCoinsToday;
  final bool helpBarFull;
  final List<GuildGift>? gifts;
  final Crypt? crypt;

  const SocialState({
    this.mails,
    this.notices,
    this.received = const [],
    this.noticesReceived = const [],
    this.announcements = const [],
    this.guildId,
    this.guildCoins,
    this.guild,
    this.members,
    this.helps,
    this.helpCoinsToday,
    this.helpBarFull = false,
    this.gifts,
    this.crypt,
  });

  SocialState copyWith({
    List<MailMeta>? mails,
    List<MailMeta>? notices,
    List<MailSummary>? received,
    List<NoticeSummary>? noticesReceived,
    List<String>? announcements,
    int? guildId,
    int? guildCoins,
    GuildMain? guild,
    List<GuildMember>? members,
    List<HelpRequest>? helps,
    int? helpCoinsToday,
    bool? helpBarFull,
    List<GuildGift>? gifts,
    Crypt? crypt,
  }) => SocialState(
    mails: mails ?? this.mails,
    notices: notices ?? this.notices,
    received: received ?? this.received,
    noticesReceived: noticesReceived ?? this.noticesReceived,
    announcements: announcements ?? this.announcements,
    guildId: guildId ?? this.guildId,
    guildCoins: guildCoins ?? this.guildCoins,
    guild: guild ?? this.guild,
    members: members ?? this.members,
    helps: helps ?? this.helps,
    helpCoinsToday: helpCoinsToday ?? this.helpCoinsToday,
    helpBarFull: helpBarFull ?? this.helpBarFull,
    gifts: gifts ?? this.gifts,
    crypt: crypt ?? this.crypt,
  );

  @override
  List<Object?> get props => [
    mails,
    notices,
    received,
    noticesReceived,
    announcements,
    guildId,
    guildCoins,
    guild,
    members,
    helps,
    helpCoinsToday,
    helpBarFull,
    gifts,
    crypt,
  ];
}
