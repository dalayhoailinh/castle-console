import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/research.dart';
import 'package:app/features/account_state/domain/research_upgrade.dart';
import 'package:app/features/account_state/presentation/account_state_texts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const tables = GameTables(
    buildingNames: {10: 'Học viện'},
    researchNames: {1: 'Huấn luyện', 9: 'Nền tảng'},
    researchLevels: {
      (1, 2): ResearchLevel(
        cost: LevelCost(
          seconds: 2250,
          food: 1713,
          stone: 0,
          wood: 0,
          ore: 0,
          gold: 3173,
        ),
        academyLevel: 6,
        requires: [(9, 2)],
        power: 288,
        effect: 219,
        value: 300,
      ),
    },
  );

  AccountState stateWith({
    required int academy,
    required int basics,
    required int gold,
  }) => const AccountState()
      .apply(
        ResourcesLoaded({
          ResourceKind.food: const Resource(stock: 5000, perHour: 0),
          ResourceKind.gold: Resource(stock: gold, perHour: 0),
        }),
      )
      .apply(
        BuildingsLoaded([Building(x: 0, y: 0, buildId: 10, level: academy)]),
      )
      .apply(
        ResearchLoaded(
          ResearchState(
            levels: {1: 1, 9: basics},
            runningId: 0,
            targetLevel: 0,
          ),
        ),
      );

  test('all met: ready, cost and time text', () {
    final up = ResearchUpgrade.next(
      tables,
      stateWith(academy: 6, basics: 2, gold: 3173),
      1,
    )!;
    expect(up.toLevel, 2);
    expect(up.isReady, isTrue);
    expect(AccountStateTexts.researchMissing(tables, up), 'Đủ');
    expect(
      AccountStateTexts.levelCost(up.level.cost),
      'Lương thực 1,713 · Vàng 3,173',
    );
    expect(
      AccountStateTexts.levelTime(up.toLevel, up.level.cost),
      '2 · 00:37:30',
    );
  });

  test('academy too low, research missing, gold short', () {
    final up = ResearchUpgrade.next(
      tables,
      stateWith(academy: 5, basics: 1, gold: 100),
      1,
    )!;
    expect(up.isReady, isFalse);
    expect(up.missingAcademy, 6);
    expect(up.missingResearch, [(9, 2)]);
    expect(up.missingResources, {ResourceKind.gold: 3073});
    expect(
      AccountStateTexts.researchMissing(tables, up),
      'Học viện cấp 6 · Nền tảng cấp 2 · Vàng 3,073',
    );
  });

  test(
    'no next level in the table, or the research not read yet: no answer',
    () {
      final state = stateWith(academy: 6, basics: 2, gold: 9999);
      expect(ResearchUpgrade.next(tables, state, 9), isNull);
      expect(ResearchUpgrade.next(tables, const AccountState(), 1), isNull);
    },
  );
}
