import 'dart:convert';
import 'dart:io';

Future<void> writeWhole(File file, String text) async {
  await file.parent.create(recursive: true);
  final draft = File('${file.path}.new');
  await draft.writeAsString(text, flush: true);
  await draft.rename(file.path);
}

Future<Map<String, Object?>?> readJson(File file) async {
  try {
    if (!await file.exists()) return null;
    final json = jsonDecode(await file.readAsString());
    return json is Map<String, Object?> ? json : null;
  } on FormatException {
    return null;
  } on FileSystemException {
    return null;
  }
}

File fileIn(Directory folder, String name) =>
    File([folder.path, name].join(Platform.pathSeparator));
