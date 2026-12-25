import '../../../core/tables/game_tables.dart';
import '../../../core/utils/coordinates.dart';
import '../../../core/utils/format.dart';
import '../domain/building_upgrade.dart';
import '../domain/cargo_value.dart';
import '../domain/entities/account_state.dart';
import '../domain/entities/hero_stages.dart';
import '../domain/entities/quests.dart';
import '../domain/entities/world.dart';
import '../domain/level_costs.dart';
import '../domain/research_upgrade.dart';
import '../domain/entities/lord_fate.dart';

abstract final class AccountStateTexts {
  static const allGroups = 'Tất cả';
  static const unknownGroup = 'Không rõ';

  static const _groups = {
    1: 'Nguyên liệu ghép',
    2: 'Nguyên liệu ghép',
    3: 'Sách / bản vẽ',
    4: 'Trang bị để ghép',
    5: 'Huy hiệu anh hùng',
    6: 'Vật phẩm dùng',
    7: 'Đồ để bán',
    8: 'Cổ vật',
    9: 'Mảnh cổ vật',
    10: 'Tiện ích',
    11: 'Tài nguyên',
    12: 'Tăng tốc',
    13: 'Điểm VIP',
    14: 'Khiên / chống do thám',
    15: 'Tăng cường quân',
    16: 'Tăng cường tài nguyên',
    17: 'Rương chọn',
    18: 'Rương nguyên liệu',
    19: 'Rương',
    20: 'Nguyên liệu',
    21: 'Mũ',
    22: 'Giáp',
    23: 'Quần',
    24: 'Vũ khí',
    25: 'Vũ khí phụ',
    26: 'Phụ kiện',
    27: 'Ngọc khảm',
    29: 'Đá cường hoá',
    30: 'Đồ thú cưng',
    32: 'Lễ hội',
    33: 'Lễ hội',
    35: 'Ảnh đại diện',
    37: 'Sự kiện',
    38: 'Khảo cổ',
    40: 'Mài sắc',
    41: 'Đúc lại',
  };

  static String resource(ResourceKind kind) => switch (kind) {
    ResourceKind.food => 'Lương thực',
    ResourceKind.stone => 'Đá',
    ResourceKind.wood => 'Gỗ',
    ResourceKind.ore => 'Quặng',
    ResourceKind.gold => 'Vàng',
    ResourceKind.anima => 'Hồn',
  };

  static String buff(Buff buff) =>
      buff.name ??
      switch (buff.kind) {
        BuffKind.shield => 'Khiên',
        BuffKind.antiScout => 'Chống do thám',
        BuffKind.other => 'Buff ${buff.buffId}',
      };

  static const _troopKinds = ['Bộ binh', 'Tầm xa', 'Kỵ binh', 'Công thành'];

  static String troopKind(int kind) =>
      kind < _troopKinds.length ? _troopKinds[kind] : 'Loại $kind';

  static String soldier(GameTables tables, int kind, int tier) =>
      tables.soldierNames[(kind, tier)] ?? '${troopKind(kind)} bậc $tier';

  static String research(GameTables tables, int id) =>
      tables.researchNames[id] ?? 'Nghiên cứu $id';

  static String researchGroup(GameTables tables, int group) =>
      tables.researchKindNames[group] ?? 'Nhóm $group';

  static String talent(GameTables tables, int id) =>
      tables.talentNames[id] ?? 'Thiên phú $id';

  static String familiar(GameTables tables, int id) =>
      tables.familiarNames[id] ?? 'Cộng Sự $id';

  static String hero(GameTables tables, int id) =>
      tables.heroNames[id] ?? 'Anh hùng $id';

  static String heroChapter(GameTables tables, int chapter) =>
      switch (tables.heroChapters[chapter]) {
        final name? => 'Chương $chapter ($name)',
        null => 'Chương $chapter',
      };

  static String heroStage(HeroStage stage) =>
      '${stageNumber(stage)} ${stage.name}';

  static String stageNumber(HeroStage stage) =>
      '${stage.chapter}-${stage.mode == HeroStages.eliteMode ? stage.index * 3 : stage.index}';

  // Elite runs left today; 255 = no limit
  static String eliteRuns(int used, int? limit) => switch (limit) {
    null => '$used',
    255 => 'Không giới hạn',
    final limit => '${limit - used < 0 ? 0 : limit - used} / $limit',
  };

  static String levelOf(int level, int? max) =>
      max == null ? '$level' : '$level / $max';

