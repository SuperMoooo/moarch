import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:dart_style/dart_style.dart';

/// Small edits to Dart source that moarch patches rather than rewrites.
abstract final class DartSource {
  /// Formats [statements] (code that sits inside a function body, indented
  /// two spaces) the way `dart format` would.
  ///
  /// A feature's registrations are built from its name, and how a line
  /// breaks depends on how long that name is, so no template can fix the
  /// shape in advance. The generated project's CI checks the formatting.
  /// Returns [statements] unchanged when they do not parse, so a failure
  /// here never stops a feature from being written.
  static String formatStatements(String statements) {
    final formatted = format('void _() {\n$statements\n}\n');
    if (formatted.startsWith('void _() {\n$statements')) return statements;
    final lines = formatted.trimRight().split('\n');
    // An empty body formats to `void _() {}`: nothing was registered.
    if (lines.length < 3) return '';
    return lines.sublist(1, lines.length - 1).join('\n');
  }

  /// Formats a whole Dart [source] the way `dart format` would, or returns it
  /// unchanged when it does not parse.
  ///
  /// For files a template assembles from options, where how a line breaks
  /// depends on which options are on.
  static String format(String source) {
    try {
      return _separateImportGroups(
        DartFormatter(
          languageVersion: DartFormatter.latestLanguageVersion,
        ).format(source),
      );
    } on FormatterException {
      return source;
    }
  }

  /// Formats one class [member], indented two spaces, the way `dart format`
  /// would.
  static String formatMember(String member) {
    final lines = format('class _ {\n$member\n}\n').trimRight().split('\n');
    return lines.length < 3
        ? member
        : lines.sublist(1, lines.length - 1).join('\n');
  }

  /// Formats [expression] as one entry of a list, [indent] spaces in and with
  /// its trailing comma.
  static String formatListEntry(String expression, {required int indent}) {
    final statement = DartFormatter(
      languageVersion: DartFormatter.latestLanguageVersion,
      indent: indent,
    ).formatStatement('$expression;').trimRight();
    return '${statement.substring(0, statement.length - 1)},';
  }

  /// Puts a blank line wherever two neighbouring directives change kind —
  /// `dart:`, `package:`, relative.
  ///
  /// The formatter that ships with the SDK does this from Dart 3.14 on; the
  /// `dart_style` package that moarch formats with does not yet. A blank line
  /// already there survives either formatter, so writing it in keeps the file
  /// stable under both.
  static String _separateImportGroups(String source) {
    final directive = RegExp(r'''^(?:import|export) +['"]([^'"]+)['"]''');
    String kindOf(String uri) => uri.startsWith('dart:')
        ? 'dart'
        : uri.startsWith('package:')
        ? 'package'
        : 'relative';

    final lines = source.split('\n');
    final out = <String>[];
    String? previousKind;
    for (final line in lines) {
      final match = directive.firstMatch(line);
      if (match == null) {
        previousKind = null;
        out.add(line);
        continue;
      }
      final kind = kindOf(match.group(1)!);
      if (previousKind != null && previousKind != kind) out.add('');
      previousKind = kind;
      out.add(line);
    }
    return out.join('\n');
  }

  /// Adds any of [imports] (whole `import '…';` lines) that [source] does not
  /// already have, after its last existing import line.
  static String addImports(String source, List<String> imports) {
    final missing = imports.where((line) => !source.contains(line)).toList()
      ..sort();
    if (missing.isEmpty) return source;

    // Any import directive, with or without a prefix or a combinator, in
    // either quote style — so the insert lands after the real last import
    // rather than before an `as` one.
    final importPattern = RegExp(
      r'''^import\s+['"][^'"]+['"](?:\s+(?:deferred\s+)?as\s+\w+)?(?:\s+(?:show|hide)\s+[^;]+)*\s*;$''',
      multiLine: true,
    );
    final matches = importPattern.allMatches(source).toList();
    if (matches.isEmpty) return '${missing.join('\n')}\n$source';

    final lastImport = matches.last;
    final withMissing = _separateImportGroups(
      [lastImport.group(0)!, ...missing].join('\n'),
    );
    return source.replaceRange(lastImport.start, lastImport.end, withMissing);
  }

  /// Inserts [block] on its own lines directly above the line holding
  /// [anchor], or returns null when [source] has no [anchor].
  static String? insertAbove(String source, String anchor, String block) {
    final anchorIndex = source.indexOf(anchor);
    if (anchorIndex < 0) return null;
    // Back up to the start of the anchor's line so the insert lands above its
    // indentation rather than in the middle of it.
    final lineStart = source.lastIndexOf('\n', anchorIndex) + 1;
    return '${source.substring(0, lineStart)}$block\n'
        '${source.substring(lineStart)}';
  }

  /// Every class member in [source] called [name]: fields, getters, setters
  /// and methods, static or not.
  ///
  /// Parsed rather than matched, so a reference to [name] inside another
  /// member's body is not mistaken for a declaration of it.
  static List<ClassMemberDeclaration> membersNamed(String source, String name) {
    final unit = parseString(content: source, throwIfDiagnostics: false).unit;
    final finder = _MemberFinder(name);
    unit.accept(finder);
    return finder.found;
  }
}

/// One class member [DartSource.membersNamed] found.
class ClassMemberDeclaration {
  /// A member that is [isStaticConst], with [stringValue] when it is a plain
  /// string literal.
  const ClassMemberDeclaration({required this.isStaticConst, this.stringValue});

  /// Whether it is a `static const` field, the form moarch declares routes
  /// and endpoints in.
  final bool isStaticConst;

  /// The value of a `static const` initialized with a plain string literal
  /// (`'/orders'`), else null.
  final String? stringValue;
}

/// Collects the members named [name] for [DartSource.membersNamed].
class _MemberFinder extends GeneralizingAstVisitor<void> {
  _MemberFinder(this.name);

  final String name;
  final List<ClassMemberDeclaration> found = [];

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    if (node.name.lexeme == name) {
      found.add(const ClassMemberDeclaration(isStaticConst: false));
    }
  }

  @override
  void visitFieldDeclaration(FieldDeclaration node) {
    final isStaticConst = node.isStatic && node.fields.isConst;
    for (final variable in node.fields.variables) {
      if (variable.name.lexeme != name) continue;
      final initializer = variable.initializer;
      found.add(
        ClassMemberDeclaration(
          isStaticConst: isStaticConst,
          stringValue: isStaticConst && initializer is SimpleStringLiteral
              ? initializer.value
              : null,
        ),
      );
    }
  }
}
