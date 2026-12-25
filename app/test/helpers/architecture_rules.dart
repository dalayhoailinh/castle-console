import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'dart_comments.dart';

const maxFileLines = 500;
const maxCommentWords = 10;
const maxCommentsPerFile = 5;
final toolDirective = RegExp(
  r'^// (ignore(_for_file)?:|dart format (on|off)$)',
);
final privateFolders = RegExp(r'\b(notes|captures|local)/');
final stopgapWords = RegExp(
  r'\b(todo|fixme|hack|xxx|workaround|temporary|temporarily|for now)\b|\btạm\b',
  caseSensitive: false,
);
const ioPrefixes = {
  'dart:io',
  'dart:ffi',
  'dart:isolate',
  'package:ffi/',
  'package:win32/',
};
const noLoophole = 'Sửa đúng gốc, không // ignore.';
const importFixes = {
  'domain → Flutter': 'domain chỉ giữ kiểu dữ liệu và luật thuần: đưa phần cần Flutter ra presentation.',
  'domain → I/O': 'domain không đọc file, socket, FFI: khai báo interface ở domain, cài ở data, tiêm qua constructor.',
  'domain → data': 'đảo phụ thuộc: domain khai báo interface, data cài đặt.',
  'domain → presentation':
      'domain không biết giao diện: chuyển phần đó lên presentation.',
  'data → presentation':
      'data trả entity của domain; presentation tự đọc entity.',
  'presentation → data': 'thêm hàm vào repository (interface ở domain, cài ở data) rồi Cubit gọi hàm đó; chỉ core/di lắp ráp data.',
  'core → feature': 'core dùng chung không biết feature: chuyển code vào feature, hoặc để core/di lắp ráp.',
};

