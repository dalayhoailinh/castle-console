import '../../features/ledger/domain/entities/cargo_trade.dart';
import '../../features/link/data/guard_file_store.dart';
import '../../features/link/domain/entities/account_order.dart';
import '../../features/link/domain/entities/account_view.dart';
import '../../features/link/domain/entities/link_report.dart';
import '../../features/link/domain/entities/log_page.dart';
import '../../features/link/domain/entities/pairing.dart';
import '../../features/link/domain/entities/phone_self.dart';
import '../../features/link/domain/entities/phone_vitals.dart';
import '../../features/link/domain/repositories/account_line.dart';
import '../../features/link/domain/repositories/guard_store.dart';
import '../../features/link/domain/repositories/windows_link.dart';
import '../../features/link/presentation/guard_shift.dart';
import '../../features/logs/domain/entities/log_entry.dart';
import '../paths/repo_paths.dart';
import 'no_game.dart';
import 'phone_game.dart';
import 'phone_injection.dart';

class NoPhoneGame implements PhoneGame {
  const NoPhoneGame();

  @override
  GuardStore store(RepoPaths paths) => GuardFileStore(paths);

  @override
  WindowsLink windows(RepoPaths paths, Pairing pairing, List<String> learned) =>
      const NoWindows();

  @override
  AccountLine get service => const NoWindows();

  @override
  Future<GuardPost> post(
    int userId, {
    required RepoPaths paths,
    required void Function(String text) alarm,
  }) => PhonePost.open(
    userId,
    paths: paths,
    alarm: alarm,
    line: (_) => const NoGameLine(),
  );

  @override
  void Function() serve(GuardShift shift) => () {};

  @override
  Future<void> cleanUp(RepoPaths paths) async {}
}

class NoWindows implements WindowsLink {
  static const _absent = LinkException(LinkFailure.absent);

  const NoWindows();

  @override
  Future<AccountView> watch(String ref, ViewCursor from) =>
      Future.error(_absent);

  @override
  Future<void> order(String ref, AccountOrder order) => Future.error(_absent);

  @override
  Future<LinkReport> report({PhoneSelf? self}) => Future.error(_absent);

  @override
  Future<LogPage> older(String ref, LogCursor? before) => Future.error(_absent);

  @override
  Future<LogPage> newer(String ref, LogCursor after) => Future.error(_absent);

  @override
  Future<void> pushLog(String ref, List<LogEntry> lines) =>
      Future.error(_absent);

  @override
  Future<void> pushTrades(String ref, List<CargoTrade> trades) =>
      Future.error(_absent);

  @override
  Future<void> pushVitals(List<PhoneVitals> samples) => Future.error(_absent);

  @override
  Future<bool> installIcons() async => false;

  @override
  Future<bool> installKit() async => false;

  @override
  Future<bool> installTables() async => false;

  @override
  Future<bool> online() async => false;
}
