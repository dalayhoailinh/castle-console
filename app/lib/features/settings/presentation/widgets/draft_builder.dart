import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/account_settings.dart';
import '../cubit/settings_cubit.dart';

class DraftBuilder extends StatelessWidget {
  final SettingsCubit settings;
  final Widget Function(BuildContext context, AccountSettings draft) builder;

  const DraftBuilder({
    super.key,
    required this.settings,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<SettingsCubit, SettingsState>(
        bloc: settings,
        buildWhen: (a, b) => a.draft != b.draft,
        builder: (context, state) => builder(context, state.draft),
      );
}
