import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../cubit/link_door_cubit.dart';
import '../link_texts.dart';
import 'qr_code_view.dart';

Future<void> showLinkDialog(BuildContext context, LinkDoorCubit door) {
  door.refresh();
  return showDialog<void>(
    context: context,
    builder: (_) => Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: BlocProvider.value(value: door, child: const LinkPanel()),
      ),
    ),
  );
}

class LinkPanel extends StatelessWidget {
  static const tunnelCommand = 'tailscale funnel --bg 47810';

  const LinkPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return BlocBuilder<LinkDoorCubit, LinkDoorState>(
      builder: (context, state) {
        final door = context.read<LinkDoorCubit>();
        final pairing = state.pairing;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(Gap.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Điện thoại canh giúp', style: theme.textTheme.titleMedium),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Cho điện thoại kết nối'),
                subtitle: Text(
                  state.lastVisit == null
                      ? 'Chưa có điện thoại nào hỏi'
                      : 'Điện thoại hỏi lần cuối ${clockTime(state.lastVisit!)}',
                ),
                value: state.open,
                onChanged: state.busy ? null : door.setOpen,
              ),
              if (state.phone case final phone?)
                Text(
                  [
                    'Điện thoại: ${LinkTexts.phone(phone)}',
                    if (phone.vitals case final vitals?)
                      LinkTexts.vitals(vitals),
                  ].join('\n'),
                ),
              if (state.error case final error?)
                Text(
                  'Không mở được: $error',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              if (pairing != null) ...[
                const SizedBox(height: Gap.m),
                Center(child: QrCodeView(text: pairing.encode())),
                const SizedBox(height: Gap.m),
                Text(
                  'Mở app trên điện thoại rồi quét mã này. Ai có mã là lấy được '
                  'phiên đăng nhập và điều khiển được app này: đừng chụp gửi '
                  'cho ai. Mất điện thoại thì bấm "Đổi mã".',
                  style: muted,
                ),
                const SizedBox(height: Gap.m),
                if (pairing.publicUrl != null)
                  Text('Ngoài đường: xem được qua Internet.', style: muted)
                else ...[
                  Text(
                    'Ngoài đường: chưa xem được. Chạy lệnh này trong PowerShell '
                    'một lần, rồi quét lại mã:',
                    style: muted,
                  ),
                  const SelectableText(tunnelCommand),
                ],
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: door.newKey,
                    child: const Text('Đổi mã (điện thoại cũ mất quyền)'),
                  ),
                ),
              ],
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Đóng'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
