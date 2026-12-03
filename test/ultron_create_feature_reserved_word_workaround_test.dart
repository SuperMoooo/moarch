import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_feature_command.dart';
import 'package:moarch/src/templates/core/core_templates.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// `ApiConstants` as a project scaffolded with Dio has it: the anchor
/// `create feature` inserts each feature's endpoint above.
const _apiConstants =
    '''
abstract final class ApiConstants {
  static const Duration connectTimeout = Duration(seconds: 30);

  ${CoreTemplates.endpointsAnchor}
}
''';

void main() {
  late Directory workspace;
  late String libPath;

  String apiConstantsPath() =>
      p.join(libPath, 'core', 'constants', 'api_constants.dart');

  Future<int?> createFeature(String name) {
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(CreateFeatureCommand(logger: Logger(level: Level.quiet)));
    return runner.run(['feature', '--all', '--path', libPath, name]);
  }

  setUp(() {
    workspace = Directory.systemTemp.createTempSync(
      'ultron_reserved_workaround',
    );
    final root = p.join(workspace.path, 'app');
    libPath = p.join(root, 'lib');
    File(p.join(root, 'pubspec.yaml'))
      ..createSync(recursive: true)
      ..writeAsStringSync(
        'name: demo\ndependencies:\n  flutter:\n    sdk: flutter\n'
        '  flutter_riverpod: ^3.0.0\n  dio: ^5.0.0\n',
      );
    File(apiConstantsPath())
      ..createSync(recursive: true)
      ..writeAsStringSync(_apiConstants);
  });

  tearDown(() => workspace.deleteSync(recursive: true));

  // `create feature class` is refused as a reserved word, and the usual Dart
  // workaround is a trailing underscore. The check runs on the snake_case
  // name (`class_`), but ApiConstants, AppRoutes and the datasource use the
  // camelCase one, which drops the underscore and is `class` again.
  test('create feature keeps ApiConstants compiling for class_, the usual '
      'workaround for a reserved word', () async {
    final code = await createFeature('class_');

    final source = File(apiConstantsPath()).readAsStringSync();
    final errors = parseString(
      content: source,
      throwIfDiagnostics: false,
    ).errors;
    expect(
      errors.map((e) => e.message).toList(),
      isEmpty,
      reason:
          'create feature exited $code; api_constants.dart must still '
          'parse:\n$source',
    );
  });
}
