import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/presentation/account_state_texts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const tables = GameTables(soldierNames: {(1, 4): 'Siêu Pháo thủ'});

  test('soldier names from the table, kind and tier when missing', () {
    expect(AccountStateTexts.soldier(tables, 1, 4), 'Siêu Pháo thủ');
    expect(AccountStateTexts.soldier(tables, 2, 3), 'Kỵ binh bậc 3');
  });
}
