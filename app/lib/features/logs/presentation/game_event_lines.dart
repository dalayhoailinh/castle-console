import '../../../core/tables/game_tables.dart';
import '../../../core/utils/coordinates.dart';
import '../../../core/utils/format.dart';
import '../../account_state/domain/entities/account_change.dart';
import '../../account_state/domain/entities/world.dart';
import '../../account_state/presentation/account_state_texts.dart';

String? describeGameEvent(AccountChange change, GameTables tables) {
  if (change case ArenaFought(:final stars, :final place, :final foughtToday)) {
    return 'Đấu Trường: ${stars > 0 ? 'thắng $stars sao' : 'thua'}, hạng $place, '
        'đã đánh $foughtToday / 5 hôm nay';
  }
  if (change case LabyrinthPlayed(
    :final hit,
    :final gems,
    :final item,
    :final count,
    :final blessed,
  )) {
    final what = switch (hit) {
      LabyrinthHit.hit => 'đánh trúng',
      LabyrinthHit.killed => 'hạ quái',
      LabyrinthHit.gemMonsterCame => 'quái Ngọc xuất hiện',
      LabyrinthHit.gemMonsterLeft => 'quái Ngọc bỏ đi',
      LabyrinthHit.gemMonsterDied => 'hạ quái Ngọc',
    };
    return 'Mê Hồn Trận: ${[what, if (gems > 0) '+${thousands(gems)} Ngọc', if (item != 0) '${AccountStateTexts.item(tables, item)} x$count', if (blessed > 0) 'được ban phước, còn $blessed lượt miễn phí'].join(', ')}';
  }
  if (change case TycoonChestOpened(
    :final chest,
    :final item,
    :final count,
    :final gems,
  )) {
    return 'Tài Phiệt Vương Quốc: rương ${chest + 1} có '
        '${AccountStateTexts.item(tables, item)} x$count'
        '${gems > 0 ? ', cả ba rương được ${thousands(gems)} Ngọc' : ''}';
  }
  if (change case ArenaRefused(:final fight, :final code)) {
    return 'Đấu Trường: server từ chối '
        '${fight ? 'trận đánh' : 'đội thủ'} (mã $code)';
  }
  if (change case FreeGiftTaken(:final gift, :final gems, :final items)) {
    final got = [
      if (gems > 0) '$gems Ngọc',
      for (final MapEntry(key: item, value: n) in items.entries)
        '${AccountStateTexts.item(tables, item)} x$n',
    ].join(', ');
    return 'Đã nhận ${AccountStateTexts.freeGift(gift)}'
        '${got.isEmpty ? '' : ': $got'}';
  }
  if (change case ResearchStarted(:final id, :final level, :final seconds)) {
    return 'Nghiên cứu ${AccountStateTexts.research(tables, id)} cấp $level: '
        '${seconds == 0 ? 'xong ngay' : 'còn ${countdown(Duration(seconds: seconds))}'}';
  }
  if (change case ReportReceived(:final report)
      when report.kind == ReportKind.monster) {
    final before = report.healthBefore;
    final after = report.healthAfter;
    final max = report.healthMax;
    if (before == null || after == null || max == null || max == 0) {
      return null;
    }
    final name = AccountStateTexts.monster(tables, report.monsterId);
    if (after == 0) {
      return 'Đã tiêu diệt quái: $name (${tileText(report.zone, report.point)})';
    }
    String percent(int hp) => (hp * 100 / max).toStringAsFixed(2);
    return 'Đã đánh quái $name, máu còn lại: ${percent(after)}%, '
        'sát thương gây ra: ${percent(before - after)}%';
  }
  return null;
}
