/// Maps a Dart type string to a sensible literal for generated test scaffolding.
class MockValueGenerator {
  MockValueGenerator._();

  /// Returns a literal expression suitable for use as a **method parameter**
  /// in test arrange blocks (e.g. `final url = '';`).
  static String forType(String rawType) {
    final type = rawType.replaceAll('?', '').trim();

    if (type.startsWith('List<') || type == 'List') return 'const []';
    if (type.startsWith('Map<') || type == 'Map') return 'const {}';
    if (type.startsWith('Set<') || type == 'Set') return 'const {}';
    if (type.startsWith('Future<')) {
      final inner = _generic(type);
      return 'Future.value(${forType(inner)})';
    }
    if (type.startsWith('Stream<')) return 'const Stream.empty()';

    switch (type) {
      case 'String':
        return "''";
      case 'int':
        return '0';
      case 'double':
        return '0.0';
      case 'num':
        return '0';
      case 'bool':
        return 'false';
      case 'dynamic':
      case 'Object':
        return 'null';
      case 'void':
        return '';
      case 'DateTime':
        return 'DateTime(2024)';
      case 'Duration':
        return 'Duration.zero';
      case 'Uri':
        return "Uri.parse('https://example.com')";
      default:
        // Unknown / custom type used as a parameter — construct a minimal
        // instance via the same `.empty()` convention used for repository
        // stub return values. A `Fake` from mocktail is only meant to be used
        // as an `any()`/`registerFallbackValue` matcher, not as a real value
        // fed into the notifier's own logic, and no `Fake$type` class is ever
        // generated, so using it here would produce a non-compiling test.
        return _constructed(type, forType);
    }
  }

  /// Returns a literal expression suitable for use as a **repository stub
  /// return value** inside `thenAnswer` / `thenReturn`.
  ///
  /// Rules:
  ///   - `void` / `Future<void>`           → `null`
  ///   - nullable types (`T?`)              → `null`
  ///   - primitives                         → literal (`''`, `0`, `false`, …)
  ///   - `List<CustomType>`                 → `[CustomType.empty()]`
  ///   - `List<primitive>`                  → `[]`
  ///   - custom / entity class              → `ClassName.empty()`
  static String forReturnType(String rawType) {
    final nullable = rawType.trim().endsWith('?');
    final type = rawType.replaceAll('?', '').trim();

    // Unwrap Future<T>/FutureOr<T> to operate on the inner type.
    final inner = _isFutureWrapped(type) ? _generic(type) : type;
    final innerNullable = inner.trim().endsWith('?');
    final innerClean = inner.replaceAll('?', '').trim();

    // void / Future<void>
    if (innerClean == 'void' || innerClean.isEmpty) return 'null';

    // Explicitly nullable → null is the simplest valid value.
    if (nullable || innerNullable) return 'null';

    // List<T> — check whether T is a custom type or a primitive.
    if (innerClean.startsWith('List<')) {
      final itemType = _generic(innerClean).replaceAll('?', '').trim();
      if (isPrimitive(itemType) || itemType == 'dynamic') return '[]';
      return '[$itemType.empty()]';
    }

    if (innerClean.startsWith('Map<') || innerClean == 'Map') return 'const {}';
    if (innerClean.startsWith('Set<') || innerClean == 'Set') return 'const {}';

    // Primitives
    switch (innerClean) {
      case 'String':
        return "''";
      case 'int':
        return '0';
      case 'double':
        return '0.0';
      case 'num':
        return '0';
      case 'bool':
        // A dependency's bool is almost always a gate — `isLoggedIn()`,
        // `exists()`, `canRetry()` — and `true` is the answer that lets the
        // action carry on to the rest of its calls, which the success test
        // then verifies. `false` takes the early exit and verifies nothing.
        return 'true';
      case 'dynamic':
      case 'Object':
        return 'null';
      case 'DateTime':
        return 'DateTime(2024)';
      case 'Duration':
        return 'Duration.zero';
      case 'Uri':
        return "Uri.parse('https://example.com')";
    }

    // Custom / entity class → use the `.empty()` named constructor.
    return _constructed(innerClean, forReturnType);
  }

  /// A type parameter (`T`, `K`, `E1`): a class cannot be told from its name.
  static final RegExp _typeParameter = RegExp(r'^[A-Z][0-9]?$');

  /// A value for a [type] that is neither a primitive nor a collection.
  ///
  /// A record is built field by field with [valueOf], a type parameter has
  /// no constructor to call and gets an untyped `null` (it parses and
  /// compiles, and the test says plainly where it needs a real value), and
  /// anything else is a class with the `.empty()` convention.
  static String _constructed(String type, String Function(String) valueOf) {
    if (type.startsWith('(') && type.endsWith(')')) {
      return _recordValue(type, valueOf);
    }
    if (_typeParameter.hasMatch(type)) return 'null as dynamic';
    return '$type.empty()';
  }

