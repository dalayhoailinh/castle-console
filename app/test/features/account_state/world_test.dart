import 'package:app/core/utils/coordinates.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tile coordinates: zone 33 point 53 is X 43 Y 35', () {
    expect(tileXY(33, 53), (43, 35));
    expect(tileText(33, 53), 'X:43 Y:35');
  });
}
