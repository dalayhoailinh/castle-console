import 'package:flutter_test/flutter_test.dart';

import 'helpers/architecture_rules.dart';

const allowedImports = {
  'dart:async',
  'dart:convert',
  'dart:developer',
  'dart:io',
  'dart:math',
  'dart:ui',
  'package:app/',
  'package:equatable/',
  'package:flutter/',
  'package:flutter_bloc/',
  'package:flutter_test/',
  'package:get_it/',
  'package:intl/',
  'package:mobile_scanner/',
  'package:qr/',
};

final hexNumber = RegExp('0x[0-9a-f]', caseSensitive: false);
final hexText = RegExp(
  '''['"](?=[^'"]*[a-f])(?=[^'"]*[0-9])[0-9a-f ]{12,}['"]''',
  caseSensitive: false,
);
final rawBytes = RegExp(r'\b(Uint8List|ByteData|ByteBuffer|Endian)\b');
final colour = RegExp(r'Color\(0x[0-9A-Fa-f]{8}\)');

const coloursOnly = {
  'lib/core/theme/app_theme.dart': 'the palette of the app',
  'lib/features/stage_fight/presentation/goal_tree_cells.dart':
      'amber of the goal tree',
  'lib/features/stage_fight/presentation/goal_tree_layout.dart':
      'amber of the goal tree lines',
};
// Entry points with a game, absent from the public copy
const gameEntries = {'lib/main_game.dart', 'lib/main_guard_game.dart'};
const wholeFiles = {'test/no_bytes_test.dart': 'names what it looks for'};

String? problemOf(String path, String line) {
  final text = coloursOnly.containsKey(path)
      ? line.replaceAll(colour, '')
      : line;
  if (rawBytes.hasMatch(text)) return 'kiểu dữ liệu byte';
  if (hexNumber.hasMatch(text) || hexText.hasMatch(text)) return 'số hex';
  final uri = importPattern.firstMatch(line)?.group(1);
  if (uri == null || !uri.contains(':')) return null;
  if (gameEntries.contains(path)) return null;
  return allowedImports.any(uri.startsWith) ? null : 'import ngoài danh sách';
}

void main() {
  final files = {...dartSources('lib'), ...dartSources('test')}
    ..removeWhere((path, _) => wholeFiles.containsKey(path));

  test('no bytes, no hex, no import outside the list', () {
    final found = [
      for (final MapEntry(key: path, value: lines) in files.entries)
        for (final (index, line) in lines.indexed)
          if (problemOf(path, line) case final problem?)
            '$path:${index + 1}: $problem: ${line.trim()}',
    ];
    expect(
      found,
      isEmpty,
      reason:
          'app/ chỉ nhận tin đã dịch, không đọc byte. Việc với byte nằm ở phần nối với game; '
          'chỗ dùng chính đáng (như màu của UI) thì thêm ngoại lệ kèm lý do.\n'
          '${found.join('\n')}',
    );
  });

  test('every exception still points at a file that needs it', () {
    for (final path in coloursOnly.keys) {
      expect(files[path]?.any(colour.hasMatch), isTrue, reason: path);
    }
  });
}