  // The bot's words
  static const _marchKinds = {
    0: 'Chờ',
    1: 'Trại',
    2: 'Thu Thập',
    3: 'Tiếp viện: đang chờ',
    4: 'Hợp quân: đang chờ',
    5: 'Quân tấn công: đang hành quân',
    6: 'Trại: đang hành quân',
    7: 'Thu thập: đang hành quân',
    8: 'Do thám: đang hành quân',
    9: 'Đội săn: đang săn',
    10: 'Tiếp viện: đang hành quân',
    11: 'Hợp quân: đang hành quân',
    12: 'Hợp quân tấn công',
    13: 'Viện trợ: đang hành quân',
    14: 'Quân tấn công: đang trở về',
    15: 'Trại: đang trở về',
    16: 'Thu thập: đang trở về',
    17: 'Hợp quân: đang trở về',
    18: 'Do thám: đang trở về',
    19: 'Đội săn: đang trở về',
    20: 'Tiếp viện: đang trở về',
    21: 'Viện trợ: đang trở về',
    22: 'Lãnh chúa: đang trở về',
    23: 'Quân tấn công: đang rút lui',
    24: 'Trại: đang rút lui',
    25: 'Thu thập: đang rút lui',
    26: 'Hợp quân: đang rút lui',
    27: 'Đội săn: đang rút lui',
    28: 'Bóng đá: đang hành quân',
    29: 'Bóng đá: đang trở về',
    30: 'Bóng đá: đang rút lui',
    34: 'Thu thập (Cõi ảo ảnh): đang hành quân',
    35: 'Thu thập (Cõi ảo ảnh)',
    36: 'Thu thập (Cõi ảo ảnh): đang trở về',
    37: 'Săn quái (Cõi ảo ảnh): đang hành quân',
    38: 'Săn quái (Cõi ảo ảnh): đang trở về',
    39: 'Săn quái (Cõi ảo ảnh): đang rút lui',
  };

  static String marchKind(int kind) => _marchKinds[kind] ?? 'Loại $kind';

  static String lordFate(LordFate fate, DateTime now) => switch (fate) {
    LordCaptive(:final captor, :final captorTag, :final endsAt) =>
      '[$captorTag]$captor giữ, hết ${shortDateTime(endsAt)}',
    LordReturning(:final at) when at.isAfter(now) =>
      'được thả, về ${shortDateTime(at)}',
    LordDead(:final until) when until.isAfter(now) =>
      'bị hành quyết, sống lại ${shortDateTime(until)}',
    _ => 'ở thành',
  };

  static String watchKind(int kind) => switch (kind) {
    8 => 'Bị do thám',
    5 => 'Bị tấn công',
    _ => 'Hành quân loại $kind',
  };

  static const _reportKinds = {
    0: 'Trận',
    1: 'Tài nguyên',
    2: 'Thu thập',
    3: 'Do thám',
    4: 'Trinh sát',
    5: 'Quái',
    8: 'Thú cưng',
  };

  static String reportKind(int kind) => _reportKinds[kind] ?? 'Loại $kind';

  static String combatResult(int? result) => switch (result) {
    0 => 'Tấn công thắng',
    1 => 'Tấn công thua',
    2 => 'Thủ thắng',
    3 => 'Thủ thua',
    null => notRead,
    _ => 'Kết quả $result',
  };

  static String monster(GameTables tables, int? id) => id == null
      ? 'Quái'
      : tables.monsterKinds[id]?.name ?? tables.monsterNames[id] ?? 'Quái $id';

  static const _guildRanks = {
    1: 'Cấp 1',
    2: 'Cấp 2',
    3: 'Cấp 3',
    4: 'Cấp 4',
    5: 'Trưởng bang',
  };

  static String guildRank(int rank) => _guildRanks[rank] ?? 'Hạng $rank';

  static String helpKind(int kind) => switch (kind) {
    0 => 'Nghiên cứu',
    1 => 'Xây dựng',
    2 => 'Xây dựng (hàng thuê)',
    _ => 'Loại $kind',
  };

  static String notice(GameTables tables, int kind) {
    final name = tables.noticeKinds[kind];
    if (name == null) return 'Loại $kind';
    return name.replaceFirst(RegExp('^E[Nn]otice_'), '');
  }

  static String mineResource(int pointKind) => switch (pointKind) {
    1 => 'Thực Phẩm',
    2 => 'Đá',
    3 => 'Quặng',
    4 => 'Gỗ',
    5 => 'Vàng',
    _ => 'mỏ $pointKind',
  };

  static String pointKind(int kind) => switch (kind) {
    1 => 'Mỏ lương thực',
    2 => 'Mỏ đá',
    3 => 'Mỏ quặng',
    4 => 'Mỏ gỗ',
    5 => 'Mỏ vàng',
    6 => 'Mỏ ngọc',
    7 => 'Mỏ đặc biệt',
    15 => 'Mỏ Đá Trăng',
    16 => 'Mỏ vật phẩm',
    8 => 'Thành',
    9 => 'Trại',
    10 => 'Quái',
    11 => 'Darknest',
    12 => 'Vật cản',
    14 => 'Darknest bang',
    _ => 'Ô loại $kind',
  };

