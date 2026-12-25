import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/entities/quests.dart';
import '../../account_state/domain/entities/world.dart';
import '../../account_state/domain/gear_sets.dart';
import '../../account_state/domain/troop_training.dart';
import '../../settings/domain/entities/account_settings.dart';
import 'arena_planner.dart';
import 'build_planner.dart';
import 'castle_planner.dart';
import 'adventure_fights.dart';
import 'adventure_planner.dart';
import 'daily_planner.dart';

import 'dart:math';

import 'entities/intent.dart';
import 'gear_planner.dart';
import 'familiar_planner.dart';
import 'field_planner.dart';
import 'guild_planner.dart';
import 'hero_planner.dart';
import 'hunt_march_planner.dart';
import 'item_planner.dart';
import 'protection_planner.dart';
import 'recall_planner.dart';
import 'sanctuary_planner.dart';
import 'stage_planner.dart';
import 'target_chains.dart';

abstract final class AutoPlanner {
  static const kindVip = 13;

  static const kindProtection = 14;

  static const kindChestMaterial = 18;

  static const kindChest = 19;

  static const effectShield = 1;

  static const effectAntiScout = 2;

  static const chestEffectUnclear = 6;

  static const pactEffect = 5; // item kind 18: Khế Ước

  static const lineAttack = 5;

  static const lineScout = 8;

  static const huntSearchFactor = 1; // the bot's huntSearchArea

  static const lineRally = {4, 11};

  static const gatherKinds = {2, 7};

  static const helpResearch = 0;

  static const helpBuilding = [1, 2];

  static const castle = 8;

  static const siege = 3;

  static const slowHelpFactor = 10; // the bot's slow pace is not known

  static const dailyShelterKind = 3; // shelter troops

  static const dailyEmojiKind = 4;

  static const upkeepEffect = 226;

  static const maxHealSpill = 50000;

  static const speedBuilding = 1;

  static const speedTraining = 2;

  static const speedResearch = 5;

  static const mailsPerRequest = 10;

  static const withdrawItem = 1001;

  static const coinShieldItem = 1051;

  static const vipPointsItem = 1043;

  static const festReload = Duration(minutes: 20);

  static const keepTarget = Duration(minutes: 10);

  static const logLag = Duration(seconds: 60);

