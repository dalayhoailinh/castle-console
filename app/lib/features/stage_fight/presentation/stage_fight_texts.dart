import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/entities/hero_stages.dart';
import '../../account_state/presentation/account_state_texts.dart';
import '../domain/entities/fight.dart';
import '../domain/hero_ladder.dart';
import '../domain/ladder_climb.dart';
import '../domain/stage_search.dart';

abstract final class StageFightTexts {
  static const allPassed =
      'Hết ải kế của chương đã chọn (đã qua hết, hoặc Ưu Việt chờ qua thêm '
      'ải Bình Thường)';

  static const _rungs = [
    'giữ nguyên',
    'lên cấp tối đa',
    'lên cấp, mặc đồ lấy được',
    'lên cấp, mặc đồ, +1 sao',
    'lên cấp, mặc đồ, +1 sao, thuê tướng',
  ];

  static String searching(HeroStage at) =>
      '${stage(at)}: đang dò mọi đội ở nấc 4 (${_rungs.last})';

  static String tried(GameTables tables, RungTry tried) {
    final head = '${stage(tried.stage)} nấc ${tried.rung}';
    final best = tried.best;
    if (best == null) return '$head: không đội nào thắng';
    final wins = 'tốt nhất thắng ${best.wins} / ${best.seeds}';
    return tried.passed == null
        ? '$head chưa đạt ($wins)'
        : '$head đạt ($wins)';
  }

  static String chose(LadderPick pick) =>
      'Chọn nấc ${pick.rung} (${_rungs[pick.rung]}), ${days(pick.days)}';

  static String rung(GameTables tables, RungTry tried) {
    final head =
        '${stage(tried.stage)} nấc ${tried.rung} (${_rungs[tried.rung]})';
    final best = tried.best;
    if (best == null) return '$head: không có đội';
    const need = HeroLadder.winsNeededOfTen;
    final top =
        'đội tốt nhất ${team(tables, best.team)} thắng ${best.wins} / '
        '${best.seeds}${best.winsWithTimedUltras ? ' khi dò lúc bấm tuyệt kỹ' : ''}';
    final passed = tried.passed;
    if (passed == null) {
      return best.wins >= need
          ? '$head: $top, đã thua ở sức này'
          : '$head: $top, chưa đạt $need / ${best.seeds}';
    }
    return '$head: $top; chọn ${team(tables, passed.team)} thắng '
        '${passed.wins} / ${passed.seeds}, ${days(tried.days)}';
  }

  static String picked(GameTables tables, HeroStage target, LadderPick pick) {
    final head =
        '${stage(target)}: chọn nấc ${pick.rung}, đội '
        '${team(tables, pick.goal.team)} thắng ${pick.wins} / '
        '${HeroLadder.seeds}';
    final cut = pick.dropped.isEmpty
        ? ''
        : '; gỡ bớt ${pick.dropped.map((d) => '${AccountStateTexts.hero(tables, d.$1)} ${_parts[d.$2]}').join(', ')}';
    final steps = pick.goal.steps;
    final way = pick.through.isEmpty
        ? ''
        : '; cần qua ${pick.through.length} ải chưa qua (tới '
              '${stage(pick.through.last)}) để lấy đồ';
    if (steps.isEmpty && way.isEmpty) return '$head$cut: đi đánh';
    return '$head, ${days(pick.days)}$cut$way; cần '
        '${steps.map((s) => step(tables, s)).join(', ')}: nâng xong thì đánh';
  }

  static String swapping(HeroStage aim, HeroStage other) =>
      '${stage(aim)} kẹt, thử ${stage(other)}';

  static String swapped(HeroStage aim, HeroStage other) =>
      '${stage(aim)} kẹt (cả 5 nấc): đánh ${stage(other)} trước, '
      'lãnh chúa lên cấp thì quay lại';

  static String onTheWay(HeroStage aim, HeroStage way) =>
      '${stage(aim)} cần đồ rơi ở ải chưa qua: đánh ${stage(way)} trước';

  static const _parts = {
    HeroPart.star: 'sao',
    HeroPart.gear: 'đồ',
    HeroPart.level: 'cấp',
  };

  static String lordShort(HeroStage aim, HeroStage? other) => other != null
      ? '${stage(aim)} và ${stage(other)} cần nhau (đồ của ải này rơi sau ải '
            'kia, cả hai chưa thắng nổi): chờ lãnh chúa lên cấp'
      : 'Kẹt: cả 5 nấc không đội nào thắng ${HeroLadder.winsNeededOfTen} / '
            '${HeroLadder.seeds}, chờ lãnh chúa lên cấp; tạm nâng đội tốt nhất';

  static String days(double days) => days == 0
      ? 'không tốn STA'
      : '~${days.toStringAsFixed(1).replaceAll('.', ',')} ngày STA';

  static String stage(HeroStage stage) =>
      '${stage.mode == HeroStages.eliteMode ? 'Ưu Việt' : 'Bình Thường'} '
      '${AccountStateTexts.heroStage(stage)}';

  static String team(GameTables tables, List<int> ids) =>
      ids.map((id) => AccountStateTexts.hero(tables, id)).join(', ');

  static String step(GameTables tables, SearchStep step) {
    final hero = AccountStateTexts.hero(tables, step.hero);
    return switch (step.kind) {
      UpgradeKind.gear =>
        step.form.geared
            ? '$hero đủ đồ bậc ${step.form.rank}'
            : '$hero bậc ${step.form.rank}, ${_pieces(step.form.mask)} / 6 món',
      UpgradeKind.star => '$hero lên ${step.form.star} sao',
      UpgradeKind.level => '$hero lên cấp ${step.form.level}',
      UpgradeKind.hire => 'thuê $hero',
    };
  }

  static int _pieces(int mask) => [
    for (var i = 0; i < 6; i++)
      if (mask >> i & 1 == 1) i,
  ].length;

  static String dryRun(GameTables tables, HeroStage target, SearchGoal goal) =>
      '[Thử, chưa gửi] Đánh ${stage(target)} với ${team(tables, goal.team)}';

  static String entering(
    GameTables tables,
    HeroStage target,
    SearchGoal goal,
  ) => 'Vào ${stage(target)} với ${team(tables, goal.team)}';

  static String fighting(
    GameTables tables,
    HeroStage target,
    FightResult result,
    Duration wait, {
    bool timed = false,
  }) =>
      '${stage(target)}: với seed của server mô phỏng '
      '${result.isWin ? 'thắng ${result.stars} sao' : 'thua'}'
      '${timed ? ' (đã dò lúc bấm tuyệt kỹ)' : ''}, '
      'gửi kết quả sau ${wait.inSeconds} giây';

  static String result(GameTables tables, HeroStage target, int stars) =>
      stars > 0
      ? 'Qua ${stage(target)}: $stars sao'
      : 'Thua ${stage(target)}: thử đội khác trong bảng hoặc nâng thêm';

  static String refused(GameTables tables, HeroStage target, int? code) =>
      'Server không cho vào ${stage(target)}'
      '${code == null ? '' : ' (mã $code)'}, thử lại sau 10 phút';

  static String noAnswer(GameTables tables, HeroStage target) =>
      'Server không trả lời trận ${stage(target)}, thử lại sau 10 phút';

  static String simFailed(Object error) => 'Mô phỏng trận lỗi: $error';

  static String versionMismatch(int dll, int server) =>
      'Bộ mô phỏng bản $dll, server bản $server: tạm không đánh ải '
      '(cập nhật game rồi chạy lại tools/tables/copy_battle_files.py)';
}
