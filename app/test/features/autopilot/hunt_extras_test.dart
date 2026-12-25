import 'package:app/core/tables/game_tables.dart';
import 'package:app/core/utils/coordinates.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/lord_gear.dart';
import 'package:app/features/account_state/domain/entities/social.dart';
import 'package:app/features/account_state/domain/entities/world.dart';
import 'package:app/features/autopilot/domain/auto_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/autopilot/domain/hunt_planner.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

import 'hunt_test.dart' show at, monster, readyToHunt;

const tables = GameTables(
  monsterNames: {9: 'Nhện Địa ngục'},
  energyItems: {1162: 1000, 1163: 2000, 1164: 5000},
  gearKinds: {200: (25, 1), 201: (25, 1)},
  gearEffects: {
    (201, 2): {321: 850},
  },
);

void main() {
  group('combo', () {
    test('the bonus seen on 99 of the bot\'s hits', () {
      expect(
        [for (var n = 0; n <= 10; n++) HuntPlanner.comboScale(n)],
        [0, 1400, 2450, 3550, 4700, 5900, 7150, 8450, 9800, 11200, 12650],
      );
      // 5.6 % a plain hit: 12 hits from full
      expect(HuntPlanner.hitsToKill(0.056, 100), 12);
      expect(HuntPlanner.hitsToKill(0.5, 38), 1);
      expect(HuntPlanner.hitsToKill(0.001, 100), isNull);
    });

    test('a plain hit from the latest hits that did not kill', () {
      ReportSummary r(int before, int after, int combo, {int actions = 1}) =>
          ReportSummary(
            kind: ReportKind.monster,
            id: before,
            at: at(0),
            zone: 1,
            point: 1,
            monsterId: 9,
            monsterLevel: 1,
            healthBefore: before,
            healthAfter: after,
            healthMax: 1000,
            comboHits: combo,
            comboScale: HuntPlanner.comboScale(combo),
            actions: actions,
          );
      final share = HuntPlanner.hitShare(
        [
          r(1000, 900, 0),
          r(900, 786, 1),
          r(786, 0, 2),
          r(500, 300, 0, actions: 2),
        ],
        9,
        1,
      );
      expect(share, closeTo(0.1, 0.001));
      expect(HuntPlanner.hitShare(const [], 9, 1), isNull);
    });
  });

  group('planner', () {
    final spider = monster(4, 0);
    final hunt = const AccountSettings().withFlag(BoolSetting.autoHunt, true);

    List<Intent> decide(AccountState state, AccountSettings s) =>
        AutoPlanner.decide(
              state: state,
              settings: s,
              tables: tables,
              now: at(1000),
              mapFresh: true,
              lordName: 'Me',
              lordKingdom: 7,
            )
            .where((i) => i.key.startsWith('hunt') || i.key.startsWith('gear'))
            .toList();

    // a hit left the spider at 48%, 1 000 energy
    AccountState hitOnce({Map<int, int> bag = const {}}) =>
        readyToHunt(energy: 1000, tiles: [spider])
            .apply(BagPartLoaded(first: true, items: bag))
            .apply(
              ReportReceived(
                ReportSummary(
                  kind: ReportKind.monster,
                  id: 1,
                  at: at(990),
                  zone: spider.zone,
                  point: spider.point,
                  monsterId: 9,
                  monsterLevel: 1,
                  healthBefore: 1080000,
                  healthAfter: 519226,
                  healthMax: 1080000,
                ),
              ),
            );

    test('out of energy, the monster alive: an energy item finishes it', () {
      final items = hunt.withFlag(BoolSetting.huntEnergyItems, true);
      final state = hitOnce(bag: {1162: 3, 1164: 1});
      expect(decide(state, hunt), isEmpty, reason: 'items off');
      final use = decide(state, items).single;
      expect(use.action, const UseItemAction(1162, 2));
      expect(use.why, const EnergyLow(1000));
      expect(decide(hitOnce(), items), isEmpty, reason: 'none in the bag');
    });

    test('no item to use: the monster goes to the guild chat, once', () {
      final chat = hunt.withFlag(BoolSetting.huntChat, true);
      expect(decide(hitOnce(), chat), isEmpty, reason: 'no guild');
      final inGuild = hitOnce().apply(
        const GuildMainLoaded(
          GuildMain(
            name: 'G',
            tag: 'TAG',
            leader: 'L',
            power: 0,
            memberCount: 1,
          ),
        ),
      );
      final post = decide(inGuild, chat).single;
      final (x, y) = tileXY(spider.zone, spider.point);
      expect(
        post.action,
        ChatAction(
          ChatAction.guild,
          'Nhện Địa ngục cấp 1 còn 48.08% máu K:7 X:$x Y:$y',
        ),
      );
      expect(post.oncePerSession, isTrue);
      final withItems = chat.withFlag(BoolSetting.huntEnergyItems, true);
      expect(
        decide(
          inGuild.apply(const BagPartLoaded(first: true, items: {1163: 1})),
          withItems,
        ).single.action,
        isA<UseItemAction>(),
        reason: 'an item first',
      );
    });

    test('combo prediction: a monster this energy cannot finish is left', () {
      // earlier hits did 5% each: 13 hits, ~27 000 energy
      var state = readyToHunt(energy: 14000, tiles: [spider]);
      for (var i = 0; i < 3; i++) {
        state = state.apply(
          ReportReceived(
            ReportSummary(
              kind: ReportKind.monster,
              id: 100 + i,
              at: at(10 + i),
              zone: 1,
              point: 1,
              monsterId: 9,
              monsterLevel: 1,
              healthBefore: 1000,
              healthAfter: 950,
              healthMax: 1000,
              comboHits: 0,
              comboScale: 0,
              actions: 1,
            ),
          ),
        );
      }
      final blocked = decide(state, hunt).single.blocked;
      expect(blocked, isA<TooStrong>());
      expect((blocked! as TooStrong).hits, 13);
      final off = hunt.withFlag(BoolSetting.huntCombo, false);
      expect(decide(state, off).single.action, isA<HuntAction>());
      final items = hunt.withFlag(BoolSetting.huntEnergyItems, true);
      expect(
        decide(
          state.apply(const BagPartLoaded(first: true, items: {1164: 3})),
          items,
        ).single.action,
        isA<HuntAction>(),
        reason: 'the bag covers the rest',
      );
    });

    test('the hunting gear goes on before the hit', () {
      final state = readyToHunt(tiles: [spider])
          .apply(
            const GearOwnedLoaded(
              first: true,
              pieces: [
                LordGear(serial: 1, item: 200, colour: 2),
                LordGear(serial: 2, item: 201, colour: 2),
              ],
            ),
          )
          .apply(
            const GearWornLoaded([
              null,
              null,
              null,
              null,
              LordGear(serial: 1, item: 200, colour: 2),
              null,
              null,
              null,
            ]),
          );
      final swap = decide(state, hunt).single;
      expect(swap.action, isA<WearGearAction>());
      expect((swap.action! as WearGearAction).serial, 2);
      expect(swap.why, const BeforeHunting());
      final worn = state.apply(const GearSwapped(4, 2));
      expect(decide(worn, hunt).single.action, isA<HuntAction>());
      final off = hunt.withFlag(BoolSetting.huntGear, false);
      expect(decide(state, off).single.action, isA<HuntAction>());
    });
  });
}
