import 'package:equatable/equatable.dart';

import '../../../core/tables/game_tables.dart';
import 'auto_planner.dart';
import 'item_planner.dart';
import 'protection_planner.dart';

class ShieldChoice extends Equatable {
  final int item;
  final int minutes;
  final int? owned;
  final int? gems;

  const ShieldChoice(this.item, this.minutes, this.owned, this.gems);

  bool get mustBuy => owned == 0;

  static List<ShieldChoice> of(Map<int, int>? bag, GameTables tables) => [
    for (final item in tables.itemEffects.keys)
      if (ProtectionPlanner.protectionMinutes(
            tables,
            item,
            AutoPlanner.effectShield,
          )
          case final minutes?)
        if (ItemPlanner.gemOffer(tables, item)?.price case final gems
            when gems != null || (bag?[item] ?? 0) > 0)
          ShieldChoice(
            item,
            minutes,
            bag == null ? null : bag[item] ?? 0,
            gems,
          ),
  ]..sort((a, b) => a.minutes.compareTo(b.minutes));

  static ShieldChoice? first(List<ShieldChoice> choices, int preferred) =>
      choices.where((c) => c.item == preferred).firstOrNull ??
      choices.where((c) => (c.owned ?? 0) > 0).firstOrNull ??
      choices.firstOrNull;

  @override
  List<Object?> get props => [item, minutes, owned, gems];
}
