import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../domain/entities/account_state.dart';
import '../../domain/entities/social.dart';
import '../../domain/repositories/game_requests.dart';
import '../cubit/account_state_cubit.dart';
import 'data_parts.dart';

class MailTab extends StatefulWidget {
  final AccountStateCubit numbers;
  final GameTables tables;
  final GameRequests requests;

  const MailTab({
    super.key,
    required this.numbers,
    required this.tables,
    required this.requests,
  });

  @override
  State<MailTab> createState() => _MailTabState();
}

class _MailTabState extends State<MailTab> {
  int? _open;

  void _ask(List<MailMeta>? box) {
    final ids = GameRequests.newest([
      for (final m in box ?? const <MailMeta>[]) m.id,
    ]);
    final messenger = ScaffoldMessenger.of(context);
    if (ids.isEmpty) {
      messenger.showSnackBar(const SnackBar(content: Text('Hộp thư trống.')));
      return;
    }
    final sent = widget.requests.readMails(ids);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          sent
              ? 'Đã xin ${ids.length} thư mới nhất.'
              : 'Phiên chưa vào game: bấm Khởi động trước.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: widget.numbers,
      builder: (context, state) {
        final s = state.social;
        if (s.mails == null && s.received.isEmpty) {
          return const WaitingForData('Khởi động để xem thư.');
        }
        final readIds = {
          for (final m in s.mails ?? const <MailMeta>[])
            if (m.isRead) m.id,
        };
        final opened = s.received.where((m) => m.id == _open).firstOrNull;
        final tint = Theme.of(context).colorScheme.primaryContainer;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Toolbar(unread: _unread(s.mails), onRead: () => _ask(s.mails)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.l),
                child: LazyGridCard(
                  title: 'Thư',
                  columns: const [
                    GridColumn('Trạng thái', width: 90),
                    GridColumn('Thời gian', width: 120, numeric: true),
                    GridColumn('Người gửi', flex: 2),
                    GridColumn('Tiêu đề', flex: 4),
                    GridColumn('Xem trước', flex: 5),
                  ],
                  rows: [
                    for (final m in s.received)
                      GridRow(
                        [
                          readIds.contains(m.id) ? 'Đã đọc' : 'Chưa đọc',
                          shortDateTime(m.at),
                          m.sender.isEmpty ? 'Hệ thống' : m.sender,
                          m.title,
                          _preview(m.content),
                        ],
                        tint: m.id == _open ? tint : null,
                        onTap: () => setState(() => _open = m.id),
                      ),
                  ],
                  empty: 'Chưa đọc thư nào: bấm "Đọc 10 thư mới nhất".',
                ),
              ),
            ),
            SizedBox(
              height: 230,
              child: Padding(
                padding: const EdgeInsets.all(Gap.l),
                child: _Reader(mail: opened),
              ),
            ),
          ],
        );
      },
    );
  }

  static String _unread(List<MailMeta>? box) => box == null
      ? notRead
      : '${box.where((m) => !m.isRead).length} / ${box.length}';

  static String _preview(String content) =>
      _plain(content).replaceAll(RegExp(r'\s+'), ' ');

  static String _plain(String content) =>
      content.replaceAll(RegExp(r'\*title\[.*?END\*', dotAll: true), '').trim();
}

class _Toolbar extends StatelessWidget {
  final String unread;
  final VoidCallback onRead;

  const _Toolbar({required this.unread, required this.onRead});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(Gap.l),
      child: Wrap(
        spacing: Gap.s,
        runSpacing: Gap.s,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          FilledButton.tonalIcon(
            onPressed: onRead,
            icon: const Icon(Icons.mark_email_read_rounded, size: 18),
            label: const Text('Đọc 10 thư mới nhất'),
          ),
          DataHint('Chưa đọc: $unread'),
        ],
      ),
    );
  }
}

class _Reader extends StatelessWidget {
  final MailSummary? mail;

  const _Reader({required this.mail});

  @override
  Widget build(BuildContext context) {
    final mail = this.mail;
    return DataCard(
      title: mail == null ? 'Thư đang xem' : mail.title,
      trailing: mail == null
          ? null
          : DataHint(
              '${mail.sender.isEmpty ? 'Hệ thống' : mail.sender} · ${shortDateTime(mail.at)}',
            ),
      child: Expanded(
        child: SingleChildScrollView(
          child: SelectableText(
            mail == null
                ? 'Bấm một dòng để xem nội dung.'
                : _MailTabState._plain(mail.content),
          ),
        ),
      ),
    );
  }
}
