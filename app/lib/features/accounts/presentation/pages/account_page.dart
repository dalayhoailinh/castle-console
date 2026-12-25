import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../account_state/presentation/widgets/account_state_panel.dart';
import '../../../logs/presentation/widgets/log_view.dart';
import '../../../settings/presentation/widgets/settings_actions.dart';
import '../../domain/entities/account.dart';
import '../account_runtimes.dart';
import '../widgets/account_card.dart';
import '../widgets/account_tabs.dart';

class AccountPage extends StatelessWidget {
  static const _sidebarWidth = 340.0;

  final Account account;

  const AccountPage({super.key, required this.account});

  @override
  Widget build(BuildContext context) {
    final runtime = RepositoryProvider.of<AccountRuntimes>(context)
        .of(account.userId);
    final tables = RepositoryProvider.of<GameTables>(context);
    final numbers = runtime.numbers;
    return Scaffold(
      appBar: AppBar(
        title: Text(account.lord?.name ?? 'ID ${account.maskedId}'),
        actions: [SettingsActions(settings: runtime.settings)],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(Gap.xl, 0, Gap.xl, Gap.xl),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: _sidebarWidth,
              child: Card(
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context)
                      .copyWith(scrollbars: false),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(Gap.l),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AccountSummary(account: account),
                        AccountStatePanel(numbers: numbers, tables: tables),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: Gap.l),
            Expanded(
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: AccountTabs(
                  log: LogView(log: runtime.log),
                  settings: runtime.settings,
                  numbers: numbers,
                  tables: tables,
                  requests: runtime.requests,
                  alerts: runtime.alerts,
                  ledger: runtime.ledger,
                  fighter: runtime.fighter,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
