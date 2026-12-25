import '../../../core/utils/format.dart';
import '../domain/entities/alert.dart';

abstract final class AlertTexts {
  static String title(AlertKind kind, {bool onMarch = false}) => switch (kind) {
    AlertKind.scoutComing => 'Có người đang do thám ${_target(onMarch)}',
    AlertKind.attackComing => 'Có người đang đánh tới ${_target(onMarch)}',
    AlertKind.rallyComing => 'Có tập kích đang tới ${_target(onMarch)}',
    AlertKind.attacked => 'Thành vừa bị đánh',
    AlertKind.lordCaptured => 'Lãnh chúa bị bắt',
    AlertKind.lordExecuted => 'Lãnh chúa bị hành quyết',
    AlertKind.shieldEnding => 'Khiên sắp hết',
    AlertKind.shieldGone => 'Khiên đã hết',
  };

  static String message(Alert alert) {
    final until = alert.until;
    final when = switch (alert.kind) {
      AlertKind.scoutComing || AlertKind.attackComing || AlertKind.rallyComing
          when until != null =>
        ', tới lúc ${clockTime(until)}',
      AlertKind.shieldEnding when until != null =>
        ', hết lúc ${clockTime(until)}',
      AlertKind.lordCaptured when until != null => _captivity(
        alert.executableFrom,
        until,
      ),
      AlertKind.lordExecuted when until != null =>
        ', sống lại ${shortDateTime(until)}',
      _ => '',
    };
    final bare = alert.unshielded && alert.kind != AlertKind.shieldGone
        ? ' Thành đang KHÔNG có khiên.'
        : '';
    return '${title(alert.kind, onMarch: alert.aimedAtMarch)}$when.$bare';
  }

  static String _captivity(DateTime? from, DateTime until) => from == null
      ? ', chờ thả lúc ${shortDateTime(until)}'
      : ', có thể bị hành quyết từ ${shortDateTime(from)} '
            'tới ${shortDateTime(until)}';

  static String _target(bool onMarch) => onMarch ? 'đạo quân' : 'thành';
}
