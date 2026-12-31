import 'dart:convert';
import 'dart:io';

/// A developer who types the given lines and then only presses Enter.
class TypedLines implements Stdin {
  /// Creates the developer, with the lines in the order they are typed.
  TypedLines(List<String> lines) : _lines = [...lines];

  final List<String> _lines;

  @override
  bool get hasTerminal => false;

  @override
  String? readLineSync({
    Encoding encoding = systemEncoding,
    bool retainNewlines = false,
  }) => _lines.isEmpty ? '' : _lines.removeAt(0);

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