final importPattern = RegExp(r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''');
final clockOrTimer = RegExp(r'DateTime\.now\(|\bTimer[.(]|Future\.delayed\(');
final reasonWords = RegExp(
  r'(?<!\p{L})(vì|để|because|so that)(?!\p{L})',
  caseSensitive: false,
  unicode: true,
);

Map<String, List<String>> dartSources(String dir) => {
  for (final file in Directory(dir).listSync(recursive: true).whereType<File>())
    if (file.path.endsWith('.dart'))
      file.path.replaceAll(r'\', '/'): file.readAsLinesSync(),
};

String? layerOf(String path) {
  if (!path.startsWith('lib/features/')) return null;
  final parts = path.split('/');
  return parts.length > 3 ? parts[3] : null;
}

String resolve(String from, String uri, List<String> ownPackages) {
  for (final own in ownPackages) {
    if (uri.startsWith(own)) return uri.replaceFirst(own, 'lib/');
  }
  if (uri.startsWith('package:') || uri.startsWith('dart:')) return uri;
  final parts = from.split('/')..removeLast();
  for (final segment in uri.split('/')) {
    if (segment == '..') {
      parts.removeLast();
    } else if (segment != '.') {
      parts.add(segment);
    }
  }
  return parts.join('/');
}

String? domainRule(String target, String? dest) {
  if (target.startsWith('package:flutter/')) return 'domain → Flutter';
  if (ioPrefixes.any(target.startsWith)) return 'domain → I/O';
  if (dest == 'data' || dest == 'presentation') return 'domain → $dest';
  return null;
}

String? brokenRule(String from, String target) {
  final source = layerOf(from);
  final dest = target.startsWith('lib/') ? layerOf(target) : null;
  if (source == 'domain') return domainRule(target, dest);
  if (source == 'data' && dest == 'presentation') return 'data → presentation';
  if (source == 'presentation' && dest == 'data') return 'presentation → data';
  final sharedCore =
      from.startsWith('lib/core/') && !from.startsWith('lib/core/di/');
  if (sharedCore && target.startsWith('lib/features/')) return 'core → feature';
  return null;
}

int commentProblems(List<String> lines) {
  var problems = 0;
  var previousWasComment = false;
  for (final line in lines) {
    final text = line.trim();
    final isComment = text.startsWith('//') && !text.startsWith('// ignore');
    if (isComment) {
      final words = text
          .replaceFirst(RegExp('^/+'), '')
          .trim()
          .split(RegExp(r'\s+'));
      if (previousWasComment) problems++;
      if (words.length > maxCommentWords) problems++;
      if (reasonWords.hasMatch(text)) problems++;
    }
    previousWasComment = isComment;
  }
  return problems;
}

// ownPackages: every package with these layers, like 'package:app/'
void architectureTests(List<String> ownPackages) {
  final libFiles = dartSources('lib');
  final testFiles = dartSources('test');
  final allFiles = {...libFiles, ...testFiles};

  test('layers import in the allowed direction', () {
    final fresh = <String>[];
    for (final MapEntry(key: path, value: lines) in libFiles.entries) {
      for (final line in lines) {
        final uri = importPattern.firstMatch(line)?.group(1);
        if (uri == null) continue;
        final target = resolve(path, uri, ownPackages);
        final rule = brokenRule(path, target);
        if (rule == null) continue;
        fresh.add('$path -> $target\n  $rule: ${importFixes[rule]}');
      }
    }
    expect(
      fresh,
      isEmpty,
      reason: 'Import sai chiều:\n${fresh.join('\n')}\n$noLoophole',
    );
  });

  test('domain stays pure: no clock, no timers', () {
    final found = [
      for (final MapEntry(key: path, value: lines) in libFiles.entries)
        if (layerOf(path) == 'domain')
          for (final (index, line) in lines.indexed)
            if (clockOrTimer.hasMatch(line))
              '$path:${index + 1}: ${line.trim()}',
    ];
    expect(
      found,
      isEmpty,
      reason:
          'domain nhận "bây giờ" qua tham số và không tự hẹn giờ; đồng hồ và Timer ở presentation / data.\n'
          '${found.join('\n')}\n$noLoophole',
    );
  });

  test('files in lib stay small', () {
    final sizes = {
      for (final MapEntry(key: path, value: lines) in libFiles.entries)
        path: lines.length,
    };
    final over = [
      for (final MapEntry(key: path, value: size) in sizes.entries)
        if (size > maxFileLines) "  '$path': $size,",
    ];
    expect(
      over,
      isEmpty,
      reason:
          'File trong lib/ dài quá $maxFileLines dòng:\n${over.join('\n')}\n'
          'Tách theo trách nhiệm (mỗi phần một lý do để đổi), không cắt cơ học. $noLoophole',
    );
  });

  test('few comments, no stopgap, no private folder', () {
    final over = <String>[];
    for (final MapEntry(key: path, value: lines) in allFiles.entries) {
      final comments = dartComments(lines.join('\n'))
          .where((c) => !toolDirective.hasMatch(c))
          .toList();
      for (final comment in comments) {
        final stopgap = stopgapWords.hasMatch(comment);
        final leaks = privateFolders.hasMatch(comment);
        if (stopgap || leaks) over.add('  $path: $comment');
      }
      if (comments.length > maxCommentsPerFile) {
        over.add('  $path: ${comments.length} comment');
      }
    }
    expect(
      over,
      isEmpty,
      reason:
          'Tối đa $maxCommentsPerFile comment một file (kể cả cuối dòng), không chữa cháy, '
          'không trỏ tới notes/, captures/, local/:\n${over.join('\n')}\n'
          'Chỉ giữ sự thật code không tự nói được: đơn vị, định dạng, giới hạn bên ngoài. '
          'Còn lại xoá hoặc đổi tên. $noLoophole',
    );
  });

  test('comments are short one-line labels', () {
    final counts = {
      for (final MapEntry(key: path, value: lines) in allFiles.entries)
        path: commentProblems(lines),
    };
    final over = [
      for (final MapEntry(key: path, value: count) in counts.entries)
        if (count > 0) "  '$path': $count,",
    ];
    expect(
      over,
      isEmpty,
      reason:
          'Comment là nhãn một dòng tiếng Anh ≤ $maxCommentWords từ, không "vì / để / because / so that", '
          'không nhiều dòng liền nhau; lý do dài để ở commit message. Số lỗi theo file:\n${over.join('\n')}\n$noLoophole',
    );
  });
}
