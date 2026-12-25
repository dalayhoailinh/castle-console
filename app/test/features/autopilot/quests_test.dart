import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/autopilot/domain/auto_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

DateTime at(int seconds) => DateTime.fromMillisecondsSinceEpoch(seconds * 1000);

const tables = GameTables(
  speedupItems: {
    1082: (1, 480),
    1081: (1, 180),
    1041: (1, 30),
    1040: (1, 15),
    1029: (1, 1),
    1264: (12, 900),
    1259: (12, 15),
  },
  boostItems: {
    1065: (242, 1440, 2500),
    1070: (242, 10080, 2500),
    1059: (226, 1440, 2500),
    1128: (226, 10080, 5000),
  },
  dailyMissions: {
    121: DailyMission(3, 1, 5, 'Trú ẩn lính'),
    122: DailyMission(4, 1, 5, 'Sử dụng biểu tượng cảm xúc'),
    127: DailyMission(10, 5, 5, 'Gửi Trợ Giúp Bang Hội'),
    129: DailyMission(13, 5, 5, ''),
  },
  vipQuests: {
    1: VipQuests(1, autoAdmin: false, autoGuild: false),
    7: VipQuests(3, autoAdmin: true, autoGuild: false),
    12: VipQuests(5, autoAdmin: true, autoGuild: true),
  },
);

void main() {
  const settings = AccountSettings();

  test('kingdom boosts: the shortest item once the buff is over', () {
    List<Intent> boost(
      AccountState state,
      AccountSettings s, [
      Map<int, DateTime> used = const {},
    ]) => AutoPlanner.decide(
      state: state,
      settings: s,
      tables: tables,
      now: at(1000),
      boostUntil: used,
    ).where((i) => i.why is BoostOver).toList();
    final food = settings.withFlag(BoolSetting.foodBoost, true);
    final bag = const AccountState()
        .apply(
          const BagPartLoaded(
            first: true,
            items: {1065: 2, 1070: 1, 1059: 1, 1128: 1},
          ),
        )
        .apply(
          BuffsLoaded([
            Buff(
              buffId: 18,
              itemId: 1065,
              kind: BuffKind.other,
              endsAt: at(2000),
            ),
          ]),
        );
    expect(boost(bag, settings), isEmpty, reason: 'off by default');
    expect(boost(bag, food), isEmpty, reason: 'the buff still runs');
    final over = bag.apply(const BuffsLoaded([]));
    expect(boost(over, food).single.action, const UseItemAction(1065, 1));
    expect(
      boost(over, food, {242: at(90000)}),
      isEmpty,
      reason: 'just used: no buff pushed yet',
    );

    final upkeep = settings
        .withFlag(BoolSetting.upkeep50, true)
        .withFlag(BoolSetting.upkeep25, true);
    expect(boost(over, upkeep).single.action, const UseItemAction(1128, 1));
    final no50 = over.apply(const BagPartLoaded(first: true, items: {1059: 1}));
    expect(boost(no50, upkeep).single.action, const UseItemAction(1059, 1));
  });
}
