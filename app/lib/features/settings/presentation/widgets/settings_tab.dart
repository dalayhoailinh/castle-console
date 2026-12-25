import 'package:flutter/material.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/widgets/tab_strip.dart';
import '../../../account_state/presentation/cubit/account_state_cubit.dart';
import '../../../ledger/presentation/cubit/ledger_cubit.dart';
import '../cubit/settings_cubit.dart';
import 'army_page.dart';
import 'building_page.dart';
import 'cargo_page.dart';
import 'familiar_page.dart';
import 'fest_page.dart';
import 'free_turns_page.dart';
import 'gather_page.dart';
import 'gear_page.dart';
import 'gems_coins_page.dart';
import 'general_account_page.dart';
import 'general_advanced_page.dart';
import 'guild_page.dart';
import '../../../stage_fight/presentation/stage_fighter.dart';
import 'hero_page.dart';
import 'monster_page.dart';
import 'protection_page.dart';
import 'research_page.dart';
import 'schedule_page.dart';
import 'talent_page.dart';

class SettingsTab extends StatelessWidget {
  final SettingsCubit settings;
  final AccountStateCubit numbers;
  final GameTables tables;
  final LedgerCubit? ledger;
  final StageFighter? fighter;

  const SettingsTab({
    super.key,
    required this.settings,
    required this.numbers,
    required this.tables,
    this.ledger,
    this.fighter,
  });

  @override
  Widget build(BuildContext context) => TabStrip(
    tabs: [
      TabEntry(
        'Chung',
        TabStrip(
          tabs: [
            TabEntry('Tài Khoản', GeneralAccountPage(settings: settings)),
            TabEntry('Nâng Cao', GeneralAdvancedPage(settings: settings)),
          ],
        ),
      ),
      TabEntry('Bang', GuildSettingsPage(settings: settings)),
      TabEntry(
        'Bảo vệ + Hẹn Giờ',
        TabStrip(
          tabs: [
            TabEntry(
              'Bảo vệ',
              ProtectionPage(settings: settings, tables: tables),
            ),
            TabEntry('Hẹn Giờ', SchedulePage(settings: settings)),
          ],
        ),
      ),
      TabEntry(
        'Ngoài thành',
        TabStrip(
          tabs: [
            TabEntry('Thu hoạch', GatherPage(settings: settings)),
            TabEntry(
              'Quái',
              MonsterPage(settings: settings, numbers: numbers, tables: tables),
            ),
          ],
        ),
      ),
      TabEntry(
        'Trong thành',
        TabStrip(
          tabs: [
            TabEntry(
              'Xây Dựng',
              BuildingPage(
                settings: settings,
                numbers: numbers,
                tables: tables,
              ),
            ),
            TabEntry(
              'Nghiên Cứu',
              ResearchSettingsPage(
                settings: settings,
                numbers: numbers,
                tables: tables,
              ),
            ),
            TabEntry(
              'Quân Đội',
              ArmyPage(settings: settings, numbers: numbers, tables: tables),
            ),
            TabEntry(
              'Năng Lực',
              TalentPage(settings: settings, numbers: numbers, tables: tables),
            ),
            TabEntry(
              'Trang Bị',
              GearPage(settings: settings, numbers: numbers, tables: tables),
            ),
          ],
        ),
      ),
      TabEntry(
        'Anh Hùng',
        HeroSettingsPage(
          settings: settings,
          numbers: numbers,
          tables: tables,
          fighter: fighter,
        ),
      ),
      TabEntry(
        'Cộng Sự',
        FamiliarPage(settings: settings, numbers: numbers, tables: tables),
      ),
      TabEntry(
        'Kinh tế & sự kiện',
        TabStrip(
          tabs: [
            TabEntry(
              'Thuyền Hàng',
              CargoPage(
                settings: settings,
                numbers: numbers,
                tables: tables,
                ledger: ledger,
              ),
            ),
            TabEntry(
              'Ngọc / Xu',
              GemsCoinsPage(settings: settings, tables: tables),
            ),
            TabEntry(
              'Đại Hội Bang Phái',
              FestPage(settings: settings, numbers: numbers, tables: tables),
            ),
            TabEntry('Lượt miễn phí', FreeTurnsPage(settings: settings)),
          ],
        ),
      ),
    ],
  );
}
