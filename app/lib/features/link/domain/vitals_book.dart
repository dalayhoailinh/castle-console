import 'entities/phone_vitals.dart';

abstract final class VitalsBook {
  static const every = Duration(minutes: 5);
  static const kept = Duration(hours: 48);

  static List<PhoneVitals>? add(List<PhoneVitals> book, PhoneVitals next) {
    final last = book.lastOrNull;
    if (last != null &&
        next.at.difference(last.at) < every &&
        !next.differsFrom(last)) {
      return null;
    }
    return [
      for (final v in book)
        if (next.at.difference(v.at) <= kept) v,
      next,
    ];
  }

  // Percent an hour off the charger; null: too little seen
  static double? drain(
    List<PhoneVitals> book, {
    required bool Function(PhoneVitals) where,
  }) {
    var percent = 0;
    var minutes = 0;
    for (var i = 1; i < book.length; i++) {
      final (a, b) = (book[i - 1], book[i]);
      final span = b.at.difference(a.at).inMinutes;
      if (a.charging || b.charging || span > 15 || !where(a)) continue;
      percent += a.battery - b.battery;
      minutes += span;
    }
    return minutes < 60 ? null : percent * 60 / minutes;
  }

  static List<PhoneExit> exits(List<PhoneVitals> book) => [
    for (final v in book) ...v.exits,
  ];
}
