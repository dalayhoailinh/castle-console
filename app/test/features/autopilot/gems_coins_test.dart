import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/world.dart';
import 'package:app/features/autopilot/domain/auto_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

DateTime at(int seconds) => DateTime.fromMillisecondsSinceEpoch(seconds * 1000);

const tables = GameTables(
  storeItems: [
    StoreItem(id: 2, item: 1001, count: 1, gems: 40, coins: 6000),
    StoreItem(id: 85, item: 1043, count: 1, gems: 150, coins: 40000),
    StoreItem(id: 91, item: 1051, count: 1, gems: 500, coins: 150000),
    StoreItem(id: 93, item: 1052, count: 1, gems: 1000, coins: 0),
    StoreItem(id: 124, item: 1065, count: 1, gems: 0, coins: 4500),
    StoreItem(id: 125, item: 1070, count: 1, gems: 0, coins: 19200),
    StoreItem(id: 212, item: 1275, count: 1, gems: 0, coins: 810000),
  ],
  itemEffects: {
    1051: ItemEffect(14, 1, 480),
    1052: ItemEffect(14, 1, 1440),
    1043: ItemEffect(13, 1, 100),
  },
  boostItems: {1065: (242, 1440, 2500), 1070: (242, 10080, 2500)},
);

AccountState account({
  Map<int, int> bag = const {},
  int coins = 1000000,
  int gems = 5000,
  int vip = 3,
}) => const AccountState()
    .apply(const BuffsLoaded([]))
    .apply(BagPartLoaded(first: true, items: bag))
    .apply(GuildIdLoaded(id: 7, coins: coins))
    .apply(RoleLoaded(gems: gems, stamina: 0, vipLevel: vip));

AccountState attacked(AccountState s) =>
    s.apply(WatchLineAdded(WatchLine(lineId: 1, kind: 5, arrivesAt: at(1040))));

