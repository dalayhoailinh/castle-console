import 'package:equatable/equatable.dart';

import '../../../session/domain/entities/session_status.dart';
import '../../../settings/domain/entities/account_settings.dart';
import 'seen_news.dart';

class ViewCursor extends Equatable {
  final String? login;
  final int news;
  final int? map;
  final String? settings;

  const ViewCursor({this.login, this.news = 0, this.map, this.settings});

  ViewCursor withMap() =>
      ViewCursor(login: login, news: news, map: 0, settings: settings);

  @override
  List<Object?> get props => [login, news, map, settings];
}

class AccountView extends Equatable {
  final ViewCursor next;
  final SessionStatus status;
  final List<SeenNews> news;
  final AccountSettings? settings;
  final String? note;
  final bool askAgainNow;
  final bool fromPhone;

  const AccountView({
    required this.next,
    required this.status,
    this.news = const [],
    this.settings,
    this.note,
    this.askAgainNow = false,
    this.fromPhone = false,
  });

  AccountView get byPhone => AccountView(
    next: next,
    status: status,
    news: news,
    settings: settings,
    note: note,
    askAgainNow: askAgainNow,
    fromPhone: true,
  );

  @override
  List<Object?> get props => [
    next,
    status,
    news,
    settings,
    note,
    askAgainNow,
    fromPhone,
  ];
}