  static List<Intent> decide({
    required AccountState state,
    required AccountSettings settings,
    required GameTables tables,
    required DateTime now,
    String? lordName,
    Protection? ownShield,
    Protection? ownAnti,
    Duration Function(String key, int maxMinutes)? extraFor,
    bool mapFresh = false,
    Set<String> givenUp = const {},
    Set<Type> resting = const {},
    DateTime? recalledAt,
    int? lordLevel,
    int? lordKingdom,
    Set<(int, int)> gearSkipped = const {},
    Set<int> helpSent = const {},
    Map<int, DateTime> boostUntil = const {},
    bool shelterByApp = false,
  }) {
    state = state.drainedTo(now);
    final extra = extraFor ?? (_, _) => Duration.zero;
    final marches = state.map.marches ?? const <March>[];
    final huntOut =
        settings.flag(BoolSetting.huntGear) &&
        marches.any((m) => m.slot == March.huntSlot);
    final gatherOut =
        settings.flag(BoolSetting.gatherGear) &&
        marches.any((m) => m.kind == March.gatherMarching);
    final (orders, ordersHold) = _gearedOrders(
      state,
      settings,
      tables,
      now,
      givenUp,
      lordLevel,
      gearSkipped,
      huntOut || gatherOut,
    );
    final fights = AdventureFights.plan(
      state,
      settings,
      tables,
      now,
      givenUp,
      canRecall: !resting.contains(RecallAction),
    );
    final fightsHold =
        fights.holdsTroops && settings.flag(BoolSetting.sendActions);
    final fled = RecallPlanner.recall(state, settings, now);
    final recalls = [
      ...fled,
      ...RecallPlanner.contested(
        state,
        settings,
        tables,
        now,
        lordName,
      ).where((i) => !_repeats(i, fled)),
    ];
    final gather =
        huntOut || ordersHold || fightsHold || resting.contains(GatherAction)
        ? const <Intent>[]
        : FieldPlanner.gather(
            state,
            settings,
            tables,
            now,
            mapFresh,
            givenUp,
            recalledAt,
            lordLevel,
            gearSkipped,
            lordName,
          );
    final gatherBusy =
        gatherOut ||
        (settings.flag(BoolSetting.gatherGear) &&
            gather.any((i) => i.action != null));
    final hunt = gatherBusy || ordersHold || resting.contains(HuntAction)
        ? const <Intent>[]
        : HuntMarchPlanner.hunt(
            state,
            settings,
            tables,
            now,
            mapFresh,
            givenUp,
            lordName,
            lordLevel,
            lordKingdom,
            gearSkipped,
          );
    final huntBusy =
        huntOut ||
        (settings.flag(BoolSetting.huntGear) &&
            hunt.any((i) => i.action != null));
    return [
      ...ProtectionPlanner.shield(
        state,
        settings,
        tables,
        now,
        ownShield,
        extra,
      ),
      ...ProtectionPlanner.antiScout(
        state,
        settings,
        tables,
        now,
        ownAnti,
        extra,
      ),
      ...recalls,
      ...ProtectionPlanner.shelter(state, settings, now, shelterByApp),
      ...GuildPlanner.help(state, settings, now, lordName),
      ...GuildPlanner.helpOthers(state, settings, helpSent),
      ...GuildPlanner.gifts(state, settings, tables, givenUp),
      ...orders,
      ...CastlePlanner.cargo(state, settings, tables),
      ...GuildPlanner.fest(state, settings, tables, givenUp),
      ...CastlePlanner.talents(state, settings, tables),
      ...CastlePlanner.heal(state, settings, tables),
      ...SanctuaryPlanner.decide(state, settings, now),
      ...ItemPlanner.bagItems(state, settings, tables),
      ...FamiliarPlanner.pacts(state, settings, tables, givenUp),
      ...FamiliarPlanner.familiarSkills(state, settings, tables, now),
      ...FamiliarPlanner.familiarPromote(state, settings, tables, givenUp),
      ...StagePlanner.decide(
        state: state,
        settings: settings,
        tables: tables,
        now: now,
        givenUp: givenUp,
      ),
      ...ArenaPlanner.decide(
        state: state,
        settings: settings,
        tables: tables,
        now: now,
        givenUp: givenUp,
      ),
      ...HeroPlanner.decide(
        state: state,
        settings: settings,
        tables: tables,
        now: now,
        givenUp: givenUp,
      ),
      ...DailyPlanner.timedQuests(
        state,
        settings,
        tables,
        now,
        TimedQuests.admin,
      ),
      ...DailyPlanner.timedQuests(
        state,
        settings,
        tables,
        now,
        TimedQuests.guild,
      ),
      ...DailyPlanner.vipBox(state, settings, tables, now),
      ...DailyPlanner.mysteryBox(state, settings, now),
      ...AdventurePlanner.refill(state, settings, now),
      ...AdventurePlanner.rewards(state, settings, tables),
      ...AdventurePlanner.starts(state, settings, now),
      ...fights.intents.where((i) => !_repeats(i, recalls)),
      ...AdventurePlanner.flower(state, settings, tables, now),
      ...DailyPlanner.freeGifts(state, settings, now),
      ...DailyPlanner.dailyPoints(state, settings),
      ...DailyPlanner.signIn(state, settings, now),
      ...DailyPlanner.treasury(state, settings, tables, now),
      ...DailyPlanner.freePlays(state, settings),
      ...DailyPlanner.dailyShelter(state, settings, tables, now, shelterByApp),
      ...ItemPlanner.boosts(state, settings, tables, now, boostUntil),
      ...ItemPlanner.coinVip(state, settings, tables),
      ...ItemPlanner.coinExtra(state, settings, tables),
      ...DailyPlanner.markMailsRead(state, settings),
      ...ItemPlanner.speedups(state, settings, tables, now),
      ...DailyPlanner.dailyEmoji(state, settings, tables),
      ...gather,
      if (!gatherBusy && !huntBusy && !ordersHold)
        ...GearPlanner.idle(
          state,
          settings,
          tables,
          now,
          lordLevel,
          gearSkipped,
        ),
      ...hunt,
    ];
  }

  static bool _repeats(Intent intent, List<Intent> earlier) =>
      intent.action != null && earlier.any((e) => e.action == intent.action);

  static (List<Intent>, bool) _gearedOrders(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    DateTime now,
    Set<String> givenUp,
    int? lordLevel,
    Set<(int, int)> skipped,
    bool marching,
  ) {
    final intents = <Intent>[];
    List<int>? held;
    final chains = TargetChains.of(state, settings, tables);
    for (final order in [
      ...BuildPlanner.upgrade(state, settings, tables, now, chains),
      ...CastlePlanner.train(state, settings, tables, givenUp),
      ...CastlePlanner.research(state, settings, tables, givenUp, chains),
      ...FamiliarPlanner.familiarTraining(state, settings, now, givenUp),
      ...FamiliarPlanner.mergePacts(state, settings, tables, givenUp),
    ]) {
      final effects = switch (order.action) {
        UpgradeBuildingAction() => GearSets.building,
        TrainAction() => GearSets.training,
        ResearchAction() => GearSets.research,
        FamiliarTrainAction() || PactCraftAction() => GearSets.familiar,
        _ => null,
      };
      if (effects == null ||
          !settings.flag(BoolSetting.autoSwitchGear) ||
          givenUp.contains(order.key)) {
        intents.add(order);
        continue;
      }
      if ((held ??= effects) != effects) continue;
      final swaps = GearPlanner.gearFor(
        state,
        tables,
        now,
        lordLevel,
        skipped,
        effects,
        order.why,
      );
      if (swaps.isEmpty) {
        intents.add(order);
      } else if (!marching) {
        for (final swap in swaps) {
          if (!intents.any((i) => i.key == swap.key)) intents.add(swap);
        }
      }
    }
    final sending = settings.flag(BoolSetting.sendActions);
    return (intents, held != null && !marching && sending);
  }

