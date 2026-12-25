import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/presentation/account_state_texts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const tables = GameTables(
    researchNames: {167: 'Thu Hoạch Lương X'},
    researchKinds: {167: 1},
    researchMaxLevels: {167: 10},
    researchKindNames: {1: 'Kinh tế'},
    talentNames: {2: 'Sản Xuất Đá I'},
    talentMaxLevels: {2: 15},
    heroNames: {18: 'Anh hùng A'},
  );

  test('texts: names from the tables, ids when missing, level with max', () {
    expect(AccountStateTexts.research(tables, 167), 'Thu Hoạch Lương X');
    expect(AccountStateTexts.research(tables, 9), 'Nghiên cứu 9');
    expect(AccountStateTexts.researchGroup(tables, 1), 'Kinh tế');
    expect(AccountStateTexts.talent(tables, 2), 'Sản Xuất Đá I');
    expect(AccountStateTexts.hero(tables, 18), 'Anh hùng A');
    expect(AccountStateTexts.hero(tables, 1), 'Anh hùng 1');
    expect(AccountStateTexts.levelOf(5, 10), '5 / 10');
    expect(AccountStateTexts.levelOf(5, null), '5');
  });
}
