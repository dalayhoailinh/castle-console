import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/repositories/game_requests.dart';
import 'package:app/features/account_state/presentation/account_state_texts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('newest first, at most 10', () {
    expect(GameRequests.newest([3, 9, 1, 12]), [12, 9, 3, 1]);
    expect(GameRequests.newest(List.generate(30, (i) => i)), hasLength(10));
  });

  test('notice kind names drop the enum prefix', () {
    const tables = GameTables(
      noticeKinds: {2: 'ENotice_JoinAlliance', 3: 'Enotice_ApplyAlliance'},
    );
    expect(AccountStateTexts.notice(tables, 2), 'JoinAlliance');
    expect(AccountStateTexts.notice(tables, 3), 'ApplyAlliance');
    expect(AccountStateTexts.notice(tables, 9), 'Loại 9');
  });
}
