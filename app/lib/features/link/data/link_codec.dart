import '../domain/duty_rules.dart';
import '../domain/entities/guard_memo.dart';
import '../domain/entities/link_report.dart';

typedef Json = Map<String, Object?>;

abstract final class LinkCodec {
  static int? _ms(DateTime? at) => at?.millisecondsSinceEpoch;

  static DateTime? _time(Object? ms) =>
      ms is int ? DateTime.fromMillisecondsSinceEpoch(ms) : null;

  static DateTime _at(Object? ms) =>
      _time(ms) ?? (throw const FormatException('no time'));

  static T _named<T extends Enum>(List<T> values, Object? name) =>
      values.where((v) => v.name == name).firstOrNull ??
      (throw FormatException('unknown $T'));

  static Json report(LinkReport r) => {
    'at': _ms(r.at),
    'kit': r.kitHash,
    'tables': r.tablesHash,
    'addresses': r.addresses,
    'accounts': [
      for (final a in r.accounts)
        {
          'ref': a.ref,
          'name': a.name,
          'state': a.state.name,
          'since': _ms(a.since),
          'restart': _ms(a.restartAt),
          'yields': a.yields.inSeconds,
        },
    ],
  };

  static LinkReport readReport(Json json) => LinkReport(
    at: _at(json['at']),
    kitHash: json['kit']! as String,
    tablesHash: json['tables']! as String,
    addresses: (json['addresses']! as List<Object?>).cast<String>(),
    accounts: [
      for (final a in (json['accounts']! as List<Object?>).cast<Json>())
        AccountReport(
          ref: a['ref']! as String,
          name: a['name']! as String,
          state: _named(WindowsState.values, a['state']),
          since: _at(a['since']),
          restartAt: _time(a['restart']),
          yields: Duration(seconds: (a['yields'] as int?) ?? 1800),
        ),
    ],
  );

  static Json config(GuardConfig c) => {
    'enabled': c.enabled,
    'send': c.send,
    'work': c.dailyWork,
  };

  static GuardConfig readConfig(Json json) => GuardConfig(
    enabled: json['enabled'] == true,
    send: json['send'] == true,
    dailyWork: json['work'] == true,
  );

  static Json memo(GuardMemo m) => {
    'beat': _ms(m.beatAt),
    'knock': m.knock?.name,
    'silent': m.silent,
    'answered': _ms(m.answeredAt),
    'report': m.report == null ? null : report(m.report!),
    'kit': m.kitHash,
    'tables': m.tablesHash,
    'rest': {
      for (final MapEntry(:key, :value) in m.restUntil.entries) key: _ms(value),
    },
    'duty': m.duty,
    'gap': m.longestGap.inSeconds,
    'gapFrom': _ms(m.gapFrom),
    'vitalsSent': _ms(m.vitalsSent),
  };

  static GuardMemo readMemo(Json json) => GuardMemo(
    beatAt: _time(json['beat']),
    knock: Knock.values.where((k) => k.name == json['knock']).firstOrNull,
    silent: json['silent'] is int ? json['silent']! as int : 0,
    answeredAt: _time(json['answered']),
    report: json['report'] is Json ? readReport(json['report']! as Json) : null,
    kitHash: json['kit'] as String?,
    tablesHash: json['tables'] as String?,
    restUntil: {
      for (final MapEntry(:key, :value)
          in ((json['rest'] as Json?) ?? const {}).entries)
        key: _at(value),
    },
    duty: ((json['duty'] as Json?) ?? const {}).cast<String, String>(),
    longestGap: Duration(seconds: json['gap'] is int ? json['gap']! as int : 0),
    gapFrom: _time(json['gapFrom']),
    vitalsSent: _time(json['vitalsSent']),
  );
}