void main() {
  final now = at(1000);
  const coinsOn = AccountSettings();

  List<Intent> plan(AccountState state, AccountSettings s, {String? lord}) =>
      AutoPlanner.decide(
        state: state,
        settings: s,
        tables: tables,
        now: now,
        lordName: lord,
      );

  group('shield, none in the bag', () {
    Intent shield(AccountState state, AccountSettings s) =>
        plan(attacked(state), s).firstWhere((i) => i.key.startsWith('shield'));

    test('nothing bought unless asked', () {
      expect(shield(account(), coinsOn).blocked, const NoneInBag(Cover.shield));
    });

    test('guild coins first, then gems, each above its reserve', () {
      final coins = coinsOn.withFlag(BoolSetting.spendCoins, true);
      final intent = shield(account(), coins);
      expect(
        intent.action,
        const BuyItemAction(
          storeId: 91,
          item: 1051,
          count: 1,
          price: 150000,
          coins: true,
        ),
      );
      expect(intent.urgent, isTrue);
      final gemsToo = coins
          .withFlag(BoolSetting.spendGems, true)
          .withFlag(BoolSetting.gemShield, true)
          .withNumber(IntSetting.gemShieldItem, 1052);
      expect(
        (shield(account(), gemsToo).action as BuyItemAction).coins,
        isTrue,
      );
      final both = gemsToo.withNumber(IntSetting.coinReserve, 900000);
      expect(
        shield(account(), both).action,
        const BuyItemAction(storeId: 93, item: 1052, count: 1, price: 1000),
      );
    });

    test('attacked: the reserve is spent, else a shorter shield', () {
      final gems = coinsOn
          .withFlag(BoolSetting.spendGems, true)
          .withFlag(BoolSetting.gemShield, true)
          .withNumber(IntSetting.gemShieldItem, 1052)
          .withNumber(IntSetting.gemReserve, 4500);
      BuyItemAction? bought(AccountState s) =>
          shield(s, gems).action as BuyItemAction?;
      expect(bought(account())?.item, 1052);
      expect(bought(account(gems: 700))?.item, 1051);
      expect(bought(account(gems: 400)), isNull);

      final scouted = account().apply(
        WatchLineAdded(WatchLine(lineId: 1, kind: 8, arrivesAt: at(1040))),
      );
      expect(
        plan(
          scouted,
          gems,
        ).firstWhere((i) => i.key.startsWith('shield')).blocked,
        const NoneInBag(Cover.shield),
        reason: 'a scout leaves the reserve alone',
      );
    });

    test('bought, then used', () {
      final coins = coinsOn.withFlag(BoolSetting.spendCoins, true);
      final bought = account().apply(
        const ItemBought(item: 1051, count: 1, guildCoins: 850000),
      );
      expect(bought.social.guildCoins, 850000);
      expect(shield(bought, coins).action, const UseItemAction(1051, 1));
    });
  });

  group('mine contested on the way there', () {
    const me = 'Me';
    final march = March(
      slot: 3,
      kind: March.gatherMarching,
      troops: 5,
      zone: 10,
      point: 5,
      endsAt: at(1600),
    );

    AccountState rivalAt(int seconds, {Map<int, int> bag = const {}}) =>
        account(bag: bag)
            .apply(MarchesLoaded([march]))
            .apply(
              MapTilesReceived(
                tiles: const [],
                updates: const [],
                lines: [
                  MapLine(
                    id: 1,
                    owner: 'Rival',
                    ownerTag: '',
                    kingdom: 1,
                    from: (1, 1),
                    to: (10, 5),
                    begin: at(900),
                    seconds: seconds - 900,
                  ),
                ],
              ),
            );

    Intent? withdraw(AccountState state, AccountSettings s) => plan(
      state,
      s,
      lord: me,
    ).where((i) => i.key.startsWith('withdraw')).firstOrNull;

    test('the rival gets there first: Rút quân from the bag', () {
      final intent = withdraw(rivalAt(1300, bag: const {1001: 2}), coinsOn)!;
      expect(intent.action, const WithdrawAction(3));
      expect(intent.why, const MineContested('Rival'));
    });

    test('none in the bag: bought with coins if asked', () {
      expect(
        withdraw(rivalAt(1300), coinsOn)!.blocked,
        const NoneInBag(Cover.withdraw),
      );
      expect(
        withdraw(
          rivalAt(1300),
          coinsOn.withFlag(BoolSetting.spendCoins, true),
        )!.action,
        const BuyItemAction(
          storeId: 2,
          item: 1001,
          count: 1,
          price: 6000,
          coins: true,
        ),
      );
    });

    test('we get there first: recalled free once gathering', () {
      expect(withdraw(rivalAt(1900, bag: const {1001: 2}), coinsOn), isNull);
    });
  });

  group('guild coins', () {
    final coins = coinsOn.withFlag(BoolSetting.spendCoins, true);

    test('a boost the bag lacks: fewest coins a minute', () {
      final food = coins
          .withFlag(BoolSetting.foodBoost, true)
          .withFlag(BoolSetting.coinFoodBoost, true);
      BuyItemAction? buy(AccountState state, AccountSettings s) =>
          plan(
                state,
                s,
              ).where((i) => i.key.startsWith('boost:242')).firstOrNull?.action
              as BuyItemAction?;
      expect(buy(account(), food)?.item, 1070, reason: '7 days for 19 200');
      expect(buy(account(coins: 10000), food)?.item, 1065);
      expect(
        buy(account(), food.withFlag(BoolSetting.coinFoodBoost, false)),
        isNull,
      );
    });

    test('VIP points up to the level set, one pack at a time', () {
      final vip = coins.withNumber(IntSetting.coinVipLevel, 5);
      Intent? buy(AccountState state, AccountSettings s) =>
          plan(state, s).where((i) => i.key.startsWith('vip:')).firstOrNull;
      expect(
        buy(account(), vip)?.action,
        const BuyItemAction(
          storeId: 85,
          item: 1043,
          count: 1,
          price: 40000,
          coins: true,
        ),
      );
      expect(buy(account(bag: const {1043: 1}), vip), isNull);
      expect(buy(account(vip: 5), vip), isNull);
      expect(buy(account(), coins), isNull, reason: '0 = do not buy');
    });

    test('over the maximum: the chosen item', () {
      final extra = coins
          .withFlag(BoolSetting.coinExtraBuy, true)
          .withNumber(IntSetting.coinMax, 1000000);
      Intent? buy(AccountState state) => plan(
        state,
        extra,
      ).where((i) => i.key.startsWith('coins:')).firstOrNull;
      expect(
        buy(account(coins: 2000000))?.action,
        const BuyItemAction(
          storeId: 212,
          item: 1275,
          count: 1,
          price: 810000,
          coins: true,
        ),
      );
      expect(buy(account(coins: 1000000)), isNull);
    });
  });
}
