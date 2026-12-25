import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../logs/presentation/widgets/log_line.dart';
import '../../domain/repositories/log_source.dart';
import '../cubit/remote_log_cubit.dart';
import '../link_texts.dart';
import '../on_screen.dart';

class RemoteLogView extends StatelessWidget {
  static const _lookAgain = Duration(seconds: 10);
  static const _loadAhead = 400.0;

  final String ref;
  final LogSource source;
  final String empty;

  const RemoteLogView({
    super.key,
    required this.ref,
    required this.source,
    required this.empty,
  });

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => RemoteLogCubit(
      ref: ref,
      source: source,
      clock: ticksOnScreen(_lookAgain),
    ),
    child: BlocBuilder<RemoteLogCubit, RemoteLogState>(
      builder: (context, state) {
        final log = context.read<RemoteLogCubit>();
        final today = DateTime.now();
        return Column(
          children: [
            if (state.failure case final failure?)
              ListTile(
                dense: true,
                leading: const Icon(Icons.cloud_off_rounded),
                title: Text(LinkTexts.failure(failure)),
              ),
            Expanded(
              child: state.lines.isEmpty
                  ? Center(
                      child: state.loading
                          ? const CircularProgressIndicator()
                          : Text(empty),
                    )
                  : NotificationListener<ScrollNotification>(
                      onNotification: (n) {
                        if (n.metrics.extentAfter < _loadAhead) {
                          unawaited(log.loadOlder());
                        }
                        return false;
                      },
                      child: ListView.builder(
                        reverse: true,
                        padding: const EdgeInsets.all(Gap.l),
                        itemCount: state.lines.length + 1,
                        itemBuilder: (context, i) {
                          if (i == state.lines.length) {
                            return Center(
                              child: Text(
                                state.hasOlder ? 'Đang tải…' : 'Hết log cũ',
                              ),
                            );
                          }
                          final line = state.lines[state.lines.length - 1 - i];
                          return LogLine(
                            entry: line,
                            showDay: !DateUtils.isSameDay(line.time, today),
                          );
                        },
                      ),
                    ),
            ),
          ],
        );
      },
    ),
  );
}
