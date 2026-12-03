import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/api_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support/api_client_fixture.dart';

/// What FastAPI answers at `/docs` (the Swagger UI page) — the address one
/// is most likely to paste instead of `/openapi.json`.
const _swaggerUiPage = '''
<!DOCTYPE html>
<html>
<head><title>Shop API - Swagger UI</title></head>
<body><div id="swagger-ui"></div></body>
</html>
''';

void main() {
  late Directory tempDir;
  late String root;
  late List<String> ran;

  File projectFile(String relative) =>
      File(p.joinAll([root, ...relative.split('/')]));

  /// Runs `api generate --from` on [served], saved as [fileName] outside
  /// `api/`, as a page downloaded by mistake would be.
  Future<int?> generateFrom(String fileName, {required String served}) {
    final from = File(p.join(root, 'downloads', fileName))
      ..createSync(recursive: true)
      ..writeAsStringSync(served);
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(
        ApiCommand(
          logger: Logger(level: Level.quiet),
          runner: (executable, arguments, {required workingDirectory}) async {
            ran.add([executable, ...arguments].join(' '));
            return 0;
          },
        ),
      );
    return runner.run(['api', 'generate', '--path', root, '--from', from.path]);
  }

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('ultron_api_spec');
    root = tempDir.path;
    ran = [];
    projectFile('pubspec.yaml')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        'name: demo\ndependencies:\n  flutter:\n    sdk: flutter\n'
        '  dio: ^5.11.1\n',
      );
    // The spec an earlier `moarch api generate` saved, and the project
    // builds its client from.
    projectFile('api/openapi.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(File(fixtureSpecPath).readAsStringSync());
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  test('api generate keeps the saved API spec when the URL serves something '
      'that is not one', () async {
    final saved = projectFile('api/openapi.json').readAsStringSync();

    final code = await generateFrom('docs.html', served: _swaggerUiPage);

    expect(code, 1, reason: 'an HTML page is not an API spec');
    expect(ran, isEmpty);
    expect(
      projectFile('api/openapi.json').existsSync(),
      isTrue,
      reason: 'the spec the project builds from must survive a bad fetch',
    );
    expect(projectFile('api/openapi.json').readAsStringSync(), saved);
    expect(
      projectFile('api/openapi.yaml').existsSync(),
      isFalse,
      reason: 'the page that was refused must not be left in api/',
    );
  });
}
