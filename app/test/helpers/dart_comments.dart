List<String> dartComments(String source) {
  final comments = <String>[];
  final open = <_Scope>[];
  var at = 0;
  while (at < source.length) {
    final scope = open.lastOrNull;
    if (scope is _Text) {
      if (source.startsWith(scope.quote, at)) {
        open.removeLast();
        at += scope.quote.length;
      } else if (!scope.raw && source[at] == r'\') {
        at += 2;
      } else if (!scope.raw && source.startsWith(r'${', at)) {
        open.add(_Interpolation());
        at += 2;
      } else {
        at++;
      }
      continue;
    }
    if (source.startsWith('//', at) || source.startsWith('/*', at)) {
      final block = source[at + 1] == '*';
      final found = source.indexOf(block ? '*/' : '\n', at);
      final end = found < 0 ? source.length : found + (block ? 2 : 0);
      comments.add(source.substring(at, end).trim());
      at = end;
      continue;
    }
    final char = source[at];
    if (char == "'" || char == '"') {
      final quote = source.startsWith(char * 3, at) ? char * 3 : char;
      open.add(_Text(quote, raw: _isRaw(source, at)));
      at += quote.length;
      continue;
    }
    if (scope is _Interpolation) {
      if (char == '{') scope.depth++;
      if (char == '}' && scope.depth-- == 0) open.removeLast();
    }
    at++;
  }
  return comments;
}

bool _isRaw(String source, int quoteAt) =>
    quoteAt > 0 &&
    source[quoteAt - 1] == 'r' &&
    (quoteAt < 2 || !RegExp(r'\w').hasMatch(source[quoteAt - 2]));

sealed class _Scope {}

final class _Text extends _Scope {
  final String quote;
  final bool raw;

  _Text(this.quote, {required this.raw});
}

final class _Interpolation extends _Scope {
  var depth = 0;
}
