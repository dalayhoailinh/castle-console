import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/entities/army.dart';
import '../../settings/domain/entities/account_settings.dart';
import 'auto_planner.dart';
import 'entities/intent.dart';

abstract final class SanctuaryPlanner {
  static const leastPowerWorthHealing = 10000;

  static List<Intent> decide(
    AccountState state,
    AccountSettings settings,
    DateTime now,
  ) => [
    if (settings.flag(BoolSetting.takeAid) && state.army.aidWaiting)
      const Intent(key: 'aid', why: AidWaiting(), action: TakeAidAction()),
    if (settings.flag(BoolSetting.healSanctuary) &&
        !AutoPlanner.danger(state, settings, now))
      if (state.army.sanctuary case final sanctuary?) ...[
        ?_revive(sanctuary, state.adventure.serverTime(now)),
        ?_heal(sanctuary, now),
      ],
  ];

  static Intent? _revive(Sanctuary sanctuary, DateTime serverTime) {
    final count = _count(sanctuary.instant);
    if (count == 0) return null;
    return Intent(
      key: 'sanctuary:revive',
      why: SanctuaryWaiting(count),
      action: SanctuaryReviveAction(serverTime.millisecondsSinceEpoch ~/ 1000),
    );
  }

  static Intent? _heal(Sanctuary sanctuary, DateTime now) {
    final waiting = _count(sanctuary.divine);
    if (waiting == 0) return null;
    final power = sanctuary.powerNow(now);
    final troops = affordable(sanctuary.divine, power);
    final all = _count(troops) == waiting;
    if (troops.isEmpty || (!all && power < leastPowerWorthHealing)) return null;
    return Intent(
      key: 'sanctuary:heal',
      why: SanctuaryWaiting(waiting, power: power),
      action: SanctuaryHealAction(troops),
    );
  }

  static SoldierGrid affordable(SoldierGrid waiting, int power) {
    final cells = waiting.keys.toList()
      ..sort((a, b) => a.$2 != b.$2 ? b.$2 - a.$2 : a.$1 - b.$1);
    var left = power;
    final troops = <(int, int), int>{};
    for (final cell in cells) {
      final cost = Sanctuary.powerCost[cell.$2 - 1];
      final count = (left ~/ cost).clamp(0, waiting[cell]!);
      if (count == 0) continue;
      troops[cell] = count;
      left -= count * cost;
    }
    return troops;
  }

  static int _count(SoldierGrid grid) => grid.values.fold(0, (a, b) => a + b);
}
