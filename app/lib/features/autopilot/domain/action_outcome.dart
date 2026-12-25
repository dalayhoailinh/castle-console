import '../../account_state/domain/entities/account_state.dart';
import 'entities/intent.dart';

abstract final class ActionOutcome {
  static bool took(AutoAction action, AccountState state) => switch (action) {
    WearGearAction(:final slot, :final serial) =>
      state.gear.worn?.elementAtOrNull(slot)?.serial == serial,
    HuntAction(:final zone, :final point) ||
    GatherAction(:final zone, :final point) =>
      state.map.marches?.any((m) => m.zone == zone && m.point == point) ??
          false,
    _ => true,
  };
}