  /// A record literal for `(int, String)` or `({int a, String b})`: each
  /// field gets the value its own type would.
  static String _recordValue(String type, String Function(String) valueOf) {
    final body = type.substring(1, type.length - 1).trim();
    final namedStart = _topLevelIndex(body, '{');
    final positional = namedStart == -1 ? body : body.substring(0, namedStart);
    final named = namedStart == -1
        ? ''
        : body.substring(namedStart + 1, body.lastIndexOf('}'));

    String fieldType(String field) {
      // `int count` is a named position: the type is all but the last word.
      final words = _splitTopLevel(field.trim(), ' ');
      return words.length > 1
          ? words.sublist(0, words.length - 1).join(' ')
          : words.single;
    }

    String fieldName(String field) => _splitTopLevel(field.trim(), ' ').last;

    final parts = [
      for (final field in _splitTopLevel(positional, ','))
        if (field.trim().isNotEmpty) valueOf(fieldType(field)),
      for (final field in _splitTopLevel(named, ','))
        if (field.trim().isNotEmpty)
          '${fieldName(field)}: ${valueOf(fieldType(field))}',
    ];
    // A one-field positional record needs its trailing comma.
    if (parts.length == 1 && namedStart == -1) return '(${parts.single},)';
    return '(${parts.join(', ')})';
  }

  /// The index of the first [char] in [text] outside any `<>`, `()`, `{}`.
  static int _topLevelIndex(String text, String char) {
    var depth = 0;
    for (var i = 0; i < text.length; i++) {
      final c = text[i];
      if (depth == 0 && c == char) return i;
      if ('<({'.contains(c)) depth++;
      if ('>)}'.contains(c)) depth--;
    }
    return -1;
  }

  /// [text] cut at every [separator] that sits outside `<>`, `()` and `{}`.
  static List<String> _splitTopLevel(String text, String separator) {
    final parts = <String>[];
    var depth = 0;
    var start = 0;
    for (var i = 0; i < text.length; i++) {
      final c = text[i];
      if ('<({'.contains(c)) depth++;
      if ('>)}'.contains(c)) depth--;
      if (depth == 0 && c == separator) {
        if (i > start) parts.add(text.substring(start, i));
        start = i + 1;
      }
    }
    if (start < text.length) parts.add(text.substring(start));
    return parts;
  }

  /// Extracts the leaf custom type from a return type string, unwrapping
  /// `Future<T>` and `List<T>`. Returns `null` for primitives, void, and
  /// nullable types (which stub as `null` and need no import).
  ///
  /// Examples:
  ///   `Future<UserEntity>`       → `UserEntity`
  ///   `Future<List<UserEntity>>` → `UserEntity`
  ///   `Future<void>`             → `null`
  ///   `Future<String?>`          → `null`
  ///   `Future<String>`           → `null`
  ///   `Stream<List<UserEntity>>` → `null`
  static String? extractCustomType(String rawType) {
    final nullable = rawType.trim().endsWith('?');
    if (nullable) return null;

    final type = rawType.replaceAll('?', '').trim();

    // A Stream is stubbed as `const Stream.empty()`, which names no type, so
    // importing its element type would only be an unused import.
    if (type == 'Stream' || type.startsWith('Stream<')) return null;

    // Unwrap Future<T>/FutureOr<T>
    final inner = _isFutureWrapped(type) ? _generic(type) : type;
    final innerNullable = inner.trim().endsWith('?');
    if (innerNullable) return null;

    final innerClean = inner.replaceAll('?', '').trim();

    if (innerClean == 'void' || innerClean.isEmpty) return null;

    // Unwrap List<T>
    final candidate = innerClean.startsWith('List<')
        ? _generic(innerClean)
        : innerClean;
    final candidateClean = candidate.replaceAll('?', '').trim();

    if (isPrimitive(candidateClean) || candidateClean == 'dynamic') return null;
    if (candidateClean.startsWith('Map<') ||
        candidateClean.startsWith('Set<')) {
      return null;
    }

    // Still generic or otherwise not a bare class name (`Either<A, B>`, a
    // record, a function type): no file name can be derived from it, and a
    // guessed import of `either<a, b>.dart` is a compile error.
    if (!_bareClassName.hasMatch(candidateClean)) return null;

    return candidateClean;
  }

  /// A Dart class name: an identifier starting with a capital letter
  /// (`OrdersModel`, `_PrivateState`, `UserV2`).
  static final _bareClassName = RegExp(r'^_?[A-Z][A-Za-z0-9_$]*$');

  /// Whether [type] is a `Future<T>`/`FutureOr<T>` wrapper whose inner type
  /// carries the actual stub value.
  static bool _isFutureWrapped(String type) =>
      type.startsWith('Future<') || type.startsWith('FutureOr<');

  static String _generic(String type) {
    final s = type.indexOf('<') + 1;
    final e = type.lastIndexOf('>');
    if (s > 0 && e > s) return type.substring(s, e).trim();
    return 'dynamic';
  }

  /// Returns `true` when [type] is one of the primitive literal types.
  static bool isPrimitive(String type) {
    const primitives = {
      'String',
      'int',
      'double',
      'bool',
      'num',
      'dynamic',
      'Object',
      'void',
      'DateTime',
      'Duration',
      'Uri',
    };
    return primitives.contains(type.replaceAll('?', ''));
  }
}
