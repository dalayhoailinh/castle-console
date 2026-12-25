import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/presentation/account_state_texts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const tables = GameTables(
    buildingNames: {8: 'Lâu Đài', 2: 'Mỏ đá'},
    itemNames: {1009: 'Hộp lương thực'},
    itemKinds: {1009: 11, 1146: 12},
  );

  group('texts', () {
    test('names and groups come from the tables, ids when missing', () {
      expect(AccountStateTexts.building(tables, 8), 'Lâu Đài');
      expect(AccountStateTexts.building(tables, 99), 'Công trình 99');
      expect(AccountStateTexts.group(tables, 1009), 'Tài nguyên');
      expect(AccountStateTexts.group(tables, 1146), 'Tăng tốc');
      expect(AccountStateTexts.group(tables, 5), 'Không rõ');
      expect(AccountStateTexts.item(tables, 7), 'Đồ 7');
    });
  });
}
