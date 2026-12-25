import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/entities/world.dart';
import '../../settings/domain/entities/account_settings.dart';
import 'auto_planner.dart';
import 'entities/intent.dart';
import 'item_planner.dart';
import 'protection_planner.dart';

abstract final class RecallPlanner {
  static List<Intent> recall(
    AccountState state,
    AccountSettings settings,
    DateTime now,
  ) {
    final lines = ProtectionPlanner.incoming(state, now, {
      if (settings.flag(BoolSetting.recallOnAttack)) AutoPlanner.lineAttack,
      if (settings.flag(BoolSetting.recallOnScout)) AutoPlanner.lineScout,
    }).toList();
    final marches = [...?state.map.marches]
      ..sort((a, b) => a.slot.compareTo(b.slot));
    return [
      for (final march in marches)
        if (march.kind == March.gathering)
          if (lines.where((l) => l.slot == null || l.slot == march.slot)
              case final aimed when aimed.isNotEmpty)
            Intent(
              key:
                  'recall:${march.slot}:${march.endsAt.millisecondsSinceEpoch}',
              why: ThreatComing(
                aimed.first.kind,
                aimed.first.arrivesAt.difference(now),
              ),
              action: RecallAction(march.slot),
              urgent: true,
            ),
    ];
  }

  static List<Intent> contested(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    DateTime now,
    String? lordName,
  ) {
    if (!settings.flag(BoolSetting.recallOnConflict) || lordName == null) {
      return const [];
    }
    return [
      for (final march in state.map.marches ?? const <March>[])
        if (AutoPlanner.gatherKinds.contains(march.kind))
          if (state.map.lines.values
                  .where(
                    (l) =>
                        l.to == (march.zone, march.point) &&
                        l.owner != lordName &&
                        l.end.isAfter(now),
                  )
                  .firstOrNull
              case final rival?)
            if (march.kind == March.gathering)
              Intent(
                key:
                    'contest:${march.slot}:${march.endsAt.millisecondsSinceEpoch}',
                why: MineContested(rival.owner),
                action: RecallAction(march.slot),
                urgent: true,
              )
            else if (!rival.end.isAfter(march.endsAt))
              _withdraw(
                state,
                settings,
                tables,
                march,
                MineContested(rival.owner),
              ),
    ];
  }

  static Intent _withdraw(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    March march,
    Why why,
  ) {
    final key = 'withdraw:${march.slot}:${march.endsAt.millisecondsSinceEpoch}';
    if ((state.bag?[AutoPlanner.withdrawItem] ?? 0) > 0) {
      return Intent(
        key: key,
        why: why,
        action: WithdrawAction(march.slot),
        urgent: true,
      );
    }
    final buy =
        (settings.flag(BoolSetting.coinWithdraw)
            ? ItemPlanner.byCoins(
                state,
                settings,
                tables,
                AutoPlanner.withdrawItem,
              )
            : null) ??
        (settings.flag(BoolSetting.gemWithdraw)
            ? ItemPlanner.byGems(
                state,
                settings,
                tables,
                AutoPlanner.withdrawItem,
              )
            : null);
    if (buy == null) {
      return Intent(
        key: key,
        why: why,
        blocked: const NoneInBag(Cover.withdraw),
      );
    }
    return Intent(key: '$key:buy', why: why, action: buy, urgent: true);
  }
}
