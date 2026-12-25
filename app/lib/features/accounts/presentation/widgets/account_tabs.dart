import 'package:flutter/material.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/widgets/tab_strip.dart';
import '../../../account_state/presentation/widgets/army_tab.dart';
import '../../../account_state/presentation/widgets/bag_tab.dart';
import '../../../account_state/presentation/widgets/castle_tab.dart';
import '../../../account_state/presentation/widgets/growth_tab.dart';
import '../../../account_state/presentation/widgets/guild_tab.dart';
import '../../../account_state/presentation/widgets/hero_stages_tab.dart';
import '../../../account_state/presentation/widgets/mail_tab.dart';
import '../../../account_state/presentation/widgets/map_tab.dart';
import '../../../account_state/presentation/widgets/research_tab.dart';
import '../../../account_state/presentation/widgets/resource_table.dart';
import '../../../account_state/presentation/widgets/treasury_tab.dart';
import '../../../account_state/presentation/widgets/world_map_tab.dart';
import '../../../alerts/presentation/widgets/alerts_tab.dart';
import '../../../settings/presentation/widgets/settings_tab.dart';
import '../../../account_state/domain/repositories/game_requests.dart';
import '../../../account_state/presentation/cubit/account_state_cubit.dart';
import '../../../alerts/presentation/cubit/alert_cubit.dart';
import '../../../ledger/presentation/cubit/ledger_cubit.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../stage_fight/presentation/stage_fighter.dart';

class AccountTabs extends StatelessWidget {
  final List<TabEntry> lead;
  final Widget log;
  final SettingsCubit settings;
  final AccountStateCubit numbers;
  final GameTables tables;
  final GameRequests requests;
  final AlertCubit alerts;
  final LedgerCubit? ledger;
  final StageFighter? fighter;
  final VoidCallback? onMap;

  const AccountTabs({
    super.key,
    this.lead = const [],
    required this.log,
    required this.settings,
    required this.numbers,
    required this.tables,
    required this.requests,
    required this.alerts,
    this.ledger,
    this.fighter,
    this.onMap,
  });

  @override
  Widget build(BuildContext context) {
    return TabStrip(
      tabs: [
        ...lead,
        TabEntry('Log', log, icon: Icons.receipt_long_rounded),
        TabEntry(
          'Cài đặt',
          SettingsTab(
            settings: settings,
            numbers: numbers,
            tables: tables,
            ledger: ledger,
            fighter: fighter,
          ),
          icon: Icons.tune_rounded,
        ),
        TabEntry(
          'Bang',
          GuildTab(numbers: numbers, tables: tables, requests: requests),
          icon: Icons.groups_2_rounded,
        ),
        TabEntry(
          'Tài nguyên / Bản đồ',
          _Opened(
            onOpen: onMap,
            child: ResourceMapTab(
              numbers: numbers,
              tables: tables,
              marches: MapTab(
                part: MapPart.map,
                numbers: numbers,
                tables: tables,
                requests: requests,
              ),
              map: WorldMapTab(
                numbers: numbers,
                tables: tables,
                requests: requests,
              ),
            ),
          ),
          icon: Icons.map_rounded,
        ),
        TabEntry(
          'Túi đồ',
          BagTab(numbers: numbers, tables: tables),
          icon: Icons.inventory_2_rounded,
        ),
        TabEntry(
          'Anh hùng',
          TabStrip(
            tabs: [
              TabEntry(
                'Danh sách',
                GrowthTab(
                  part: GrowthPart.heroes,
                  numbers: numbers,
                  tables: tables,
                ),
              ),
              TabEntry(
                'Sàn Đấu Anh Hùng',
                HeroStagesTab(numbers: numbers, tables: tables),
              ),
            ],
          ),
          icon: Icons.person_rounded,
        ),
        TabEntry(
          'Thành',
          TabStrip(
            tabs: [
              TabEntry(
                'Công trình',
                CastleTab(numbers: numbers, tables: tables),
              ),
              TabEntry(
                'Nghiên cứu',
                ResearchTab(numbers: numbers, tables: tables),
              ),
              TabEntry(
                'Thiên phú',
                GrowthTab(
                  part: GrowthPart.talents,
                  numbers: numbers,
                  tables: tables,
                ),
              ),
              TabEntry('Quân đội', ArmyTab(numbers: numbers, tables: tables)),
            ],
          ),
          icon: Icons.apartment_rounded,
        ),
        TabEntry(
          'Thư',
          TabStrip(
            tabs: [
              TabEntry(
                'Hộp thư',
                MailTab(numbers: numbers, tables: tables, requests: requests),
              ),
              TabEntry(
                'Báo cáo',
                MapTab(
                  part: MapPart.reports,
                  numbers: numbers,
                  tables: tables,
                  requests: requests,
                ),
              ),
            ],
          ),
          icon: Icons.mail_rounded,
        ),
        TabEntry(
          'Kho Báu',
          TreasuryTab(numbers: numbers),
          icon: Icons.savings_rounded,
        ),
        TabEntry(
          'Cảnh báo',
          AlertsTab(alerts: alerts),
          icon: Icons.warning_amber_rounded,
        ),
      ],
    );
  }
}

class _Opened extends StatefulWidget {
  final VoidCallback? onOpen;
  final Widget child;

  const _Opened({required this.onOpen, required this.child});

  @override
  State<_Opened> createState() => _OpenedState();
}

class _OpenedState extends State<_Opened> {
  @override
  void initState() {
    super.initState();
    widget.onOpen?.call();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
