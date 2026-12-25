import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/link_report.dart';
import '../../domain/repositories/log_source.dart';
import '../cubit/phone_cubit.dart';
import '../link_texts.dart';
import '../widgets/phone_card.dart';
import 'phone_account_page.dart';
import 'scan_page.dart';

class PhonePage extends StatelessWidget {
  final LogSource shifts;
  final OpenAccount open;

  const PhonePage({super.key, required this.shifts, required this.open});

  static Future<void> _pair(BuildContext context) async {
    final phone = context.read<PhoneCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final text = await Navigator.of(context)
        .push(MaterialPageRoute<String>(builder: (_) => const ScanPage()));
    if (text == null || await phone.pair(text)) return;
    messenger.showSnackBar(
      const SnackBar(content: Text('Đây không phải mã của app trên laptop')),
    );
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<PhoneCubit, PhoneState>(
    builder: (context, state) => Scaffold(
      appBar: AppBar(
        title: const Text('Canh thành'),
        actions: [
          if (state.paired)
            PopupMenuButton<void Function()>(
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: () => _pair(context),
                  child: const Text('Quét lại mã'),
                ),
                PopupMenuItem(
                  value: context.read<PhoneCubit>().unpair,
                  child: const Text('Quên laptop, xoá phiên đăng nhập'),
                ),
              ],
            ),
        ],
      ),
      body: state.loading
          ? const Center(child: CircularProgressIndicator())
          : state.paired
          ? _Paired(state: state, shifts: shifts, open: open)
          : _Unpaired(onPair: () => _pair(context)),
    ),
  );
}

class _Unpaired extends StatelessWidget {
  final VoidCallback onPair;

  const _Unpaired({required this.onPair});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(Gap.xl),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Trên laptop: mở app, bấm hình điện thoại ở góc trên, bật '
          '"Cho điện thoại kết nối". Rồi quét mã đó.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: Gap.l),
        FilledButton(onPressed: onPair, child: const Text('Quét mã')),
      ],
    ),
  );
}

class _Paired extends StatelessWidget {
  final PhoneState state;
  final LogSource shifts;
  final OpenAccount open;

  const _Paired({
    required this.state,
    required this.shifts,
    required this.open,
  });

  @override
  Widget build(BuildContext context) {
    final phone = context.read<PhoneCubit>();
    final report = state.report ?? state.memo.report;
    final config = state.config;
    return ListView(
      padding: const EdgeInsets.all(Gap.l),
      children: [
        if (LinkTexts.unable(state) case final reason?)
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.l),
            child: Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: ListTile(
                leading: const Icon(Icons.warning_amber_rounded),
                title: Text(reason),
              ),
            ),
          ),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('Canh giúp khi laptop mất kết nối'),
                subtitle: Text(LinkTexts.guard(state)),
                value: config.enabled,
                onChanged: phone.setEnabled,
              ),
              SwitchListTile(
                title: const Text('Gửi thật'),
                subtitle: Text(
                  config.send
                      ? 'Dùng khiên, rút quân thật, theo cài đặt trên laptop'
                      : 'Vẫn đăng nhập, nhưng chỉ ghi log việc sẽ làm',
                ),
                value: config.send,
                onChanged: phone.setSend,
              ),
              SwitchListTile(
                title: const Text('Làm luôn việc hằng ngày'),
                subtitle: const Text(
                  'Laptop vắng quá 30 phút thì điện thoại thu thập, săn, xây, '
                  'nghiên cứu, nhiệm vụ theo cài đặt laptop',
                ),
                value: config.dailyWork,
                onChanged: config.enabled ? phone.setWork : null,
              ),
              if (LinkTexts.gap(state.memo) case final gap? when config.enabled)
                ListTile(
                  leading: const Icon(Icons.timelapse_rounded),
                  title: Text(gap),
                ),
              if (!state.exempt)
                ListTile(
                  leading: const Icon(Icons.battery_alert_rounded),
                  title: const Text('Cho phép chạy khi tiết kiệm pin'),
                  subtitle: const Text('Chưa cho phép thì máy sẽ tắt app nền'),
                  onTap: phone.askExempt,
                ),
            ],
          ),
        ),
        const SizedBox(height: Gap.l),
        if (state.failure case final failure?)
          ListTile(
            leading: const Icon(Icons.cloud_off_rounded),
            title: Text(LinkTexts.failure(failure)),
            subtitle: report == null
                ? null
                : const Text('Bên dưới là lần trả lời cuối'),
          ),
        for (final account in report?.accounts ?? const <AccountReport>[])
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.m),
            child: Card(
              child: ListTile(
                title: Text('${account.name} · …${account.ref}'),
                subtitle: Text(
                  [
                    LinkTexts.state(account),
                    if (state.memo.duty[account.ref] case final duty?)
                      'Điện thoại đang canh: $duty',
                  ].join('\n'),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PhoneAccountPage(
                      ref: account.ref,
                      name: account.name,
                      open: open,
                      windows: phone.link!,
                      shifts: shifts,
                    ),
                  ),
                ),
              ),
            ),
          ),
        PhoneCard(state: state, onSettings: phone.openAppSettings),
      ],
    );
  }
}
