@Tags(['security'])
library;

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_feature_command.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:moarch/src/utils/string_utils.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// Spellings of names `featureNameProblem` refuses (`list`, `form`,
/// `form_field`), and the Flutter class the generated code then declares a
/// second time. The check compares the snake_case form with its list, but the
/// classes are named from the PascalCase form, which drops every underscore:
/// `list_` and `list ` (a trailing space, snake-cased to `list_`) both give
/// `ListView`, and `form__field` gives `FormFieldState`.
const _spellings = {
  'list_': 'ListView',
  'list ': 'ListView',
  'list-': 'ListView',
  'form_': 'FormState',
  'form__field': 'FormFieldState',
};

void main() {
  late Directory tempDir;
  late String libPath;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('ultron_clash_spelling');
    final init = CommandRunner<int>('moarch', 'test')
      ..addCommand(InitCommand(logger: Logger(level: Level.quiet)));
    expect(
      await init.run([
        'init',
        '--path',
        tempDir.path,
        '--all',
        '--state',
        'riverpod',
      ]),
      0,
    );
    libPath = p.join(tempDir.path, 'lib');
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  for (final MapEntry(key: name, value: flutterClass) in _spellings.entries) {
    test('create feature "$name" does not declare a second $flutterClass '
        "beside Flutter's, or refuses the name", () async {
      final runner = CommandRunner<int>('moarch', 'test')
        ..addCommand(CreateFeatureCommand(logger: Logger(level: Level.quiet)));
      final code = await runner.run([
        'feature',
        '--all',
        '--path',
        libPath,
        name,
      ]);

      final feature = Directory(
        p.join(libPath, 'features', StringUtils.toSnakeCase(name)),
      );
      if (code != 0) {
        expect(feature.existsSync(), isFalse);
        return;
      }
      final declaring = [
        for (final file in feature.listSync(recursive: true).whereType<File>())
          if (RegExp(
            'class $flutterClass\\b',
          ).hasMatch(file.readAsStringSync()))
            p.relative(file.path, from: libPath).replaceAll(r'\', '/'),
      ];
      expect(
        declaring,
        isEmpty,
        reason:
            'create feature "$name" exited 0, and these declare '
            '$flutterClass, which material_ui already exports: every file '
            'importing both fails with ambiguous_import',
      );
    });
  }
}
