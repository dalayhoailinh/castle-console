import '../../features/link/domain/entities/pairing.dart';
import '../../features/link/domain/repositories/account_line.dart';
import '../../features/link/domain/repositories/guard_store.dart';
import '../../features/link/domain/repositories/windows_link.dart';
import '../../features/link/presentation/guard_shift.dart';
import '../paths/repo_paths.dart';

// The phone app gets its game side from here
abstract interface class PhoneGame {
  GuardStore store(RepoPaths paths);

  WindowsLink windows(RepoPaths paths, Pairing pairing, List<String> learned);

  // The background service, asked by the screens
  AccountLine get service;

  Future<GuardPost> post(
    int userId, {
    required RepoPaths paths,
    required void Function(String text) alarm,
  });

  // Returns what closes it again
  void Function() serve(GuardShift shift);

  Future<void> cleanUp(RepoPaths paths);
}
