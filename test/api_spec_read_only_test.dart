import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/api_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support/api_client_fixture.dart';

/// A logger that keeps what was reported as an error.
class _RecordingLogger extends Logger {
  _RecordingLogger() : super(level: Level.quiet);

  final List<String> errors = [];

  @override
  void err(String? message, {LogStyle? style}) => errors.add('$message');
}

/// Marks [path] read-only, or writable again, on Windows: `dart:io` has no
/// call for it.
Future<void> _setReadOnly(String path, {required bool readOnly}) async {
  final result = await Process.run('attrib', [readOnly ? '+R' : '-R', path]);
  expect(result.exitCode, 0, reason: '${result.stderr}');
}

void main() {
  late Directory tempDir;
  late String root;
  late _RecordingLogger logger;

  File projectFile(String relative) =>
      File(p.joinAll([root, ...relative.split('/')]));

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('moarch_spec_read_only');
    root = tempDir.path;
    logger = _RecordingLogger();
    projectFile('pubspec.yaml')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        'name: demo\ndependencies:\n  flutter:\n    sdk: flutter\n'
        '  dio: ^5.11.1\n',
      );
  });

  tearDown(() async {
    final spec = projectFile('api/openapi.json');
    if (Platform.isWindows && spec.existsSync()) {
      await _setReadOnly(spec.path, readOnly: false);
    }
    tempDir.deleteSync(recursive: true);
  });

  // A read-only api/openapi.json (checked out read-only, locked by another
  // tool) cannot be replaced by the spec given with --from. The run must say it could
  // not save the spec, keep the old one, and leave no openapi.json.part.
  // Windows only: there a read-only file refuses a rename over it. On Linux
  // and macOS the rename succeeds (it needs a writable folder, not a
  // writable file), so the spec is replaced and there is nothing to report.
  test(
    'a read-only saved spec is kept, no partial file is left, and the '
    'run says the spec could not be saved',
    testOn: 'windows',
    () async {
      const original = '{"openapi": "3.0.0", "paths": {}}';
      final spec = projectFile('api/openapi.json')
        ..createSync(recursive: true)
        ..writeAsStringSync(original);
      await _setReadOnly(spec.path, readOnly: true);
      final ran = <String>[];

      final runner = CommandRunner<int>('moarch', 'test')
        ..addCommand(
          ApiCommand(
            logger: logger,
            runner: (executable, arguments, {required workingDirectory}) async {
              ran.add([executable, ...arguments].join(' '));
              return 0;
            },
          ),
        );
      final code = await runner.run([
        'api',
        'generate',
        '--path',
        root,
        '--from',
        fixtureSpecPath,
      ]);

      expect(code, 1);
      expect(spec.readAsStringSync(), original);
      expect(projectFile('api/openapi.json.part').existsSync(), isFalse);
      expect(logger.errors.join('\n'), contains('Could not save'));
      expect(logger.errors.join('\n'), isNot(contains('Could not read')));
      expect(ran, isEmpty);
    },
  );
}
