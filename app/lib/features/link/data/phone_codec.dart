import '../domain/entities/phone_vitals.dart';
import 'link_codec.dart';

abstract final class PhoneCodec {
  static Json vitals(PhoneVitals v) => {
    'at': v.at.millisecondsSinceEpoch,
    'battery': v.battery,
    'charging': v.charging,
    'heat': v.batteryCelsius,
    'net': v.net.name,
    'saver': v.batterySaverOn,
    'dozing': v.dozing,
    'exempt': v.batterySaverExempt,
    'memory': v.memoryMb,
    'starts': v.guardStarts,
    'duty': v.accountsHeld,
    'exits': [
      for (final e in v.exits)
        {'at': e.at.millisecondsSinceEpoch, 'reason': e.reason},
    ],
  };

  static DateTime _time(Object? ms) =>
      DateTime.fromMillisecondsSinceEpoch(ms! as int);

  static PhoneVitals readVitals(Map<Object?, Object?> json) => PhoneVitals(
    at: _time(json['at']),
    battery: (json['battery'] as int?) ?? 0,
    charging: json['charging'] == true,
    batteryCelsius: (json['heat'] as num?)?.toDouble(),
    net: PhoneNet.values.asNameMap()[json['net']] ?? PhoneNet.other,
    batterySaverOn: json['saver'] == true,
    dozing: json['dozing'] == true,
    batterySaverExempt: json['exempt'] == true,
    memoryMb: (json['memory'] as int?) ?? 0,
    guardStarts: (json['starts'] as int?) ?? 0,
    accountsHeld: (json['duty'] as int?) ?? 0,
    exits: [
      for (final e in (json['exits'] as List<Object?>?) ?? const [])
        if (e is Map) PhoneExit(_time(e['at']), '${e['reason']}'),
    ],
  );
}
