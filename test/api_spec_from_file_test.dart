import 'dart:async';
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

void main() {
  late Directory tempDir;
  late String root;
  late List<String> ran;
  late _RecordingLogger logger;

  File projectFile(String relative) =>
      File(p.joinAll([root, ...relative.split('/')]));

  /// [content] in a file outside `api/`, as a spec downloaded by hand.
  String specFile(String content, {String name = 'openapi.json'}) {
    final file = File(p.join(root, 'downloads', name))
      ..createSync(recursive: true)
      ..writeAsStringSync(content);
    return file.path;
  }

  Future<int?> generate(List<String> arguments) {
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
    return runner.run(['api', 'generate', '--path', root, ...arguments]);
  }

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('api_spec_safety');
    root = tempDir.path;
    ran = [];
    logger = _RecordingLogger();
    projectFile('pubspec.yaml')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        'name: demo\ndependencies:\n  flutter:\n    sdk: flutter\n'
        '  dio: ^5.11.1\n',
      );
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  test('a refused file leaves both saved copies of the spec in api/', () async {
    final json = File(fixtureSpecPath).readAsStringSync();
    projectFile('api/openapi.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(json);
    projectFile('api/openapi.yaml').writeAsStringSync('openapi: 3.0.0\n');

    final code = await generate([
      '--from',
      specFile('<html><body>Swagger UI</body></html>', name: 'docs.html'),
    ]);

    expect(code, 1);
    expect(projectFile('api/openapi.json').readAsStringSync(), json);
    expect(
      projectFile('api/openapi.yaml').readAsStringSync(),
      'openapi: 3.0.0\n',
      reason: 'the other format is only deleted once the new spec is saved',
    );
    expect(logger.errors.join(), contains('not an API spec'));
    expect(ran, isEmpty);
  });

  test('a spec that is not UTF-8 text is reported, not a crash, and the saved '
      'spec stays', () async {
    final json = File(fixtureSpecPath).readAsStringSync();
    projectFile('api/openapi.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(json);
    // A UTF-16 file with a byte order mark, as some Windows editors save it.
    final utf16 = File(p.join(root, 'spec_utf16.json'))
      ..writeAsBytesSync([0xFF, 0xFE, 0x7B, 0x00, 0x7D, 0x00]);

    final code = await generate(['--from', utf16.path]);

    expect(code, 1);
    expect(projectFile('api/openapi.json').readAsStringSync(), json);
    expect(ran, isEmpty);
    expect(logger.errors, isNotEmpty);
  });

  test(
    'a spec already in api/ that is not UTF-8 text is reported by name',
    () async {
      projectFile('api/openapi.json')
        ..createSync(recursive: true)
        ..writeAsBytesSync([0xFF, 0xFE, 0x7B, 0x00, 0x7D, 0x00]);

      final code = await generate([]);

      expect(code, 1);
      expect(logger.errors.join(), contains('api/openapi.json'));
      expect(logger.errors.join(), contains('UTF-8'));
      expect(ran, isEmpty);
    },
  );

  test('a good spec file replaces the other format and leaves no partial file '
      'behind', () async {
    projectFile('api/openapi.yaml')
      ..createSync(recursive: true)
      ..writeAsStringSync('openapi: 3.0.0\n');
    final json = File(fixtureSpecPath).readAsStringSync();

    final code = await generate(['--from', specFile(json)]);

    expect(code, 0, reason: logger.errors.join('\n'));
    expect(projectFile('api/openapi.json').readAsStringSync(), json);
    expect(projectFile('api/openapi.yaml').existsSync(), isFalse);
    final leftovers = Directory(
      p.join(root, 'api'),
    ).listSync().where((entity) => entity.path.endsWith('.part'));
    expect(leftovers, isEmpty);
  });
  test('a spec that cannot be saved leaves no partial file and says it could '
      'not be saved', () async {
    // Something in the way of the rename on every platform: a folder where
    // the spec goes.
    File(p.join(root, 'api', 'openapi.json', 'keep'))
      ..createSync(recursive: true)
      ..writeAsStringSync('x');

    final code = await generate([
      '--from',
      specFile(File(fixtureSpecPath).readAsStringSync()),
    ]);

    expect(code, 1);
    expect(projectFile('api/openapi.json.part').existsSync(), isFalse);
    expect(logger.errors.join(), contains('Could not save'));
    expect(ran, isEmpty);
  });

  test('a spec only a YAML parser accepts is saved as YAML, the format '
      'swagger_parser then reads it in', () async {
    // JSON with a trailing comma: YAML flow style, not JSON.
    const lenient =
        '{"openapi": "3.0.0", "info": {"title": "Shop", "version": "1"}, '
        '"paths": {},}';

    final code = await generate(['--from', specFile(lenient)]);

    expect(code, 0, reason: logger.errors.join('\n'));
    expect(projectFile('api/openapi.yaml').readAsStringSync(), lenient);
    expect(projectFile('api/openapi.json').existsSync(), isFalse);
  });

  test('a spec already in api/openapi.json that is not strict JSON is '
      'reported by name', () async {
    projectFile('api/openapi.json')
      ..createSync(recursive: true)
      ..writeAsStringSync('{"openapi": "3.0.0", "paths": {},}');

    final code = await generate([]);

    expect(code, 1);
    expect(logger.errors.join(), contains('api/openapi.json'));
    expect(ran, isEmpty);
  });

  group('a spec nested deeper than any parser can follow', () {
    final deeplyNested = 'openapi: 3.0.0\nx: ${'[' * 5000}${']' * 5000}\n';

    test('already in api/ is reported, not a crash', () async {
      projectFile('api/openapi.yaml')
        ..createSync(recursive: true)
        ..writeAsStringSync(deeplyNested);

      final code = await generate([]);

      expect(code, 1);
      expect(logger.errors.join(), contains('nested too deeply'));
      expect(ran, isEmpty);
    });

    test('given with --from is refused and the saved spec stays', () async {
      projectFile('api/openapi.yaml')
        ..createSync(recursive: true)
        ..writeAsStringSync('openapi: 3.0.0\n');

      final code = await generate([
        '--from',
        specFile(deeplyNested, name: 'openapi.yaml'),
      ]);

      expect(code, 1);
      expect(logger.errors.join(), contains('nested too deeply'));
      expect(
        projectFile('api/openapi.yaml').readAsStringSync(),
        'openapi: 3.0.0\n',
      );
    });

    test(
      'is refused in JSON too, whose parser never runs out of stack',
      () async {
        final code = await generate([
          '--from',
          specFile(
            '{"openapi": "3.0.0", "x": ${'[' * 2000}${']' * 2000}}',
            name: 'openapi.json',
          ),
        ]);

        expect(code, 1);
        expect(logger.errors.join(), contains('nested too deeply'));
        expect(projectFile('api/openapi.json').existsSync(), isFalse);
      },
    );
  });

  test(
    'an address given to --from is refused before anything is read or written',
    () async {
      projectFile('api/openapi.yaml')
        ..createSync(recursive: true)
        ..writeAsStringSync('openapi: 3.0.0\n');

      final code = await generate([
        '--from',
        'https://user:s3cret-pass@api.example.com/openapi.json?api_key=k3y',
      ]);

      expect(code, 1);
      final printed = logger.errors.join('\n');
      expect(printed, contains('takes a file, not an address'));
      expect(printed, isNot(contains('s3cret-pass')));
      expect(printed, isNot(contains('k3y')));
      expect(
        projectFile('api/openapi.yaml').readAsStringSync(),
        'openapi: 3.0.0\n',
      );
      expect(ran, isEmpty);
    },
  );
}
