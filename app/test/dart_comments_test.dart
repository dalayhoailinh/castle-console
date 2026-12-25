import 'package:flutter_test/flutter_test.dart';

import 'helpers/dart_comments.dart';

void main() {
  test('finds comments, not slashes inside strings', () {
    const source = r'''
final a = 'http://x'; // tail
/* block
 two lines */
final b = "it's // text ${map['k//']} // text";
final c = r'\'; // after raw
final d = '${{1: '//'}[1]}'; // after braces
''';
    expect(dartComments(source), [
      '// tail',
      '/* block\n two lines */',
      '// after raw',
      '// after braces',
    ]);
  });
}
