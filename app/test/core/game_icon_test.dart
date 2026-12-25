import 'package:app/core/widgets/game_icon.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('building art changes with the level, as in the game', () {
    expect(
      [
        for (final level in [1, 8, 9, 16, 17, 24, 25, 26])
          GameIcon.artStage(1, level),
      ],
      [1, 1, 2, 2, 3, 3, 4, 5],
    );
    expect(
      [
        for (final level in [2, 3, 6, 9]) GameIcon.artStage(16, level),
      ],
      [1, 2, 3, 4],
    );
  });
}
