import 'package:app/features/autopilot/domain/refusals.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('rests: a gone target, a full state, the third time a day', () {
    final rests = RefusalRests();
    final at = DateTime(2026, 12, 22);
    Duration? next(RefusalCause cause, {bool urgent = false, DateTime? now}) =>
        rests.next('key', cause, now ?? at, urgent: urgent);
    expect(next(RefusalCause.target), RefusalRests.target);
    expect(next(RefusalCause.state, urgent: true), RefusalRests.urgentState);
    expect(next(RefusalCause.rate, urgent: true), RefusalRests.urgentRate);
    for (var i = 0; i < 5; i++) {
      expect(next(RefusalCause.rate), RefusalRests.rate);
    }
    expect(next(RefusalCause.state), RefusalRests.state);
    expect(next(RefusalCause.state), RefusalRests.state);
    rests.taken('key');
    expect(next(RefusalCause.state), RefusalRests.state);
    expect(next(RefusalCause.state), RefusalRests.state);
    expect(next(RefusalCause.state), isNull);
    expect(next(RefusalCause.state), RefusalRests.state);
    final later = at.add(RefusalRests.memory);
    expect(next(RefusalCause.state, now: later), RefusalRests.state);
    expect(next(RefusalCause.state, now: later), RefusalRests.state);
  });
}
