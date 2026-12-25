import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('enums saved as numbers in settings keep their order', () {
    expect(ShelterMode.values, [
      ShelterMode.never,
      ShelterMode.always,
      ShelterMode.onAttack,
    ]);
    expect(HuntPriority.values, [
      HuntPriority.any,
      HuntPriority.fullHealth,
      HuntPriority.lowHealth,
      HuntPriority.steal,
    ]);
    expect(BuildPriority.values, [
      BuildPriority.castle,
      BuildPriority.lunarFoundry,
      BuildPriority.resource,
      BuildPriority.academy,
      BuildPriority.manor,
      BuildPriority.barracksInfirmary,
      BuildPriority.monsterHold,
      BuildPriority.familiars,
      BuildPriority.tradingPost,
      BuildPriority.resourceNoManor,
      BuildPriority.trove,
      BuildPriority.workshop,
      BuildPriority.none,
    ]);
  });
}