  static const shortestStandInMinutes = 240;

  static const talentsPerOrder = 10;
  static const mostAtOnce = 65535; // of one item

  static const cargoPay = {
    ResourceKind.food: BoolSetting.cargoPayFood,
    ResourceKind.stone: BoolSetting.cargoPayStone,
    ResourceKind.wood: BoolSetting.cargoPayWood,
    ResourceKind.ore: BoolSetting.cargoPayOre,
    ResourceKind.gold: BoolSetting.cargoPayGold,
  };

  static const cargoSkip = {
    0: BoolSetting.cargoSkipFood,
    1: BoolSetting.cargoSkipStone,
    2: BoolSetting.cargoSkipWood,
    3: BoolSetting.cargoSkipOre,
    4: BoolSetting.cargoSkipGold,
    5: BoolSetting.cargoSkipAnima,
    6: BoolSetting.cargoSkipLunite,
  };

  static const technolabeItem = 1410;

  static const technolabeCastle = 10;

  static final troopOrder = [
    for (var tier = 1; tier <= TroopTraining.topTier; tier++)
      for (var kind = 0; kind < 4; kind++) (kind, tier),
  ];

  static const buildingMaterials = {
    1088: BoolSetting.buyWarTome,
    1089: BoolSetting.buyCrystalPickaxe,
    1090: BoolSetting.buySteelCuffs,
    1091: BoolSetting.buySoulCrystal,
    1092: BoolSetting.buyGoldHammer,
  };

  static bool danger(
    AccountState state,
    AccountSettings settings,
    DateTime now,
  ) => ProtectionPlanner.threats(state, now, {
    lineAttack,
    ...lineRally,
    if (settings.flag(BoolSetting.recallOnScout)) lineScout,
  }).isNotEmpty;

  static Intent scan(AccountSettings settings, int zone, int point) {
    final factor = [
      if (settings.flag(BoolSetting.autoGather))
        settings.number(IntSetting.gatherSearchFactor),
      if (settings.flag(BoolSetting.autoHunt)) huntSearchFactor,
    ].fold(1, max);
    return Intent(
      key: 'map:scan',
      why: const MapStale(),
      action: ScanMapAction(zone, point, factor),
      sentInDryRun: true,
    );
  }

  static const monsterLevels = [
    (1, BoolSetting.huntLevel1),
    (2, BoolSetting.huntLevel2),
    (3, BoolSetting.huntLevel3),
    (4, BoolSetting.huntLevel4),
    (5, BoolSetting.huntLevel5),
  ];

  static const mineKinds = [
    (1, BoolSetting.gatherFood),
    (2, BoolSetting.gatherStone),
    (3, BoolSetting.gatherOre),
    (4, BoolSetting.gatherWood),
    (5, BoolSetting.gatherGold),
  ];

  static const mineResources = [
    (1, ResourceKind.food),
    (2, ResourceKind.stone),
    (3, ResourceKind.ore),
    (4, ResourceKind.wood),
    (5, ResourceKind.gold),
  ];

  static const mineWeights = [
    (1, IntSetting.gatherWeightFood),
    (2, IntSetting.gatherWeightStone),
    (3, IntSetting.gatherWeightOre),
    (4, IntSetting.gatherWeightWood),
    (5, IntSetting.gatherWeightGold),
  ];

  static const mineLevels = [
    (1, BoolSetting.gatherLevel1),
    (2, BoolSetting.gatherLevel2),
    (3, BoolSetting.gatherLevel3),
    (4, BoolSetting.gatherLevel4),
    (5, BoolSetting.gatherLevel5),
    (6, BoolSetting.gatherLevel6),
  ];

  static const overtimeSkill = 85;

  static const mergeFlags = {
    3801: BoolSetting.merge1A,
    3802: BoolSetting.merge1B,
    3803: BoolSetting.merge2A,
    3804: BoolSetting.merge2B,
    3805: BoolSetting.merge3,
    3806: BoolSetting.merge4,
  };
}
