import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/log_entry.dart';
import '../cubit/log_cubit.dart';
import 'log_line.dart';

class LogView extends StatelessWidget {
  static const _loadAhead = 300.0;

  final LogCubit log;

  const LogView({super.key, required this.log});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LogCubit, List<LogEntry>>(
      bloc: log,
      builder: (context, lines) {
        if (lines.isEmpty) {
          final theme = Theme.of(context);
          return Center(
            child: Text(
              'Chưa có dòng log nào: bấm Khởi động.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          );
        }
        final today = DateTime.now();
        return NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n.metrics.extentAfter < _loadAhead) log.loadOlder();
            return false;
          },
          child: ListView.builder(
            reverse: true,
            padding: const EdgeInsets.all(Gap.l),
            itemCount: lines.length + 1,
            itemBuilder: (context, i) => i == lines.length
                ? _OlderButton(log: log)
                : LogLine(
                    entry: lines[lines.length - 1 - i],
                    showDay: !DateUtils.isSameDay(
                      lines[lines.length - 1 - i].time,
                      today,
                    ),
                  ),
          ),
        );
      },
    );
  }
}

class _OlderButton extends StatelessWidget {
  final LogCubit log;

  const _OlderButton({required this.log});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Gap.s),
    child: Center(
      child: log.hasOlder
          ? TextButton(
              onPressed: log.loadOlder,
              child: const Text('Xem log ngày trước'),
            )
          : Text(
              'Hết log cũ',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
    ),
  );
}
