import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../account_state/domain/entities/account_state.dart';
import '../../../account_state/presentation/account_state_texts.dart';
import '../../../account_state/presentation/cubit/account_state_cubit.dart';
import '../../../alerts/domain/alert_rules.dart';
import '../../../autopilot/domain/shield_choices.dart';
import '../../../settings/domain/entities/account_settings.dart';
import '../../domain/repositories/windows_link.dart';
import '../cubit/mirror_cubit.dart';
import '../link_texts.dart';
import '../phone_account.dart';

class ShieldCard extends StatefulWidget {
  final PhoneAccount account;

  const ShieldCard({super.key, required this.account});

  @override
  State<ShieldCard> createState() => _ShieldCardState();
}

class _ShieldCardState extends State<ShieldCard> {
  int? _picked;
  var _sending = false;

  PhoneAccount get _account => widget.account;

  String _name(int item) => AccountStateTexts.item(_account.tables, item);

  String _label(ShieldChoice c) => switch (c) {
    ShieldChoice(:final owned?) when owned > 0 =>
      '${_name(c.item)} · có $owned',
    ShieldChoice(owned: null) => _name(c.item),
    _ => '${_name(c.item)} · mua ${thousands(c.gems)} Ngọc',
  };

  Future<void> _press(ShieldChoice choice, AccountState numbers) async {
    final running = AlertRules.shields(numbers, DateTime.now()).values;
    final left = running.firstOrNull;
    final gems = thousands(choice.gems);
    final warnings = [
      if (choice.mustBuy) 'Túi đã hết loại này: mua 1 cái giá $gems Ngọc.',
      if (choice.owned == null && choice.gems != null)
        'Chưa biết túi còn không: nếu hết thì mua 1 cái giá $gems Ngọc.',
      if (left != null)
        'Khiên đang chạy tới ${shortDateTime(left)} sẽ bị thay, không cộng dồn.',
      if (!_account.mirror.state.inGame)
        'Chưa máy nào ở trong game: điện thoại sẽ tự đăng nhập để bật. '
            'Bạn đang chơi ở máy khác thì sẽ bị thoát.',
    ];
    if (warnings.isNotEmpty) {
      final sure = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Bật ${_name(choice.item)}?'),
          content: Text(warnings.join('\n\n')),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Thôi'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(choice.mustBuy ? 'Mua và bật' : 'Bật'),
            ),
          ],
        ),
      );
      if (sure != true || !mounted) return;
    }
    setState(() => _sending = true);
    await _account.mirror.shield(choice.item);
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: _account.numbers,
      builder: (context, numbers) {
        final choices = ShieldChoice.of(numbers.bag, _account.tables);
        final preferred = _account.settings.saved.number(
          IntSetting.preferredShield,
        );
        final choice = ShieldChoice.first(choices, _picked ?? preferred);
        if (choice == null) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Bật khiên ngay', style: theme.textTheme.titleSmall),
            const SizedBox(height: Gap.s),
            DropdownButtonFormField<int>(
              key: ValueKey(choice.item),
              initialValue: choice.item,
              isExpanded: true,
              items: [
                for (final c in choices)
                  DropdownMenuItem(value: c.item, child: Text(_label(c))),
              ],
              onChanged: (item) => setState(() => _picked = item),
            ),
            const SizedBox(height: Gap.s),
            FilledButton.icon(
              onPressed: _sending ? null : () => _press(choice, numbers),
              icon: const Icon(Icons.shield_rounded),
              label: Text(
                choice.mustBuy
                    ? 'Mua ${thousands(choice.gems)} Ngọc và bật'
                    : 'Bật khiên',
              ),
            ),
            BlocBuilder<MirrorCubit, MirrorState>(
              bloc: _account.mirror,
              builder: (context, state) {
                final text = switch (state.refused) {
                  null => state.note,
                  LinkFailure.absent =>
                    'Chưa bật được: bật "Canh giúp" ở trang ngoài rồi chờ '
                        'điện thoại lấy gói canh',
                  final failure =>
                    'Chưa gửi được lệnh: ${LinkTexts.failure(failure)}',
                };
                return text == null
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(top: Gap.s),
                        child: Text(text),
                      );
              },
            ),
          ],
        );
      },
    );
  }
}
