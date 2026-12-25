import '../../../core/utils/format.dart';
import '../domain/duty_rules.dart';
import '../domain/entities/guard_memo.dart';
import '../domain/entities/link_report.dart';
import '../domain/entities/phone_self.dart';
import '../domain/entities/phone_vitals.dart';
import '../domain/repositories/windows_link.dart';
import '../domain/vitals_book.dart';
import 'cubit/phone_cubit.dart';

abstract final class LinkTexts {
  static String state(AccountReport a) => switch (a.state) {
    WindowsState.inGame => 'Trong game từ ${shortDateTime(a.since)}',
    WindowsState.away => 'Mất kết nối từ ${shortDateTime(a.since)}',
    WindowsState.elsewhere =>
      'Thiết bị khác đăng nhập từ ${shortDateTime(a.since)}',
    WindowsState.trouble => 'Chưa vào được game từ ${shortDateTime(a.since)}',
    WindowsState.stopped when a.restartAt != null =>
      'Đã bấm Dừng, tự chạy lại lúc ${shortDateTime(a.restartAt)}',
    WindowsState.stopped => 'Đã bấm Dừng',
    WindowsState.idle => 'Chưa bấm Khởi động',
  };

  static String failure(LinkFailure failure) => switch (failure) {
    LinkFailure.unreachable => 'Không thấy laptop',
    LinkFailure.refused =>
      'Laptop không nhận mã này: quét lại mã, hoặc giờ hai máy lệch nhau quá '
          '5 phút',
    LinkFailure.absent =>
      'App trên laptop chưa cập nhật, hoặc không còn tài khoản này',
  };

  static String? gap(GuardMemo memo) {
    final from = memo.gapFrom;
    if (from == null) return null;
    final gap = memo.longestGap;
    return gap <= const Duration(minutes: 2)
        ? 'Chạy ngầm đều, chưa đứt quãng lần nào'
        : 'Đứt quãng dài nhất ${gap.inMinutes} phút, từ ${shortDateTime(from)}: '
              'máy đã cho app ngủ';
  }

  static String? unable(PhoneState s) {
    if (!s.config.enabled) return null;
    if (!s.running) return 'CHƯA CANH ĐƯỢC: dịch vụ nền không chạy';
    if (!s.memo.ready) {
      return 'CHƯA CANH ĐƯỢC: chưa có gói canh. Mở laptop và app trên đó, '
          'mạng nào cũng được, chờ khoảng một phút';
    }
    return null;
  }

  static String phone(PhoneSelf self) => switch (self) {
    PhoneSelf(enabled: false) => '"Canh giúp" đang tắt',
    PhoneSelf(ready: false) => 'chưa có gói canh, CHƯA canh được',
    PhoneSelf(send: false) => 'sẵn sàng canh, chỉ ghi log',
    _ => 'sẵn sàng canh, gửi thật',
  };

  static String net(PhoneNet net) => switch (net) {
    PhoneNet.none => 'không có mạng',
    PhoneNet.wifi => 'Wi-Fi',
    PhoneNet.mobile => 'mạng di động',
    PhoneNet.other => 'mạng khác',
  };

  static String vitals(PhoneVitals v) => [
    'pin ${v.battery} %${v.charging ? ' đang sạc' : ''}',
    if (v.batteryCelsius case final heat?) '${heat.toStringAsFixed(0)} °C',
    net(v.net),
    'app dùng ${v.memoryMb} MB',
    if (v.batterySaverOn) 'đang tiết kiệm pin',
  ].join(' · ');

  // null: too little seen off the charger
  static String? drain(List<PhoneVitals> book) {
    String? rate(String name, bool Function(PhoneVitals) where) {
      final percent = VitalsBook.drain(book, where: where);
      return percent == null
          ? null
          : '$name ${percent.toStringAsFixed(1)} %/giờ';
    }

    final parts = [
      ?rate('chỉ trông laptop', (v) => v.accountsHeld == 0),
      ?rate('lúc canh', (v) => v.accountsHeld > 0),
    ];
    return parts.isEmpty ? null : 'Cả máy tụt pin: ${parts.join(', ')}';
  }

  static String guard(PhoneState s) {
    if (!s.config.enabled) return 'Đang tắt';
    if (!s.running) return 'Dịch vụ nền chưa chạy: tắt rồi bật lại';
    if (!s.memo.ready) return 'Đang lấy gói canh từ laptop';
    if (s.memo.duty.isNotEmpty) {
      return 'ĐANG CANH ${s.memo.duty.length} tài khoản';
    }
    final at = s.memo.beatAt == null ? '' : ' lúc ${clockTime(s.memo.beatAt!)}';
    return switch (s.memo.knock) {
      Knock.answered => 'Sẵn sàng. Hỏi laptop$at: đang chạy',
      Knock.silent => 'Laptop không trả lời ${s.memo.silent} phút',
      Knock.phoneOffline => 'Điện thoại không có mạng$at',
      null => 'Đang hỏi laptop lần đầu',
    };
  }
}
