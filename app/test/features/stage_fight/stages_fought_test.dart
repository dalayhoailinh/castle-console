import 'package:app/features/account_state/domain/entities/hero_stages.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a new record moves the reach and sets its stars', () {
    final stages = HeroStages(
      normalStars: List.filled(48, 0),
      eliteStars: List.filled(48, 0),
      normalReached: 105,
      eliteReached: 34,
      stamina: 100,
      staminaAt: DateTime(2026, 12, 8),
    );
    final elite = stages.fought(
      stars: 2,
      mode: HeroStages.eliteMode,
      record: 35,
      stamina: 88,
      staminaAt: DateTime(2026, 12, 8),
    );
    expect((elite.eliteReached, elite.stars(2, 35)), (35, 2));
    final normal = stages.fought(
      stars: 3,
      mode: HeroStages.normalMode,
      record: 108,
      stamina: 94,
      staminaAt: DateTime(2026, 12, 8),
    );
    expect((normal.normalReached, normal.stars(1, 108)), (108, 3));
    final lost = stages.fought(
      stars: 0,
      mode: HeroStages.eliteMode,
      record: 34,
      stamina: 99,
      staminaAt: DateTime(2026, 12, 8),
    );
    expect((lost.eliteReached, lost.stars(2, 35)), (34, 0));
  });
}
