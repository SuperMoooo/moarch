import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// The classes, mixins and enums a project's own Dart files declare.
///
/// The commands read it before writing, so a name the project already uses is
/// refused instead of declared twice (`ambiguous_import`).
class ProjectDeclarations {
  ProjectDeclarations._(this._filesByName, this.enums);

  /// Reads every Dart file under [libPath] except the generated `.g.dart` and
  /// `.freezed.dart` ones.
  factory ProjectDeclarations.read(String libPath) {
    final filesByName = <String, List<String>>{};
    final enums = <String>{};
    final lib = Directory(libPath);
    if (!lib.existsSync()) return ProjectDeclarations._(filesByName, enums);

    for (final file in lib.listSync(recursive: true).whereType<File>()) {
      final path = file.path;
      if (!path.endsWith('.dart') ||
          path.endsWith('.g.dart') ||
          path.endsWith('.freezed.dart')) {
        continue;
      }
      final source = utf8.decode(file.readAsBytesSync(), allowMalformed: true);
      final relative = p.relative(path, from: libPath).replaceAll(r'\', '/');
      for (final match in _declaration.allMatches(source)) {
        final name = match.namedGroup('name')!;
        (filesByName[name] ??= []).add(relative);
        if (match.namedGroup('kind') == 'enum') enums.add(name);
      }
    }
    return ProjectDeclarations._(filesByName, enums);
  }

  static final RegExp _declaration = RegExp(
    r'^\s*(?:(?:abstract|base|final|interface|sealed|mixin)\s+)*'
    r'(?<kind>class|mixin|enum)\s+(?<name>[A-Z]\w*)',
    multiLine: true,
  );

  final Map<String, List<String>> _filesByName;

  /// The name of every enum in the project.
  final Set<String> enums;

  /// Why a [what] called [name] cannot be created, when one of the
  /// [classNames] it would declare is already in the project, or null when
  /// all of them are free.
  ///
  /// [ignoring] leaves out a declaring file, by its path under `lib/`.
  String? clashProblem(
    Iterable<String> classNames, {
    required String name,
    required String what,
    bool Function(String className, String file)? ignoring,
  }) {
    for (final className in classNames) {
      for (final file in _filesByName[className] ?? const <String>[]) {
        if (ignoring != null && ignoring(className, file)) continue;
        return '"$name" would declare $className, which already exists in '
            'lib/$file, and the project would stop compiling. Pick another '
            'name for the $what.';
      }
    }
    return null;
  }
}