  static String tileDetail(MapTile t, DateTime now) {
    final at = tileText(t.zone, t.point);
    final who = t.gatherer.isEmpty
        ? ''
        : ' · đang hái: ${guildName(t.gathererTag, t.gatherer)}';
    return switch (t.kind) {
      8 => 'Thành cấp ${t.level ?? '?'} · K${t.kingdom ?? '?'} · $at',
      10 =>
        'Cấp ${t.level ?? '?'} · máu ${t.health?.toStringAsFixed(0) ?? '?'}% · $at',
      _ when t.left != null =>
        'Cấp ${t.level ?? '?'} · còn ${thousands(t.leftAt(now))}$who · $at',
      _ => at,
    };
  }

  static String tileName(GameTables tables, MapTile t) => switch (t.kind) {
    8 => guildName(t.ownerTag, t.owner),
    10 => monster(tables, t.monster),
    _ => pointKind(t.kind),
  };

  static String guildName(String tag, String name) =>
      tag.isEmpty ? name : '[$tag] $name';

  static String building(GameTables tables, int buildId) =>
      tables.buildingNames[buildId] ?? 'Công trình $buildId';

  static String cargo(GameTables tables, CargoOffer offer) {
    final boxes = CargoValue.boxes(tables, offer);
    final total = boxes == null
        ? ''
        : '= ${thousands(boxes.$2)} ${resource(boxes.$1)}, ';
    final gain = CargoValue.gain(tables, offer);
    return 'đưa ${thousands(offer.payAmount)} '
        '${offer.pay == null ? 'tài nguyên lạ' : resource(offer.pay!)}, '
        'nhận ${item(tables, offer.item)} x${offer.count} '
        '(${total}lời x${gain.toStringAsFixed(2)})';
  }

  static String freeGift(FreeGift gift) => switch (gift) {
    FreeGift.market => 'rương miễn phí ở Cửa hàng',
    FreeGift.forge => 'quà Cửa Hàng Lò Rèn',
    FreeGift.relic => 'rương Cổ Vật miễn phí',
  };

  static String item(GameTables tables, int itemId) =>
      tables.itemNames[itemId] ?? 'Đồ $itemId';

  static String giftBox(GameTables tables, int boxId) =>
      tables.itemNames[boxId] ?? 'Hộp $boxId';

  static String group(GameTables tables, int itemId) {
    final kind = tables.itemKinds[itemId];
    if (kind == null) return unknownGroup;
    return _groups[kind] ?? 'Loại $kind';
  }

  // "+30 %" from 1/10 000; "—" when unread
  static String percent(int? value) {
    if (value == null) return notRead;
    final whole = value ~/ 100;
    final rest = value % 100;
    return '+${rest == 0 ? whole : (value / 100).toStringAsFixed(2)} %';
  }

  static String levelTime(int toLevel, LevelCost cost) =>
      '$toLevel · ${countdown(Duration(seconds: cost.seconds))}';

  static String levelCost(LevelCost cost) => amounts(LevelCosts.amounts(cost));

  static String amounts(Map<ResourceKind, int> amounts) => [
    for (final MapEntry(:key, :value) in amounts.entries)
      if (value > 0) '${resource(key)} ${thousands(value)}',
  ].join(' · ');

  static String upgradeMissing(GameTables tables, BuildingUpgrade upgrade) =>
      _missing([
        for (final (id, level) in upgrade.missingBuildings)
          '${building(tables, id)} cấp $level',
        ..._short(upgrade.missingResources),
        for (final MapEntry(key: id, value: count)
            in upgrade.missingItems.entries)
          '${item(tables, id)} ${thousands(count)}',
        if (upgrade.otherNeeds > 0) 'điều kiện khác',
      ]);

  static String researchMissing(
    GameTables tables,
    ResearchUpgrade upgrade,
  ) => _missing([
    if (upgrade.missingAcademy case final level?)
      '${building(tables, 10)} cấp $level',
    for (final (id, level) in upgrade.missingResearch)
      '${research(tables, id)} cấp $level',
    ..._short(upgrade.missingResources),
    for (final MapEntry(key: id, value: count) in upgrade.missingItems.entries)
      '${item(tables, id)} ${thousands(count)}',
    if (upgrade.missingMana > 0) 'Quặng Mana ${thousands(upgrade.missingMana)}',
  ]);

  static List<String> _short(Map<ResourceKind, int> missing) => [
    for (final MapEntry(:key, :value) in missing.entries)
      '${resource(key)} ${thousands(value)}',
  ];

  static String _missing(List<String> parts) =>
      parts.isEmpty ? 'Đủ' : parts.join(' · ');

  static String queue(BuildQueue queue) {
    final what = switch (queue.kind) {
      BuildQueueKind.construct => 'Xây',
      BuildQueueKind.deconstruct => 'Phá',
      BuildQueueKind.convert => 'Chuyển đổi',
      BuildQueueKind.none => 'Rảnh',
    };
    return '$what · xong: ${shortDateTime(queue.endsAt)}';
  }
}
