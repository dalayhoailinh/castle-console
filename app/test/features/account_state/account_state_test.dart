import 'dart:io';

import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const tables = GameTables(
    vipPoints: {1: 10, 12: 350000, 13: 730000, 14: 1500000, 15: 1500000},
    itemNames: {1053: 'Khiên (3 ngày)', 1147: 'Chống Do thám (4 giờ)'},
    shieldEffects: {1053: 1, 1147: 2},
  );

  group('tables', () {
    test('VIP: highest level reached, 0 below level 1, null with no table', () {
      expect(tables.vipLevel(5), 0);
      expect(tables.vipLevel(730000), 13);
      expect(tables.vipLevel(2000000), 15);
      expect(const GameTables().vipLevel(5), isNull);
    });

    test('loads data/*.tsv; a missing folder gives empty tables', () async {
      final folder = await Directory.systemTemp.createTemp('tables');
      addTearDown(() => folder.delete(recursive: true));
      File('${folder.path}/vip_levels.tsv')
          .writeAsStringSync('level\tpoints\n1\t10\n12\t350000\n');
      File('${folder.path}/item_effects.tsv').writeAsStringSync(
        'item_id\tkind\teffect\tvalue\n1043\t13\t1\t100\n1147\t14\t2\t240\n',
      );
      File('${folder.path}/soldiers.tsv').writeAsStringSync(
        'key\tkind\tsoldier_kind\ttier\tname\tupkeep\tload\n'
        '1\t0\t0\t1\tLính bộ\t1\t7\n17\t1\t4\t1\tCọc nhọn\t0\t0\n',
      );

      final loaded = await GameTables.load(folder);
      expect(loaded.vipPoints, {1: 10, 12: 350000});
      expect(loaded.shieldEffects, {1147: 2});
      expect(loaded.itemNames, isEmpty);
      expect(loaded.soldierBaseLoads, {(0, 1): 7});

      final none = await GameTables.load(Directory('${folder.path}/none'));
      expect(none.vipPoints, isEmpty);
    });

    test(
      'icons and familiar skill texts; images found under the icon folder',
      () async {
        final folder = await Directory.systemTemp.createTemp('tables');
        addTearDown(() => folder.delete(recursive: true));
        File('${folder.path}/icons.tsv').writeAsStringSync(
          'kind\tid\ticon\nfamiliar\t1\tp02010\npetskill\t68\ts00424\n',
        );
        File('${folder.path}/familiar_skill_texts.tsv').writeAsStringSync(
          'skill\tlevel\ttext\n68\t1\tNhận 1,000,000～2,000,000 Vàng.\n',
        );
        final loaded = await GameTables.load(
          folder,
          icons: Directory('${folder.path}/icons'),
        );
        expect(loaded.icons[('familiar', 1)], 'p02010');
        expect(loaded.icons[('petskill', 68)], 's00424');
        expect(
          loaded.familiarSkillTexts[(68, 1)],
          'Nhận 1,000,000～2,000,000 Vàng.',
        );
        expect(loaded.iconDir, endsWith('icons'));
        expect(const GameTables().iconDir, isNull);
      },
    );
  });

  test('state: changes add up; a buff ending removes only that buff', () {
    final shield = Buff(
      buffId: 2,
      itemId: 1053,
      kind: BuffKind.shield,
      endsAt: DateTime(2026, 12, 2),
    );
    final other = Buff(
      buffId: 27,
      itemId: 0,
      kind: BuffKind.other,
      endsAt: DateTime(2026, 12, 2),
    );
    final state = const AccountState()
        .apply(const RoleLoaded(gems: 10, stamina: 5, power: 100))
        .apply(const GemsChanged(7))
        .apply(BuffsLoaded([shield, other]))
        .apply(const BuffEnded(27));

    expect(state.gems, 7);
    expect(state.power, 100);
    expect(state.stamina, 5);
    expect(state.buffs, [shield]);
  });
}
