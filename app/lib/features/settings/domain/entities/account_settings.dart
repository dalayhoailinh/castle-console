import 'package:equatable/equatable.dart';

import '../../../session/domain/reconnect_policy.dart';

enum BoolSetting {
  autoReconnect(true),
  openGameForLogin(false),
  saveLogFile(true),
  keepLogLines(false),
  sendActions(false),
  alwaysShield(false),
  longerShield(false),
  shieldOnRally(true),
  shieldOnScout(true),
  shieldOnAttack(true),
  noShieldWithPrisoner(true),
  alwaysAnti(false),
  antiOnScout(false),
  longerAnti(false),
  recallOnAttack(true),
  recallOnScout(false),
  recallOnConflict(true),
  shelterRecall(false),
  shelterNoSiege(false),
  requestHelp(true),
  helpOthers(true),
  slowHelp(true),
  openGuildGifts(true),
  autoUpgrade(false),
  useBagResources(true),
  scheduleOn(false),
  scheduleRecall(true),
  scheduleRandom(false),
  autoTalents(false),
  cargoTrade(false),
  cargoResourceOnly(false),
  cargoUseBag(true),
  cargoPayFood(true),
  cargoPayStone(true),
  cargoPayWood(true),
  cargoPayOre(true),
  cargoPayGold(true),
  cargoSkipFood(false),
  cargoSkipStone(false),
  cargoSkipWood(false),
  cargoSkipOre(false),
  cargoSkipGold(false),
  cargoSkipAnima(false),
  cargoSkipLunite(false),
  cargoSkipSpeedups(false),
  autoResearch(false),
  researchByTarget(true),
  useTechnolabe(false),
  buildLowestFirst(false),
  strictPriority(false),
  autoTrain(false),
  rotateTraining(false),
  autoHeal(false),
  healSanctuary(true),
  takeAid(true),
  spendGems(false),
  rentBuildQueue(false),
  buyGoldHammer(true),
  buySteelCuffs(false),
  buySoulCrystal(false),
  buyCrystalPickaxe(false),
  buyWarTome(false),
  gemShield(false),
  gemWithdraw(false),
  spendCoins(false),
  coinShield(true),
  coinWithdraw(true),
  coinGatherBoost(false),
  coinFoodBoost(false),
  coinStoneBoost(false),
  coinWoodBoost(false),
  coinOreBoost(false),
  coinGoldBoost(false),
  coinExtraBuy(false),
  festMissions(false),
  festSoloFirst(true),
  openPacts(false),
  mergePacts(false),
  merge1A(false),
  merge1B(false),
  merge2A(false),
  merge2B(false),
  merge3(false),
  merge4(false),
  heroStages(false),
  heroRankUp(false),
  heroStarUp(false),
  heroLevelUp(false),
  heroHire(false),
  heroFreeDraw(true),
  arenaFight(false),
  arenaDefense(false),
  arenaGems(true),
  stagePriority(false),
  stageTrophiesFirst(true),
  stageSweep(false),
  stageSweep10(false),
  stageFight(false),
  useVip(true),
  openChests(false),
  treasury(false),
  mysteryBox(true),
  adventureLog(false),
  freeGifts(true),
  adminQuests(true),
  loginGift(true),
  vipQuests(true),
  guildQuests(true),
  dailyQuests(true),
  dailyShelter(false),
  dailyEmoji(false),
  gatherDaily(false),
  mailMarkRead(false),
  useSpeedups(false),
  speedGeneralBuildOnly(true),
  speedWaitHelp(true),
  speedBuild(true),
  speedResearch(true),
  speedTraining(true),
  foodBoost(false),
  stoneBoost(false),
  woodBoost(false),
  oreBoost(false),
  goldBoost(false),
  gatherBoost(false),
  upkeep50(false),
  upkeep25(false),
  labyrinth(false),
  tycoon(false),
  autoGather(false),
  keepSpareArmy(false),
  gatherHigherLevel(true),
  gatherWholeOnly(false),
  gatherLowestStock(false),
  realmGather(true),
  realmHunt(true),
  gatherFood(true),
  gatherStone(true),
  gatherWood(true),
  gatherOre(true),
  gatherGold(true),
  gatherLevel1(true),
  gatherLevel2(true),
  gatherLevel3(true),
  gatherLevel4(true),
  gatherLevel5(true),
  gatherLevel6(false),
  autoHunt(false),
  gatherGear(true),
  gatherHighTier(false),
  huntStopAfterKill(false),
  huntEnergyItems(false),
  huntCombo(true),
  huntChat(false),
  huntGear(true),
  autoSwitchGear(true),
  huntAvoidConflict(false),
  huntAvoidGuild(false),
  huntMagicPhysical(true),
  huntHighMdef(true),
  huntHighPdef(true),
  huntChosenHeroes(false),
  huntAllMonsters(true),
  huntLevel1(true),
  huntLevel2(true),
  huntLevel3(false),
  huntLevel4(false),
  huntLevel5(false);

