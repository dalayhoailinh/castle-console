import '../../../core/tables/game_tables.dart';
import '../../../core/utils/coordinates.dart';
import '../../../core/utils/format.dart';
import '../../account_state/domain/entities/adventure.dart';
import '../../account_state/domain/entities/hero.dart';
import '../../account_state/domain/map_scan.dart';
import '../../account_state/presentation/account_state_texts.dart';
import '../../account_state/presentation/adventure_texts.dart';
import '../domain/hunt_planner.dart';
import '../domain/maintenance_shield.dart';
import '../../settings/presentation/settings_texts.dart';
import '../domain/entities/intent.dart';

abstract final class AutopilotTexts {
  static String action(
    GameTables tables,
    AutoAction action,
  ) => switch (action) {
    WearGearAction(:final item) =>
      'đổi trang bị ${AccountStateTexts.item(tables, item)}',
    ChatAction(:final text) => 'gửi lên chat bang: "$text"',
    UseItemAction(:final itemId, :final quantity) =>
      'dùng ${AccountStateTexts.item(tables, itemId)} x$quantity',
    RecallAction(:final slot) => 'rút đạo quân ô $slot',
    FestLoadAction() => 'tải bảng nhiệm vụ Đại Hội Bang Phái',
    FamiliarTrainAction(:final familiar, :final heroes) =>
      'huấn luyện ${AccountStateTexts.familiar(tables, familiar)} với ${heroes.length} anh hùng',
    FamiliarDoneAction(:final familiar) =>
      'hoàn tất huấn luyện ${AccountStateTexts.familiar(tables, familiar)}',
    PactCraftAction(:final item, :final count, :final boxes) =>
      'hợp nhất $count ${AccountStateTexts.item(tables, item)}'
          '${boxes.isEmpty ? '' : ', dùng từ túi ${_boxes(tables, boxes)}'}',
    HeroFreeDrawAction() => 'dùng lượt thuê anh hùng miễn phí',
    FamiliarPromoteAction(:final familiar) =>
      'thăng hạng ${AccountStateTexts.familiar(tables, familiar)}',
    FamiliarSkillAction(:final familiar, :final skill) =>
      'dùng kỹ năng "${tables.petSkills[skill]?.name ?? 'mã $skill'}" của '
          '${AccountStateTexts.familiar(tables, familiar)}',
    HeroWearAction(:final hero, :final item) =>
      'trang bị ${AccountStateTexts.item(tables, item)} cho '
          '${AccountStateTexts.hero(tables, hero)}',
    GearCombineAction(:final item) =>
      'ghép ${AccountStateTexts.item(tables, item)}',
    HeroUpAction(:final kind, :final hero) =>
      '${switch (kind) {
        HeroUp.rank => 'thăng hạng',
        HeroUp.star => 'nâng sao',
        HeroUp.hire => 'thuê',
        HeroUp.freeRank => 'hoàn tất miễn phí thăng hạng',
        HeroUp.freeStar => 'hoàn tất miễn phí nâng sao',
      }} ${AccountStateTexts.hero(tables, hero)}',
    HeroLevelUpAction(:final hero, :final exp) =>
      'lên cấp ${AccountStateTexts.hero(tables, hero)} '
          '(${thousands(exp)} EXP từ kho)',
    SweepStageAction(:final kind, :final mode, :final point) =>
      'quét ải ${mode == 2 ? 'Ưu Việt' : 'Bình Thường'} '
          '${switch (tables.heroStages[(mode, point)]) {
            final stage? => AccountStateTexts.heroStage(stage),
            null => 'điểm $point',
          }} (${kind == 2 ? 'tới 10 lần' : '1 lần'})',
    OpenPactAction(:final item, :final count) =>
      'mở ${thousands(count)} ${AccountStateTexts.item(tables, item)}',
    FestTakeAction(:final kind, :final slot) =>
      'nhận nhiệm vụ Đại Hội Bang Phái ${kind == 1 ? '(cá nhân) ' : ''}'
          '"${tables.festMissions[slot.key]?.name ?? 'mã ${slot.key}'}", '
          'mục tiêu ${thousands(tables.festMissions[slot.key]?.target(slot.difficulty))}, '
          '${tables.festMissions[slot.key]?.pointsAt(slot.difficulty) ?? 0} điểm',
    FestFinishAction(:final key) =>
      'hoàn tất nhiệm vụ Đại Hội Bang Phái "${tables.festMissions[key]?.name ?? 'mã $key'}"',
    WithdrawAction(:final slot) =>
      'dùng Rút quân cho đạo quân ô $slot (đang đi, chưa tới nơi)',
    AskHelpAction(:final kind) =>
      'xin bang giúp (${AccountStateTexts.helpKind(kind)})',
    HelpOthersAction(:final serials) =>
      'giúp ${serials.length} yêu cầu trong bang',
    LoadGiftsAction() => 'tải danh sách quà bang',
    OpenGiftAction(:final serial) => 'mở hộp quà bang số $serial',
    OpenAllGiftsAction() => 'mở tất cả quà bang',
    DeleteGiftsAction() => 'xoá các hộp quà bang đã mở',
    DeleteBoughtGiftAction(:final serial) =>
      'xoá hộp quà bang số $serial ở trang Mua',
    UpgradeBuildingAction(
      :final x,
      :final y,
      :final buildId,
      :final toLevel,
      :final boxes,
    ) =>
      'nâng ${AccountStateTexts.building(tables, buildId)} ($x, $y) lên cấp $toLevel'
          '${boxes.isEmpty ? '' : ', dùng từ túi ${_boxes(tables, boxes)}'}',
    RentQueueAction(:final times, :final gems) =>
      'thuê hàng xây 2 thêm ${times * 48} giờ (${thousands(gems)} Ngọc)',
    UpgradeFurnitureAction(:final x, :final y, :final buildId, :final level) =>
      'nâng nội thất ${AccountStateTexts.building(tables, buildId)} ($x, $y) lên cấp $level (Tự nâng cấp)',
    TrainAction(:final kind, :final tier, :final count, :final boxes) =>
      'luyện ${thousands(count)} ${AccountStateTexts.soldier(tables, kind, tier)}'
          '${boxes.isEmpty ? '' : ', dùng từ túi ${_boxes(tables, boxes)}'}',
    SanctuaryReviveAction() => 'hồi phục tức thì lính ở Thánh Đường',
    SanctuaryHealAction(:final troops) =>
      'hồi phục ${thousands(troops.values.fold<int>(0, (a, b) => a + b))} lính ở Thánh Đường bằng Thần Lực',
    TakeAidAction() => 'nhận tài nguyên viện trợ',
    HealAction(:final troops, :final boxes) =>
      'chữa ${thousands(troops.values.fold<int>(0, (a, b) => a + b))} lính'
          '${boxes.isEmpty ? '' : ', dùng từ túi ${_boxes(tables, boxes)}'}',
    ResearchAction(:final id, :final level, :final boxes) =>
      'nghiên cứu ${AccountStateTexts.research(tables, id)} lên cấp $level'
          '${boxes.isEmpty ? '' : ', dùng từ túi ${_boxes(tables, boxes)}'}',
    TechnolabeAction(:final id, :final level) =>
      'dùng Technolabe: ${AccountStateTexts.research(tables, id)} lên cấp $level ngay',
    CargoTradeAction(:final slot, :final offer, :final boxes) =>
      'đổi Thuyền Hàng ô ${slot + 1}: ${AccountStateTexts.cargo(tables, offer)}'
          '${boxes.isEmpty ? '' : ', dùng từ túi ${_boxes(tables, boxes)}'}',
    TalentAction(:final adds) =>
      'cộng điểm năng lực: ${[for (final MapEntry(key: id, value: n) in adds.entries) '${AccountStateTexts.talent(tables, id)} +$n'].join(', ')}',
    BuyItemAction(:final item, :final count, :final price, :final coins) =>
      'mua $count ${AccountStateTexts.item(tables, item)} bằng ${thousands(price)} '
          '${coins ? 'Xu Bang hội' : 'Ngọc'}',
    GatherAction(
      :final zone,
      :final point,
      :final troops,
      :final mineKind,
      :final level,
      :final amount,
      :final inRealm,
    ) =>
      'thu thập ${AccountStateTexts.mineResource(mineKind)} (cấp $level / số lượng: $amount) '
          '(${inRealm ? 'Cõi ảo ảnh ${realmTileText(zone, point)}' : tileText(zone, point)}), '
          '${thousands(troops.values.fold<int>(0, (a, b) => a + b))} lính',
    HuntAction(
      :final zone,
      :final point,
      :final level,
      :final monsterId,
      :final health,
    ) =>
      'săn quái ${AccountStateTexts.monster(tables, monsterId)}, cấp $level, '
          'máu ${health.toStringAsFixed(2)}% (${tileText(zone, point)})',
    RealmSummonAction(:final monsterId, :final level) =>
      'triệu hồi ${AccountStateTexts.monster(tables, monsterId)} cấp $level (Cõi ảo ảnh)',
    RealmHitAction(:final monsterId, :final level, :final health) =>
      'săn quái ${AccountStateTexts.monster(tables, monsterId)}, cấp $level, '
          'máu ${health.toStringAsFixed(2)}% (Cõi ảo ảnh)',
    ScanMapAction(:final zone, :final point, :final factor) =>
      'quét bản đồ quanh thành (${MapScan.square(zone, point, factor).length} lần xin)',
    QuestAction(:final kind, :final index, :final start) =>
      '${start ? 'bắt đầu' : 'nhận thưởng'} ${_quests(kind)} số $index',
    LoadQuestsAction(:final kind) => 'tải lại danh sách ${_quests(kind)}',
    VipBoxAction(:final box) => 'nhận rương nhiệm vụ VIP số ${box + 1}',
    AdventureStartAction(:final kind, :final point, :final choice) =>
      'làm nhiệm vụ Phiêu Lưu: ${AdventureTexts.kind(kind)}'
          '${_adventureChoice(kind, point, choice)}',
    AdventureAttackAction(:final soldiers) =>
      'đánh Bao Vây Pháo Đài với '
          '${soldiers.values.fold(0, (a, b) => a + b)} lính',
    AdventureHuntAction() => 'đánh hoa quái Khe Tối bằng tướng',
    AdventureRewardAction(:final kind) =>
      'nhận thưởng nhiệm vụ Phiêu Lưu: ${AdventureTexts.kind(kind)}',
    AdventureLevelAction(:final level) =>
      'nhận thưởng cấp Phiêu Lưu $level (lên cấp ${level + 1})',
    AdventureRefillAction() => 'xin nhiệm vụ Phiêu Lưu mới',
    MysteryBoxAction() => 'nhận Rương Kỳ Bí',
    ArenaRefreshAction() => 'tải danh sách đối thủ Đấu Trường',
    ArenaPrizeAction() => 'nhận Ngọc Đấu Trường',
    ArenaDefenseAction(:final heroes) =>
      'đặt đội thủ Đấu Trường: ${[for (final h in heroes) AccountStateTexts.hero(tables, h)].join(', ')}',
    ArenaFightAction(:final name, :final place, :final heroes) =>
      'đánh Đấu Trường: $name (hạng $place) bằng ${[for (final h in heroes) AccountStateTexts.hero(tables, h)].join(', ')}',
    FreeGiftAction(:final gift) => 'nhận ${AccountStateTexts.freeGift(gift)}',
    DailyPointsAction() => 'nhận điểm nhiệm vụ hằng ngày',
    SignInAction() => 'nhận quà đăng nhập hằng ngày (chào mừng trở lại)',
    EmojiAction() => 'gửi biểu tượng cảm xúc lên chat bang',
    SpeedupAction(:final items) =>
      'dùng tăng tốc ${[for (final MapEntry(key: item, value: n) in items.entries) '${AccountStateTexts.item(tables, item)} x$n'].join(', ')}',
    MarkMailsReadAction(:final ids) => 'đánh dấu đã đọc ${ids.length} thư',
    ShelterAction(:final slot) =>
      slot == null ? 'gọi lính trú ẩn về' : 'đưa Anh Hùng và 1 lính vào trú ẩn',
    LabyrinthAction(:final mode, :final run) =>
      run
          ? 'đi Mê Hồn Trận${mode == 0 ? ' Ưu Việt' : ''} [ dùng lượt miễn phí ]'
          : 'mở Mê Hồn Trận',
    TycoonChestAction(:final chest) =>
      'mở rương ${chest + 1} / 3 của Tài Phiệt Vương Quốc',
    TycoonAction(:final roll) =>
      roll
          ? 'chơi Tài Phiệt Vương Quốc [ dùng lượt miễn phí ]'
          : 'mở bảng Tài Phiệt Vương Quốc',
    TreasuryAction(:final gems) =>
      gems == 0
          ? 'nhận ngọc từ Kho Báu'
          : 'gửi ${thousands(gems)} Ngọc vào Kho Báu (30 ngày)',
  };

  static String why(GameTables tables, Why why) => switch (why) {
    ThreatComing(:final lineKind, :final left) =>
      '${_line(lineKind)} đang tới, còn ${left.inSeconds} s',
    AlwaysOnMissing() => 'đang không có (cài đặt: luôn bật)',
    MaintenanceComing(:final start, :final end) =>
      'bảo trì ${clockTime(start.toLocal())}–${clockTime(end.toLocal())}: '
          'khiên phải còn tới ${MaintenanceShield.margin.inMinutes} phút sau',
    EndingSoon(:final left, :final redeployMinutes) =>
      'còn ${left.inMinutes} phút (thay khi còn ~$redeployMinutes phút)',
    QueueRunning(:final helpKind) =>
      '${AccountStateTexts.helpKind(helpKind)} đang chạy',
    OthersAsking(:final count, :final slow) =>
      '$count yêu cầu xin giúp${slow ? ' (thanh xu giúp đỡ đầy: gửi chậm)' : ''}',
    GiftsUnknown() => 'chưa biết có quà bang nào',
    GiftWaiting(:final sender) =>
      sender.isEmpty ? 'quà chưa mở' : 'quà chưa mở của $sender',
    GiftsWaiting(:final count) => '$count hộp quà bang chưa mở',
    GiftsDone(:final count) => '$count hộp quà bang đã mở hoặc hết hạn',
    UpgradeReady(:final seconds, :final fromBag) =>
      'hàng xây rảnh, đủ ${fromBag ? 'tài nguyên (kho + túi)' : 'tài nguyên'} và điều kiện '
          '(thời gian gốc ${countdown(Duration(seconds: seconds))})',
    QueueRentNeeded(:final seconds) =>
      'hàng 1 bận, hàng 2 hết hạn; có việc xây ${countdown(Duration(seconds: seconds))} chờ',
    FurnitureShort(:final done, :final open, :final cost) =>
      'nội thất mới đủ $done/$open ô, game bắt đủ mới cho nâng nhà; '
          'kho đủ ${cost.isEmpty ? 'giá 0 (chỉ xây ô mới)' : AccountStateTexts.amounts(cost)}',
    ResearchReady(:final seconds, :final fromBag) =>
      'hàng nghiên cứu rảnh, đủ ${fromBag ? 'tài nguyên (kho + túi)' : 'tài nguyên'} '
          '(thời gian gốc ${countdown(Duration(seconds: seconds))})',
    TechnolabeReady(:final level, :final top, :final power) =>
      'cấp $level / $top, sức mạnh ${thousands(power)}',
    CargoOffered(:final stars) => 'vật phẩm $stars sao hợp cài đặt',
    TalentPointsFree(:final points) => 'còn $points điểm năng lực',
    MineContested(:final rival) => '$rival đang hành quân tới mỏ',
    ShelterWanted(:final always) =>
      always ? 'cài đặt: luôn trú ẩn' : 'địch đang tấn công tới',
    AttackOver() => 'đợt tấn công đã qua',
    TroopsShort(:final owned, :final target, :final fromBag) =>
      'doanh trại rảnh, đang có ${thousands(owned)} / mục tiêu ${thousands(target)}'
          '${fromBag ? ' (kho + túi)' : ''}',
    SanctuaryWaiting(:final count, :final power) =>
      '${thousands(count)} lính đang chờ'
          '${power == null ? '' : ', có ${thousands(power)} Thần Lực'}',
    AidWaiting() => 'viện trợ sau khi thủ thua chưa nhận',
    TroopsInjured(:final count, :final fromBag) =>
      '${thousands(count)} lính bị thương, bệnh xá rảnh${fromBag ? ' (kho + túi)' : ''}',
    MaterialShort(
      :final buildId,
      :final toLevel,
      :final item,
      :final short,
      :final buying,
    ) =>
      'nâng ${AccountStateTexts.building(tables, buildId)} lên cấp $toLevel còn thiếu '
          '${thousands(short)} ${AccountStateTexts.item(tables, item)} (mua sỉ ${thousands(buying)})',
    BagItem(:final vip) => vip ? 'điểm VIP trong túi' : 'rương trong túi',
    DailyGatherShort(:final need) =>
      'nhiệm vụ hằng ngày còn thiếu ${thousands(need)}, chỉ đi đủ mức đó',
    MineFree(:final loadKnown) =>
      loadKnown
          ? 'mỏ trống gần thành'
          : 'mỏ trống gần thành; chưa đo được sức chở nên chuyến đầu chở ít',
    EnergyReady(:final points) => 'năng lượng ${thousands(points)}',
    EnergyLow(:final points) =>
      'năng lượng còn ${thousands(points)}, quái đang đánh chưa chết',
    MonsterAlive() => 'quái đang đánh chưa chết',
    RealmMonsterGone() =>
      'quái trong Cõi ảo ảnh đã chết hoặc chưa đúng quái chọn',

    BeforeGathering() => 'trước khi đi thu thập',
    BeforeHunting() => 'trước khi săn quái',
    GearFree() => 'không còn việc nào cần đồ riêng',
    GearIdle(:final set) =>
      'nhàn rỗi: bộ "${SettingsTexts.idleGearSets.elementAtOrNull(set) ?? set}"',
    MapStale() => 'bản đồ chưa quét hoặc đã cũ',
    SlotFree(:final free) => '$free ô đạo quân trống',
    QuestWaiting(:final kind, :final left) =>
      'không có ${_quests(kind)} nào đang chạy, còn $left nhiệm vụ',
    QuestDone(:final kind, :final byVip) =>
      byVip
          ? 'VIP đủ cấp: ${_quests(kind)} xong ngay, không phải chờ'
          : '${_quests(kind)} đã hết giờ',
    QuestsRefresh(:final kind) => 'tới giờ làm mới ${_quests(kind)}',
    VipBoxReady(:final box, :final boxes) =>
      'đã qua 1 giờ từ rương trước (rương $box / $boxes hôm nay)',
    AdventureQuestReady() => 'nhiệm vụ chưa làm, đang đúng giờ',
    AdventureNeedsTroops(:final needed, :final home) =>
      'nhiệm vụ Phiêu Lưu cần ${thousands(needed)} lính trong thành, đang có ${thousands(home)}',
    AdventureQuestDone() => 'nhiệm vụ đã xong, chưa nhận thưởng',
    AdventureLevelReady(:final done, :final needed) =>
      'đã xong $done / $needed nhiệm vụ của cấp',
    AdventureRefillDue() => 'đã qua giờ server thêm nhiệm vụ',
    MysteryBoxReady(:final opened) =>
      'tới giờ mở rương (đã mở $opened rương hôm nay)',
    TreasuryReady(:final gems, :final matured) =>
      matured
          ? 'Kho Báu đã đủ ngày'
          : 'Kho Báu trống, đang có ${thousands(gems)} Ngọc',
    LabyrinthBlessing(:final left) => 'được ban phước, còn $left lượt miễn phí',
    TycoonChestWaiting() => 'đang ở ô rương, mở xong mới tung tiếp được',
    FreePlay(:final forQuest) =>
      forQuest
          ? 'lượt miễn phí hôm nay chưa dùng, nhiệm vụ hằng ngày cần'
          : 'lượt miễn phí hôm nay chưa dùng',
    QueueSlow(:final type, :final left) =>
      '${switch (type) {
        1 => 'xây dựng',
        2 => 'luyện lính',
        _ => 'nghiên cứu',
      }} còn ${countdown(left)}',
    MailsUnread(:final count) => '$count thư chưa đọc',
    BoostOver(:final effect) =>
      'hết ${switch (effect) {
        242 => 'tăng cường thực phẩm',
        243 => 'tăng cường đá',
        244 => 'tăng cường gỗ',
        245 => 'tăng cường quặng',
        246 => 'tăng cường vàng',
        254 => 'tăng cường thu thập',
        _ => 'giảm lương thực nuôi quân',
      }}',
    DailyQuestOpen(:final quest) => 'nhiệm vụ hằng ngày "$quest" chưa xong',
    DailyQuestOver(:final quest) => 'nhiệm vụ hằng ngày "$quest" đã xong',
    FreeGiftReady() => 'quà miễn phí hôm nay chưa nhận',
    ArenaGemsWaiting(:final gems) => 'có $gems Ngọc chờ nhận',
    ArenaNotOpened() => 'mở danh sách đối thủ như game, trước khi đánh',
    ArenaDefenseOutdated() => 'đội thủ khác 5 anh hùng hợp chủ đề / mạnh nhất',
    ArenaLostLast() => 'trận trước thua, tìm đối thủ mới',
    ArenaTargetsStronger(:final ours) =>
      'cả 3 đối thủ mạnh hơn đội mình (ước lượng $ours)',
    ArenaFightReady(:final fought, :final ours, :final theirs) =>
      'đã đánh $fought / 5 hôm nay, đội mình $ours, đối thủ $theirs (ước lượng)',
    SignInReady(:final total) => 'hôm nay chưa nhận (đã nhận $total ngày)',
    DailyDone(:final count, :final points) =>
      '$count nhiệm vụ đã xong, đang có $points / 100 điểm',
    PactInBag() => 'có Khế Ước trong túi',
    PactWorkshopIdle() => 'xưởng Khế Ước đang rảnh',
    FamiliarIdle() => 'chỗ huấn luyện Cộng Sự đang rảnh',
    FamiliarTrainingOver() => 'đã hết giờ huấn luyện',
    StageChosen() => 'chương tùy chọn',
    HeroLevelWanted(
      :final hero,
      :final level,
      :final target,
      :final pool,
      :final need,
    ) =>
      '${AccountStateTexts.hero(tables, hero)} cấp $level / $target, '
          'kho EXP ${thousands(pool)} / ${thousands(need)}',
    SkillReady() => 'hết hồi chiêu',
    FamiliarPromoteReady(:final souls, :final need) =>
      'đủ cấp, Cổ Vật $souls / $need',
    FreeDrawReady(:final used) =>
      'lượt miễn phí ${used + 1} / ${HeroGacha.freePerDay} hôm nay',
    GearInBag(:final item) =>
      'đã có ${AccountStateTexts.item(tables, item)} trong túi',
    HeroGearReady(:final rank) => 'đủ 6 món của bậc $rank',
    HeroQueueAlmostDone(:final freeMinutes) =>
      'còn dưới $freeMinutes phút: được hoàn tất miễn phí',
    MedalsWanted(:final hero, :final have, :final need) =>
      'huy chương ${AccountStateTexts.hero(tables, hero)}: $have / $need',
    TrophyWanted(:final hero, :final gear, :final item) =>
      '${AccountStateTexts.hero(tables, hero)} còn thiếu '
          '${AccountStateTexts.item(tables, gear)}'
          '${gear == item ? '' : ' (cần ${AccountStateTexts.item(tables, item)})'}',
    FestBoardDue(:final first) =>
      first ? 'chưa có bảng nhiệm vụ' : 'làm mới bảng nhiệm vụ mỗi 20 phút',
    FestTurnFree(:final turns, :final points) =>
      'còn $turns lượt, nhiệm vụ $points điểm hợp bảng loại nhiệm vụ',
    FestMissionDone() => 'nhiệm vụ đã đủ tiến độ',
    VipWanted(:final level, :final target) =>
      'VIP $level, cài đặt mua điểm VIP tới cấp $target',
    CoinsOver(:final coins, :final max) =>
      'Xu Bang hội ${thousands(coins)} quá mức tối đa ${thousands(max)}',
  };

  static String _boxes(GameTables tables, List<(int, int)> boxes) => [
    for (final (item, count) in boxes)
      '${AccountStateTexts.item(tables, item)} x$count',
  ].join(', ');

  static String _adventureChoice(AdventureKind kind, int point, int choice) =>
      switch (kind) {
        AdventureKind.deliver => ' (lính số ${point + 1})',
        AdventureKind.conch => ' (chọn ô ${choice + 1})',
        AdventureKind.treasure => ' (ô ${point + 1})',
        _ => '',
      };

  static String _quests(int kind) =>
      kind == 1 ? 'nhiệm vụ quản trị' : 'nhiệm vụ bang hội';

  static String blocked(Blocked blocked) => switch (blocked) {
    NoneInBag(:final cover) =>
      'túi hết ${switch (cover) {
        Cover.shield => 'khiên',
        Cover.antiScout => 'chống do thám',
        Cover.withdraw => 'Rút quân (và không được mua)',
      }}',
    CoverUnknown() => 'chưa nhận được túi đồ hoặc trạng thái khiên từ server',
    HoldingPrisoners(:final count) =>
      'đang giữ $count tù binh (cài đặt: không bật khiên khi có tù binh)',
    NoMineNear() => 'không thấy mỏ trống hợp cài đặt quanh thành',
    NoTroopsHome() => 'trong thành hết lính',
    LostTooOften(:final kind, :final losses) =>
      '${AdventureTexts.kind(kind)} đã thua $losses lần: thôi tới khi có nhiệm vụ mới',
    NoMonsterNear() => 'không thấy quái hợp cài đặt quanh thành',
    HuntResearchMissing(:final level) =>
      'chưa nghiên cứu Săn Quái vật cấp $level',
    NoHeroes() =>
      'chưa có đội anh hùng (chưa chọn, hoặc chưa tải danh sách anh hùng)',
    TooStrong(:final hits, :final cost, :final available) =>
      'dự đoán combo: quái gần nhất cần ${hits == null ? 'hơn ${HuntPlanner.maxHits}' : '$hits'} '
          'đòn (~${thousands(cost)} năng lượng), mới có ${thousands(available)}',
    DailyTargetDone(:final kills) =>
      'đã đạt mục tiêu hạ gục mỗi ngày ($kills lần hạ gục); sẽ săn tiếp sau lần đặt lại hằng ngày',
  };

  static String _line(int kind) => switch (kind) {
    5 => 'địch tấn công',
    8 => 'địch do thám',
    _ => 'tập kích',
  };
}
