import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/tab_strip.dart';
import '../../../account_state/presentation/widgets/account_state_panel.dart';
import '../../../accounts/presentation/widgets/account_card.dart';
import '../../../accounts/presentation/widgets/account_tabs.dart';
import '../../../settings/presentation/widgets/settings_actions.dart';
import '../../domain/entities/account_order.dart';
import '../../domain/repositories/windows_link.dart';
import '../../domain/repositories/log_source.dart';
import '../cubit/mirror_cubit.dart';
import '../link_texts.dart';
import '../phone_account.dart';
import '../widgets/remote_log_view.dart';
import '../widgets/shield_card.dart';

typedef OpenAccount = Future<PhoneAccount> Function(
  String ref,
  WindowsLink windows,
);

class PhoneAccountPage extends StatefulWidget {
  final String ref;
  final String name;
  final OpenAccount open;
  final WindowsLink windows;
  final LogSource shifts;

  const PhoneAccountPage({
    super.key,
    required this.ref,
    required this.name,
    required this.open,
    required this.windows,
    required this.shifts,
  });

  @override
  State<PhoneAccountPage> createState() => _PhoneAccountPageState();
}

class _PhoneAccountPageState extends State<PhoneAccountPage> {
  late final Future<PhoneAccount> _opening;

  @override
  void initState() {
    super.initState();
    _opening = widget.open(widget.ref, widget.windows);
  }

  @override
  void dispose() {
    unawaited(_opening.then((account) => account.close()));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _opening,
    builder: (context, opened) {
      final account = opened.data;
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.name),
          actions: [
            if (account != null)
              BlocSelector<MirrorCubit, MirrorState, bool>(
                bloc: account.mirror,
                selector: (state) => state.ready,
                builder: (_, ready) => ready
                    ? SettingsActions(settings: account.settings)
                    : const SizedBox.shrink(),
              ),
          ],
        ),
        body: account == null
            ? const Center(child: CircularProgressIndicator())
            : _Body(page: widget, account: account),
      );
    },
  );
}

class _Body extends StatelessWidget {
  final PhoneAccountPage page;
  final PhoneAccount account;

  const _Body({required this.page, required this.account});

  @override
  Widget build(BuildContext context) => BlocBuilder<MirrorCubit, MirrorState>(
    bloc: account.mirror,
    buildWhen: (a, b) => a.ready != b.ready,
    builder: (context, state) {
      if (!state.ready) return _Overview(page: page, account: account);
      return AccountTabs(
        lead: [
          TabEntry(
            'Tổng quan',
            _Overview(page: page, account: account),
            icon: Icons.home_rounded,
          ),
        ],
        log: TabStrip(
          tabs: [
            TabEntry(
              'Trên laptop',
              RemoteLogView(
                ref: page.ref,
                source: page.windows,
                empty: 'Chưa có dòng log nào',
              ),
            ),
            TabEntry(
              'Ca canh giữ ở máy này',
              RemoteLogView(
                ref: page.ref,
                source: page.shifts,
                empty: 'Không có ca canh nào chờ chuyển về laptop',
              ),
            ),
          ],
        ),
        settings: account.settings,
        numbers: account.numbers,
        tables: account.tables,
        requests: account.requests,
        alerts: account.alerts,
        onMap: account.mirror.wantMap,
      );
    },
  );
}

class _Overview extends StatelessWidget {
  final PhoneAccountPage page;
  final PhoneAccount account;

  const _Overview({required this.page, required this.account});

  @override
  Widget build(BuildContext context) {
    final mirror = account.mirror;
    return BlocBuilder<MirrorCubit, MirrorState>(
      bloc: mirror,
      builder: (context, state) => ListView(
        padding: const EdgeInsets.all(Gap.l),
        children: [
          if (state.failure case final failure?)
            ListTile(
              leading: const Icon(Icons.cloud_off_rounded),
              title: Text(LinkTexts.failure(failure)),
              subtitle: state.ready
                  ? const Text('Số liệu bên dưới là lần xem cuối')
                  : null,
            )
          else if (!state.ready)
            const LinearProgressIndicator()
          else
            Text(
              state.fromPhone
                  ? 'Điện thoại này đang giữ tài khoản'
                  : 'Đang xem trên laptop',
              style: Theme.of(context).textTheme.labelMedium,
            ),
          const SizedBox(height: Gap.m),
          if (state.ready && state.failure == null)
            _boxed(
              SummaryView(
                maskedId: '…${page.ref}',
                status: state.status,
                numbers: account.numbers,
                alerts: account.alerts,
                onStart: () => mirror.order(const StartOrder()),
                onStop: () => mirror.order(const StopOrder()),
                onStay: () => mirror.order(const StayStoppedOrder()),
              ),
            ),
          _boxed(ShieldCard(account: account)),
          if (state.ready)
            _boxed(
              AccountStatePanel(
                numbers: account.numbers,
                tables: account.tables,
              ),
            ),
        ],
      ),
    );
  }

  static Widget _boxed(Widget child) => Padding(
    padding: const EdgeInsets.only(bottom: Gap.m),
    child: Card(
      child: Padding(padding: const EdgeInsets.all(Gap.l), child: child),
    ),
  );
}