  final bool byDefault;

  const BoolSetting(this.byDefault);
}

enum IntSetting {
  reconnectSeconds(5, 1, 3600),
  otherLoginSeconds(30, 1, 86400),
  restartAfterStopMinutes(60, 0, 10080),
  shieldWarnMinutes(10, 0, 1440),
  shieldRedeployMinutes(5, 0, 600),
  shieldRandomMinutes(5, 0, 120),
  antiRedeployMinutes(5, 0, 600),
  preferredShield(0, 0, _anyItem),
  maxGatherArmies(2, 0, 10),
  spareArmies(1, 0, 10),
  gatherSearchFactor(2, 1, 8),
  gatherWalkMinutes(10, 1, 120),
  gatherMinimum(10000, 0, 100000000),
  gatherWeightFood(1, 1, 20),
  gatherWeightStone(1, 1, 20),
  gatherWeightWood(1, 1, 20),
  gatherWeightOre(1, 1, 20),
  gatherWeightGold(1, 1, 20),
  realmMonster(2, 2, 39),
  realmMonsterLevel(1, 1, 5),
  gatherWaitMinutes(30, 0, 1440),
  huntStartPercent(90, 0, 100),
  huntPriority(0, 0, 3),
  huntStealPercent(50, 0, 100),
  huntDelayMs(1000, 0, 60000),
  huntDailyTarget(0, 0, 10000),
  huntWalkSeconds(120, 1, 3600),
  helpCheckSeconds(30, 5, 3600),
  giftCheckSeconds(30, 5, 3600),
  treasuryReserve(10000, 0, 100000000),
  logKeepDays(0, 0, 3650),
  speedWaitMinutes(30, 0, 1440),
  speedExcessMinutes(5, 0, 1440),
  speedMaxItemMinutes(0, 0, 43200),
  gemReserve(0, 0, 100000000),
  gemShieldItem(1051, 0, _anyItem),
  coinReserve(0, 0, 2000000000),
  coinVipLevel(0, 0, 15),
  coinExtraItem(1275, 0, _anyItem),
  coinMax(99000000, 0, 2000000000),
  pactStopAt(0, 0, 65535), // 0 = no limit
  stageMode(1, 1, 2),
  stageKeepStamina(0, 0, 1000),
  heroMaxRank(8, 1, 8),
  idleGearSet(0, 0, 11),
  idleGearSeconds(300, 0, 86400),
  barracksLimit(0, 0, 100000000),
  buildPriority(0, 0, 12),
  maxBuildLevel(25, 1, 30),
  technolabeMinPower(1000000, 0, 2000000000),
  technolabeFromPercent(80, 0, 100),
  shelterMode(0, 0, 2),
  cargoMinStars(1, 1, 5),
  cargoAnyPayStars(0, 0, 3),
  scheduleKind(0, 0, 1),
  scheduleRandomMinutes(30, 0, 600),
  scheduleOfflineFrom(1320, 0, 1439), // minutes of the day: 22:00
  scheduleOfflineTo(480, 0, 1439),
  scheduleOnlineMinutes(480, 1, 10080),
  scheduleOfflineMinutes(240, 1, 10080);

  static const _anyItem = 65535;

  final int byDefault;
  final int min;
  final int max;

  const IntSetting(this.byDefault, this.min, this.max);
}

enum ListSetting {
  huntAgiHeroes,
  huntIntHeroes,
  huntMonsters,
  trainFamiliars,
  heroPriority,
  keepStars,
  familiarSkills,
  promoteFamiliars,
}

enum TargetSetting {
  buildings,
  newBuildings,
  research,
  troops,
  traps,
  talents,
  festTypes,
  heroLevel,
  heroRank,
  heroStar,
}

abstract final class TargetKeys {
  static int cell(int x, int y) => (x % 256) << 8 | y % 256;

  static (int, int) cellOf(int key) => (_signed(key >> 8), _signed(key % 256));

  static int troop(int kind, int tier) => kind * 10 + tier;

  static (int, int) troopOf(int key) => (key ~/ 10, key % 10);

  static int _signed(int b) => b >= 128 ? b - 256 : b;
}

// "Trú Ẩn", in the bot's order
enum ShelterMode { never, always, onAttack }

