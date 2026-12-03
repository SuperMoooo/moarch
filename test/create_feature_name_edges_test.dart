import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_feature_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// A logger that keeps what was reported as an error.
class _RecordingLogger extends Logger {
  _RecordingLogger() : super(level: Level.quiet);

  final List<String> errors = [];

  @override
  void err(String? message, {LogStyle? style}) => errors.add('$message');
}

void main() {
  late Directory workspace;
  late String libPath;
  late _RecordingLogger logger;

  Future<int?> createFeature(String name) {
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(CreateFeatureCommand(logger: logger));
    return runner.run(['feature', '--all', '--path', libPath, name]);
  }

  Set<String> everythingUnderWorkspace() =>
      workspace.listSync(recursive: true).map((e) => e.path).toSet();

  setUp(() {
    workspace = Directory.systemTemp.createTempSync('feature_name_edges');
    libPath = p.join(workspace.path, 'app', 'lib');
    logger = _RecordingLogger();
    File(p.join(workspace.path, 'app', 'pubspec.yaml'))
      ..createSync(recursive: true)
      ..writeAsStringSync(
        'name: demo\ndependencies:\n  flutter:\n    sdk: flutter\n'
        '  flutter_riverpod: ^3.0.0\n  dio: ^5.0.0\n',
      );
    Directory(libPath).createSync(recursive: true);
  });

  tearDown(() => workspace.deleteSync(recursive: true));

  // Each of these names reached generated source or the disk before the
  // check: a device name crashed on Windows, the others wrote unparsable
  // Dart or files outside the project.
  for (final name in [
    'nul',
    'CON',
    'Class',
    'DEFAULT',
    'a b/../../c',
    r'a$b',
    '9lives',
    '',
  ]) {
    test(
      'create feature "$name" exits 1 with a reason and writes nothing',
      () async {
        final before = everythingUnderWorkspace();

        final code = await createFeature(name);

        expect(code, 1);
        expect(logger.errors, isNotEmpty, reason: 'the user must be told why');
        expect(everythingUnderWorkspace(), before);
      },
    );
  }

  test('create feature still accepts an ordinary camelCase name', () async {
    final code = await createFeature('userProfile');

    expect(code, 0, reason: logger.errors.join('\n'));
    expect(
      Directory(p.join(libPath, 'features', 'user_profile')).existsSync(),
      isTrue,
    );
  });
}
