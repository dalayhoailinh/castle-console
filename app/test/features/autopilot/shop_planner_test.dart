import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/autopilot/domain/shop_planner.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const tome = 1088;
  const hammer = 1092;
  const packs = [
    StoreItem(id: 144, item: tome, count: 1, gems: 15, coins: 0),
    StoreItem(id: 145, item: tome, count: 10, gems: 120, coins: 0),
    StoreItem(id: 146, item: tome, count: 100, gems: 1100, coins: 0),
    StoreItem(id: 147, item: tome, count: 1000, gems: 10000, coins: 0),
  ];
  const hammers = [
    StoreItem(id: 160, item: hammer, count: 1, gems: 2000, coins: 0),
    StoreItem(id: 161, item: hammer, count: 5, gems: 9500, coins: 0),
  ];

  Map<int, int> plan(int need, List<StoreItem> from) => {
    for (final MapEntry(:key, :value) in ShopPlanner.cheapest(
      need,
      from,
    ).entries)
      key.id: value,
  };

  test('wholesale: big packs while they are cheaper per item', () {
    expect(plan(1500, packs), {147: 1, 146: 5});
    expect(ShopPlanner.price(ShopPlanner.cheapest(1500, packs)), 15500);
    expect(plan(9, packs), {145: 1}, reason: '120 beats 9 x 15 = 135');
    expect(plan(7, packs), {144: 7}, reason: '7 x 15 = 105 beats 120');
    expect(plan(95, packs), {146: 1});
  });

  test('gold hammers: singles until the pack of five is cheaper', () {
    expect(plan(4, hammers), {160: 4});
    expect(plan(5, hammers), {161: 1});
    expect(plan(6, hammers), {161: 1, 160: 1});
  });

  test('nothing to buy, or not sold for gems', () {
    expect(plan(0, packs), isEmpty);
    expect(
      plan(3, const [
        StoreItem(id: 212, item: 1275, count: 1, gems: 0, coins: 810000),
      ]),
      isEmpty,
    );
  });
}
