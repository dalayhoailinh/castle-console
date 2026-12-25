import 'core/di/no_phone_game.dart';
import 'core/di/phone_app.dart';

Future<void> main() => runPhoneApp(const NoPhoneGame());

// Android starts this one by name, in its own engine
@pragma('vm:entry-point')
Future<void> guardMain(List<String> args) =>
    runGuard(args, const NoPhoneGame());
