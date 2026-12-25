import '../../../core/utils/format.dart';
import '../domain/entities/session_status.dart';
import '../domain/repositories/game_opener.dart';

abstract final class SessionTexts {
  static String label(SessionStatus status) => switch (status) {
    SessionStopped() => 'Đã dừng',
    SessionConnecting() => 'Đang nối',
    SessionInGame() => 'Trong game',
    SessionEnded() => 'Đã ngắt',
    SessionWaiting() => 'Chờ nối lại',
    SessionAwaitingUpdate() => 'Chờ bản mới',
    SessionAwaitingNetwork() => 'Chờ mạng',
    SessionOpeningGame() => 'Đang mở game',
  };

  static const openingGame =
      'App đang mở game bằng tài khoản này để lấy phiên mới '
      '(vài phút; lâu hơn nếu game tải bản mới). Đừng chơi tay lúc này.';

  static const awaitingNetwork =
      'Máy đang mất mạng: có mạng lại là app tự đăng nhập ngay.';

  static String restart(SessionStopped stopped, DateTime at) => stopped.gameOpen
      ? 'Game đang mở: app tự chạy lại sau khi game tắt'
      : 'App tự chạy lại lúc ${shortDateTime(at)}';

  static String shieldLeft(DateTime? until) => until == null
      ? 'Thành đang KHÔNG có khiên'
      : 'Khiên còn tới ${shortDateTime(until)}';

  static const awaitingUpdate =
      'Mở game một lần cho nó tải bản mới rồi tắt game; '
      'app tự đăng nhập lại, không cần record_game.cmd.';

  static String step(LoginStep step) => switch (step) {
    LoginStep.loginServer => 'đang hỏi server đăng nhập…',
    LoginStep.gameServer => 'đang vào server game…',
  };

  static String retry(SessionWaiting waiting) =>
      'Đăng nhập lại lúc ${clockTime(waiting.retryAt)} (lần ${waiting.attempt})';

  static String endReason(SessionEnded ended) => switch (ended.reason) {
    SessionEndReason.kickedElsewhere =>
      'Tài khoản vừa đăng nhập ở thiết bị khác.',
    SessionEndReason.reloginAsked => 'Server bảo đăng nhập lại từ đầu.',
    SessionEndReason.gameUpdated =>
      'Game có bản mới: mở game một lần cho nó tải bản mới rồi thử lại.',
    SessionEndReason.maintenance => 'Máy chủ đang bảo trì.',
    SessionEndReason.serverBusy =>
      'Máy chủ đầy hoặc tạm không vào được (mã ${ended.code}).',
    SessionEndReason.accountBlocked =>
      'Tài khoản bị khoá (mã ${ended.code}): mở game xem lý do; '
          'app không tự đăng nhập lại.',
    SessionEndReason.loginRefused =>
      'Server từ chối đăng nhập (mã ${ended.code}).',
    SessionEndReason.loginSilent =>
      'Server đăng nhập không trả lời trong 10 giây. Thử lại sau ít phút; '
          'nếu vẫn vậy, chạy record_game.cmd.',
    SessionEndReason.loginRejected =>
      'Server đăng nhập từ chối (mã ${ended.code}). Thử lại sau; '
          'nếu lặp lại, chạy record_game.cmd.',
    SessionEndReason.serverClosed => 'Server đóng kết nối.',
    SessionEndReason.noHeartbeatReply => 'Server không trả lời heartbeat trong 10 giây (mạng chập chờn hoặc server ngừng trả lời).',
    SessionEndReason.cannotConnect =>
      'Không nối được server (mất mạng hoặc server đang bảo trì).',
    SessionEndReason.noNetwork => 'Máy đang mất mạng.',
    SessionEndReason.badSetup => ended.detail ?? 'Thiếu tệp cấu hình.',
    SessionEndReason.protocol =>
      'Server gửi gói khác bố cục đã biết: ${ended.detail ?? ''}',
    SessionEndReason.unknown => 'Lỗi không rõ, xem log.',
    SessionEndReason.clientChanged =>
      'Game vừa cài bản lớn: cách gửi gói có thể đã khác, app không tự '
          'đăng nhập. Kiểm lại rồi bấm Thử lại.',
    SessionEndReason.gameOpenFailed =>
      'Mở game tự động không xong: ${ended.detail ?? ''}.',
  };

  static String gameOpen(GameOpenResult result) => switch (result) {
    GameOpenResult.done => 'đã vào game',
    GameOpenResult.wrongAccount => 'game vào tài khoản khác hoặc không vào',
    GameOpenResult.bigUpdate => 'game cài bản lớn',
    GameOpenResult.timeout => 'quá 60 phút chưa vào được',
    GameOpenResult.cannotStart =>
      'game đang mở, hoặc chưa có thư mục đăng nhập của tài khoản này '
          '(chơi nó bằng record_game.cmd một lần)',
    GameOpenResult.failed => 'không chạy được record_game.cmd',
  };
}
