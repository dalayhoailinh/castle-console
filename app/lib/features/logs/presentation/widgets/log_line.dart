import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../domain/entities/log_entry.dart';

class LogLine extends StatelessWidget {
  final LogEntry entry;
  final bool showDay;

  const LogLine({super.key, required this.entry, this.showDay = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = StatusColors.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final (label, color) = switch (entry.level) {
      LogLevel.info => ('Thông tin', muted),
      LogLevel.warning => ('Cảnh báo', status.busy),
      LogLevel.error => ('Lỗi', status.failed),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Gap.xs),
      child: SelectableText.rich(
        TextSpan(
          children: [
            TextSpan(
              text:
                  '${showDay ? '${dayMonth(entry.time)} ' : ''}'
                  '${clockTime(entry.time)}  ',
              style: TextStyle(color: muted),
            ),
            TextSpan(
              text: '$label  ',
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
            TextSpan(text: entry.text),
          ],
        ),
        style: theme.textTheme.bodyMedium,
      ),
    );
  }
}
