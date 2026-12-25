import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/save_button.dart';
import '../cubit/settings_cubit.dart';
import 'app_options_dialog.dart';

class SettingsActions extends StatelessWidget {
  final SettingsCubit settings;

  const SettingsActions({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsCubit, SettingsState>(
      bloc: settings,
      buildWhen: (a, b) => a.isDirty != b.isDirty,
      builder: (context, state) => Row(
        children: [
          SaveButton(dirty: state.isDirty, onSave: settings.save),
          PopupMenuButton<_Function>(
            tooltip: 'Chức năng',
            icon: const Icon(Icons.apps_rounded),
            onSelected: (function) => switch (function) {
              _Function.options => showAppOptions(context, settings),
              _Function.discard => settings.discard(),
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: _Function.options,
                child: Text('Kết nối, cảnh báo, gửi thật…'),
              ),
              PopupMenuItem(
                value: _Function.discard,
                enabled: state.isDirty,
                child: const Text('Bỏ thay đổi chưa lưu'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

enum _Function { options, discard }
