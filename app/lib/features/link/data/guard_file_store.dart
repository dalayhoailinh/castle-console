import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../../core/paths/repo_paths.dart';
import '../domain/entities/guard_memo.dart';
import '../domain/entities/pairing.dart';
import '../domain/entities/phone_vitals.dart';
import '../domain/repositories/guard_store.dart';
import 'link_codec.dart';
import 'phone_codec.dart';
import 'safe_file.dart';

class GuardFileStore implements GuardStore {
  final RepoPaths paths;

  const GuardFileStore(this.paths);

  File get _pairing => fileIn(paths.link, 'pairing.json');
  File get _config => fileIn(paths.link, 'config.json');
  File get _memo => fileIn(paths.link, 'memo.json');
  File get _pending => fileIn(paths.link, 'pending.json');
  File get _vitals => fileIn(paths.link, 'vitals.json');

  @override
  Future<Pairing?> pairing() async {
    final json = await readJson(_pairing);
    return json == null ? null : Pairing.decode(jsonEncode(json));
  }

  @override
  Future<void> savePairing(Pairing? pairing) async {
    final old = await this.pairing();
    final same = pairing != null && listEquals(old?.key, pairing.key);
    if (!same) await forget();
    if (pairing != null) await writeWhole(_pairing, pairing.encode());
  }

  @protected
  Future<void> forget() async {
    for (final folder in [paths.accounts, paths.settings, paths.link]) {
      if (await folder.exists()) await folder.delete(recursive: true);
    }
  }

  @override
  Future<GuardConfig> config() async =>
      LinkCodec.readConfig(await readJson(_config) ?? const {});

  @override
  Future<void> saveConfig(GuardConfig config) =>
      writeWhole(_config, jsonEncode(LinkCodec.config(config)));

  @override
  Future<GuardMemo> memo() async {
    final json = await readJson(_memo);
    if (json == null) return const GuardMemo();
    try {
      return LinkCodec.readMemo(json);
    } on Object {
      return const GuardMemo();
    }
  }

  @override
  Future<void> saveMemo(GuardMemo memo) =>
      writeWhole(_memo, jsonEncode(LinkCodec.memo(memo)));

  @override
  Future<Map<String, int>> accounts() async =>
      ((await readJson(fileIn(paths.link, 'accounts.json'))) ?? const {})
          .cast<String, int>();

  @override
  Future<Map<String, Map<String, Object?>>> pending() async => {
    for (final MapEntry(:key, :value)
        in ((await readJson(_pending)) ?? const {}).entries)
      if (value is Json) key: value,
  };

  @override
  Future<void> savePending(Map<String, Map<String, Object?>> edits) =>
      writeWhole(_pending, jsonEncode(edits));

  @override
  Future<List<PhoneVitals>> vitals() async {
    final json = await readJson(_vitals);
    try {
      return [
        for (final v in (json?['book'] as List<Object?>?) ?? const [])
          PhoneCodec.readVitals(v! as Json),
      ];
    } on Object {
      return const [];
    }
  }

  @override
  Future<void> saveVitals(List<PhoneVitals> book) => writeWhole(
    _vitals,
    jsonEncode({
      'book': [for (final v in book) PhoneCodec.vitals(v)],
    }),
  );
}
