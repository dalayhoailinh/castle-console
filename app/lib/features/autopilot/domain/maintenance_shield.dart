import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../settings/domain/entities/account_settings.dart';
import 'auto_planner.dart';
import 'entities/intent.dart';
import 'item_planner.dart';
import 'maintenance_notice.dart';
import 'protection_planner.dart';

abstract final class MaintenanceShield {
  static const maintenanceLead = Duration(minutes: 10);
  static const margin = Duration(minutes: 5);

  static MaintenanceComing? gap(
    AccountState state,
    Protection? cover,
    DateTime now,
  ) {
    if (!state.buffsKnown || state.bag == null) return null;
    final window = MaintenanceNotice.next(
      state.social.received,
      now,
      announcements: state.social.announcements,
    );
    if (window == null) return null;
    if (now.isBefore(window.start.subtract(maintenanceLead))) return null;
    if (cover != null && !cover.end.isBefore(window.end.add(margin))) {
      return null;
    }
    return MaintenanceComing(window.start, window.end);
  }

  static List<Intent> shield(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    MaintenanceComing why,
    Protection? cover,
    DateTime now,
  ) {
    final bare = cover == null || !cover.end.isAfter(now);
    final wanted = why.end.add(margin);
    final item = _pick(state.bag ?? const {}, tables, now, wanted);
    if (item != null) {
      if (!_addsCover(tables, item, cover, now)) return const [];
      return [ItemPlanner.useItem('shield', item, Cover.shield, why, bare)];
    }
    final buy = ProtectionPlanner.buyShield(state, settings, tables);
    if (buy != null && !_addsCover(tables, buy.item, cover, now)) {
      return const [];
    }
    return [
      ItemPlanner.useItem('shield', null, Cover.shield, why, bare, buy: buy),
    ];
  }

  static int? _pick(
    Map<int, int> bag,
    GameTables tables,
    DateTime now,
    DateTime wanted,
  ) {
    final owned = [
      for (final MapEntry(key: id, value: count) in bag.entries)
        if (ProtectionPlanner.protectionMinutes(
              tables,
              id,
              AutoPlanner.effectShield,
            )
            case final minutes? when count > 0)
          (minutes, id),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    final reaching = owned.where(
      (s) => !now.add(Duration(minutes: s.$1)).isBefore(wanted),
    );
    return (reaching.firstOrNull ?? owned.lastOrNull)?.$2;
  }

  static bool _addsCover(
    GameTables tables,
    int itemId,
    Protection? cover,
    DateTime now,
  ) {
    final minutes = ProtectionPlanner.protectionMinutes(
      tables,
      itemId,
      AutoPlanner.effectShield,
    );
    if (minutes == null) return false;
    final until = cover != null && cover.end.isAfter(now) ? cover.end : now;
    return now.add(Duration(minutes: minutes)).isAfter(until);
  }
}
