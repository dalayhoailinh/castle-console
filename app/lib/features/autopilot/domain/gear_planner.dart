import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/gear_sets.dart';
import '../../settings/domain/entities/account_settings.dart';
import 'entities/intent.dart';

abstract final class GearPlanner {
  static List<Intent> idle(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    DateTime now,
    int? lordLevel,
    Set<(int, int)> skipped,
  ) {
    final set = settings.number(IntSetting.idleGearSet);
    if (set <= 0 || set >= GearSets.idle.length) return const [];
    if (state.map.lord.isAway(now)) return const [];
    return [
      for (final MapEntry(key: slot, value: serial) in GearSets.swaps(
        state.gear,
        tables,
        lordLevel,
        GearSets.idle[set],
      ).entries)
        if (!skipped.contains((slot, serial)))
          _wear(
            state,
            slot,
            serial,
            GearIdle(set),
            delay: Duration(
              seconds: settings.number(IntSetting.idleGearSeconds),
            ),
          ),
    ];
  }

  static List<Intent> gearFor(
    AccountState state,
    GameTables tables,
    DateTime now,
    int? lordLevel,
    Set<(int, int)> skipped,
    List<int> effects,
    Why why,
  ) => [
    // the server refuses a lord who is away
    if (!state.map.lord.isAway(now))
      for (final MapEntry(key: slot, value: serial) in GearSets.swaps(
        state.gear,
        tables,
        lordLevel,
        effects,
      ).entries)
        if (!skipped.contains((slot, serial))) _wear(state, slot, serial, why),
  ];

  static Intent _wear(
    AccountState state,
    int slot,
    int serial,
    Why why, {
    Duration delay = const Duration(seconds: 1),
  }) => Intent(
    key: 'gear:$slot:$serial',
    why: why,
    delay: delay,
    action: WearGearAction(
      slot,
      serial,
      item: state.gear.owned[serial]?.item ?? 0,
    ),
  );
}
