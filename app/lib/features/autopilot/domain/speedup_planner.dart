abstract final class SpeedupPlanner {
  // Biggest first, then one within the excess; item -> count
  static Map<int, int> pick({
    required int secondsLeft,
    required Map<int, (int minutes, int owned)> items,
    required int excessSeconds,
    int maxItemMinutes = 0, // 0 = any size
  }) {
    final usable = [
      for (final MapEntry(key: item, value: (minutes, owned)) in items.entries)
        if (owned > 0 && (maxItemMinutes == 0 || minutes <= maxItemMinutes))
          (item, minutes * 60, owned),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    final picks = <int, int>{};
    var left = secondsLeft;
    for (final (item, seconds, owned) in usable) {
      final n = (left ~/ seconds).clamp(0, owned);
      if (n > 0) picks[item] = n;
      left -= n * seconds;
    }
    if (left > 0) {
      for (final (item, seconds, owned) in usable.reversed) {
        if ((picks[item] ?? 0) < owned &&
            seconds >= left &&
            seconds - left <= excessSeconds) {
          picks[item] = (picks[item] ?? 0) + 1;
          break;
        }
      }
    }
    return picks;
  }
}
