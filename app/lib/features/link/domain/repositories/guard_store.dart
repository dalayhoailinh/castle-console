import '../entities/guard_memo.dart';
import '../entities/pairing.dart';
import '../entities/phone_vitals.dart';

abstract interface class GuardStore {
  Future<Pairing?> pairing();

  Future<void> savePairing(Pairing? pairing);

  Future<GuardConfig> config();

  Future<void> saveConfig(GuardConfig config);

  Future<GuardMemo> memo();

  Future<void> saveMemo(GuardMemo memo);

  // Accounts in the installed kit: ref -> user id
  Future<Map<String, int>> accounts();

  Future<Map<String, Map<String, Object?>>> pending();

  Future<void> savePending(Map<String, Map<String, Object?>> edits);

  Future<List<PhoneVitals>> vitals();

  Future<void> saveVitals(List<PhoneVitals> book);
}
