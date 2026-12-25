import '../../../../core/tables/game_tables.dart';
import '../../../../core/utils/format.dart';
import '../../../account_state/domain/entities/hero_stages.dart';
import '../../../account_state/presentation/account_state_texts.dart';
import '../../../autopilot/domain/hero_goals.dart';

abstract final class HeroNeedTexts {
  static String of(
    HeroNeed need,
    GameTables tables,
    int? lordLevel,
  ) => switch (need) {
    HeroNotOwned() => 'Chưa có anh hùng',
    HeroGoalReached() => 'Đã đạt mục tiêu',
    HeroLevelCapped(:final lordLevel) =>
      'Kẹt: cấp anh hùng không vượt cấp lãnh chúa ($lordLevel)',
    HeroLevelReady(:final target) => 'Lên cấp bằng kho EXP (tới $target)',
    HeroExpShort(:final target, :final pool, :final need) =>
      'Thiếu EXP lên cấp (tới $target): kho ${thousands(pool)} / '
          '${thousands(need)}, quét ải để thêm',
    HeroGearLevelShort(:final gear, :final level)
        when level > HeroGoals.levelCap(lordLevel) =>
      'Kẹt: ${AccountStateTexts.item(tables, gear)} cần anh hùng cấp $level, '
          'chờ lãnh chúa lên cấp',
    HeroGearLevelShort(:final gear, :final level) =>
      '${AccountStateTexts.item(tables, gear)} cần anh hùng cấp $level',
    HeroGearShort(:final gear, :final item, stage: null) =>
      'Kẹt: ${AccountStateTexts.item(tables, gear)}'
          '${gear == item ? '' : ' (${AccountStateTexts.item(tables, item)})'}'
          ' không rơi ở ải đã qua: tự đánh ải mới trong game',
    HeroGearShort(:final gear, :final item, :final stage?) =>
      'Cần ${AccountStateTexts.item(tables, gear)}'
          '${gear == item ? '' : ' (${AccountStateTexts.item(tables, item)})'}'
          ': quét ${_stage(stage)}',
    HeroRankReady(:final rank) => 'Đủ đồ, chờ thăng lên bậc $rank',
    HeroMedalsShort(:final have, :final need, stage: null) =>
      'Kẹt: huy chương $have / $need, chưa qua ải Ưu Việt nào rơi',
    HeroMedalsShort(:final have, :final need, :final stage?) =>
      'Huy chương $have / $need: quét ${_stage(stage)}',
    HeroStarReady(:final star) => 'Đủ huy chương, chờ lên $star sao',
  };

  static String _stage(HeroStage stage) =>
      '${stage.mode == HeroStages.eliteMode ? 'Ưu Việt' : 'Bình Thường'} '
      '${AccountStateTexts.heroStage(stage)}';
}
