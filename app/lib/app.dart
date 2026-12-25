import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/injection.dart';
import 'core/di/windows_game.dart';
import 'core/paths/repo_paths.dart';
import 'core/tables/game_tables.dart';
import 'core/theme/app_theme.dart';
import 'features/accounts/presentation/account_runtimes.dart';
import 'features/accounts/presentation/cubit/accounts_cubit.dart';
import 'features/accounts/presentation/pages/accounts_page.dart';
import 'features/link/presentation/cubit/link_door_cubit.dart';

void runWindowsApp(RepoPaths paths, GameTables tables, WindowsGame game) {
  configureDependencies(paths, tables, game);
  unawaited(getIt<LinkDoorCubit>().restore());
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        RepositoryProvider<GameTables>.value(value: getIt<GameTables>()),
        RepositoryProvider<AccountRuntimes>.value(
          value: getIt<AccountRuntimes>(),
        ),
        BlocProvider<LinkDoorCubit>.value(value: getIt<LinkDoorCubit>()),
      ],
      child: MaterialApp(
        title: 'Castle Console',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        home: BlocProvider(
          create: (_) => getIt<AccountsCubit>()..load(),
          child: const AccountsPage(),
        ),
      ),
    );
  }
}
