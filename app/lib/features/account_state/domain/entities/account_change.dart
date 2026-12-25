import 'lord_gear.dart';
import 'account_state.dart';
import 'adventure.dart';
import 'arena.dart';
import 'army.dart';
import 'familiars.dart';
import 'hero.dart';
import 'lord_fate.dart';
import 'hero_stages.dart';
import 'quests.dart';
import 'realm.dart';
import 'research.dart';
import 'social.dart';
import 'world.dart';

part 'account_change_adventure.dart';
part 'account_change_castle.dart';
part 'account_change_growth.dart';
part 'account_change_world.dart';
part 'account_change_social.dart';
part 'account_change_quests.dart';

sealed class AccountChange {
  const AccountChange();
}

sealed class CastleChange extends AccountChange {
  const CastleChange();
}

sealed class GrowthChange extends AccountChange {
  const GrowthChange();
}

sealed class WorldChange extends AccountChange {
  const WorldChange();
}

sealed class SocialChange extends AccountChange {
  const SocialChange();
}

sealed class AdventureChange extends AccountChange {
  const AdventureChange();
}

sealed class QuestChange extends AccountChange {
  const QuestChange();
}
