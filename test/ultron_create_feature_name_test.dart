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
  late String root;
  late String libPath;

  String apiConstantsPath() =>
      p.join(libPath, 'core', 'constants', 'api_constants.dart');

  Future<int?> createFeature(String name) {
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(CreateFeatureCommand(logger: Logger(level: Level.quiet)));
    return runner.run(['feature', '--all', '--path', libPath, name]);
  }

  /// Every file under [dir], as paths relative to it.
  List<String> filesUnder(String dir) => Directory(dir)
      .listSync(recursive: true)
      .whereType<File>()
      .map((file) => p.relative(file.path, from: dir))
      .toList();

  setUp(() {
    // The project sits one level down, so a file written above its root
    // lands somewhere the test can still see and clean up.
    workspace = Directory.systemTemp.createTempSync('ultron_feature_name');
    root = p.join(workspace.path, 'app');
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

  test(
    'create feature never writes a file outside the project folder',
    () async {
      await createFeature('../../../escaped');

      final outside = filesUnder(
        workspace.path,
      ).where((path) => !p.isWithin('app', path)).toList();
      expect(
        outside,
        isEmpty,
        reason: 'a feature name must not reach above lib/features/',
      );
    },
  );

  test('create feature keeps ApiConstants compiling for a feature named after '
      'a Dart keyword', () async {
    // A school app's "class" screen.
    await createFeature('class');

    final source = File(apiConstantsPath()).readAsStringSync();
    final errors = parseString(
      content: source,
      throwIfDiagnostics: false,
    ).errors;
    expect(
      errors.map((e) => e.message).toList(),
      isEmpty,
      reason: 'api_constants.dart must still parse:\n$source',
    );
  });
}