// "Ưu tiên săn", in the bot's order
enum HuntPriority { any, fullHealth, lowHealth, steal }

// "Ưu tiên xây dựng" in bot order; building ids each
enum BuildPriority {
  castle({8}),
  lunarFoundry({24}),
  resource({1, 2, 3, 4, 5}),
  academy({10}),
  manor({5}),
  barracksInfirmary({6, 7}),
  monsterHold({20}),
  familiars({21, 22, 23}),
  tradingPost({17}),
  resourceNoManor({1, 2, 3, 4}),
  trove({16}),
  workshop({15}),
  none({});

  final Set<int> buildings;

  const BuildPriority(this.buildings);
}

class AccountSettings extends Equatable {
  final Map<BoolSetting, bool> _flags;
  final Map<IntSetting, int> _numbers;
  final Map<ListSetting, List<int>> _lists;
  final Map<TargetSetting, Map<int, int>> _targets;

  const AccountSettings._(
    this._flags,
    this._numbers,
    this._lists,
    this._targets,
  );

  const AccountSettings() : this._(const {}, const {}, const {}, const {});

  bool flag(BoolSetting setting) => _flags[setting] ?? setting.byDefault;

  int number(IntSetting setting) => _numbers[setting] ?? setting.byDefault;

  List<int> list(ListSetting setting) => _lists[setting] ?? const [];

  Map<int, int> targets(TargetSetting setting) => _targets[setting] ?? const {};

  HuntPriority get huntPriority =>
      HuntPriority.values[number(IntSetting.huntPriority)];

  ShelterMode get shelterMode =>
      ShelterMode.values[number(IntSetting.shelterMode)];

  BuildPriority get buildPriority =>
      BuildPriority.values[number(IntSetting.buildPriority)];

  AccountSettings withFlag(BoolSetting setting, bool value) =>
      AccountSettings._(
        {..._flags, setting: value},
        _numbers,
        _lists,
        _targets,
      );

  AccountSettings withNumber(IntSetting setting, int value) =>
      AccountSettings._(
        _flags,
        {..._numbers, setting: value.clamp(setting.min, setting.max)},
        _lists,
        _targets,
      );

  AccountSettings withList(ListSetting setting, List<int> value) =>
      AccountSettings._(_flags, _numbers, {
        ..._lists,
        setting: List.unmodifiable(value),
      }, _targets);

  AccountSettings withTargets(TargetSetting setting, Map<int, int> value) =>
      AccountSettings._(_flags, _numbers, _lists, {
        ..._targets,
        setting: Map.unmodifiable({
          for (final MapEntry(:key, :value) in value.entries)
            if (value > 0) key: value,
        }),
      });

  ReconnectSettings get reconnect => ReconnectSettings(
    enabled: flag(BoolSetting.autoReconnect),
    openGame: flag(BoolSetting.openGameForLogin),
    reconnect: Duration(seconds: number(IntSetting.reconnectSeconds)),
    afterOtherLogin: Duration(seconds: number(IntSetting.otherLoginSeconds)),
    restartAfterStop: Duration(
      minutes: number(IntSetting.restartAfterStopMinutes),
    ),
  );

  Duration get shieldWarning =>
      Duration(minutes: number(IntSetting.shieldWarnMinutes));

  Map<String, Object> toJson() => {
    for (final s in BoolSetting.values) s.name: flag(s),
    for (final s in IntSetting.values) s.name: number(s),
    for (final s in ListSetting.values) s.name: list(s),
    for (final s in TargetSetting.values)
      s.name: {
        for (final MapEntry(:key, :value) in targets(s).entries) '$key': value,
      },
  };

  factory AccountSettings.fromJson(Map<String, Object?> json) {
    var settings = const AccountSettings();
    for (final s in BoolSetting.values) {
      if (json[s.name] case final bool value) {
        settings = settings.withFlag(s, value);
      }
    }
    for (final s in IntSetting.values) {
      if (json[s.name] case final num value) {
        settings = settings.withNumber(s, value.toInt());
      }
    }
    for (final s in ListSetting.values) {
      if (json[s.name] case final List<Object?> value) {
        settings = settings.withList(s, [
          for (final v in value)
            if (v is num) v.toInt(),
        ]);
      }
    }
    for (final s in TargetSetting.values) {
      if (json[s.name] case final Map<String, Object?> value) {
        settings = settings.withTargets(s, {
          for (final MapEntry(:key, :value) in value.entries)
            if ((int.tryParse(key), value) case (final k?, final num v))
              k: v.toInt(),
        });
      }
    }
    return settings;
  }

  @override
  List<Object?> get props => [toJson()];
}
