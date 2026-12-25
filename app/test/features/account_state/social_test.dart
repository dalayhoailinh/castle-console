import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/social.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the state keeps each part apart', () {
    var state = const AccountState();
    state = state.apply(const GuildIdLoaded(id: 5, coins: 10));
    state = state.apply(const MailMetaLoaded([MailMeta(id: 1, isRead: false)]));
    expect(state.social.guildId, 5);
    expect(state.social.guildCoins, 10);
    expect(state.social.mails, hasLength(1));
    expect(state.social.notices, isNull);
  });
}
