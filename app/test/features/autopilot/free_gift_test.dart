import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/quests.dart';
import 'package:app/features/autopilot/domain/auto_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:app/core/tables/game_tables.dart';
import 'package:flutter_test/flutter_test.dart';

DateTime at(int seconds) => DateTime.fromMillisecondsSinceEpoch(seconds * 1000);

const before = 1796533200;
const today = 1796619600;

void main() {
  test('a chest adds to the bag', () {
    final state = const AccountState()
        .apply(const BagPartLoaded(first: true, items: {1010: 5}))
        .apply(
          FreeGiftTaken(FreeGift.market, at(today), items: {1010: 1, 1168: 2}),
        );
    expect(state.bag, {1010: 6, 1168: 2});
    expect(state.quests.gifts, {FreeGift.market: at(today)});
  });

  test('ready a whole day after the day it was taken, on by default', () {
    List<FreeGift> plan(DateTime now, [AccountSettings? s, int level = 35]) => [
      for (final i in AutoPlanner.decide(
        state: const AccountState()
            .apply(RoleLoaded(gems: 0, stamina: 0, lordLevel: level))
            .apply(FreeGiftSeen(FreeGift.forge, at(before)))
            .apply(FreeGiftSeen(FreeGift.relic, at(today))),
        settings: s ?? const AccountSettings(),
        tables: const GameTables(),
        now: now,
      ))
        if (i.action case final FreeGiftAction a) a.gift,
    ];
    final now = at(today + 3600);
    expect(plan(now), [FreeGift.forge]);
    expect(plan(now, null, 34), isEmpty, reason: 'the shop is not open yet');
    expect(plan(at(today + 86400)), [FreeGift.forge, FreeGift.relic]);
    expect(
      plan(now, const AccountSettings().withFlag(BoolSetting.freeGifts, false)),
      isEmpty,
    );
  });
}
