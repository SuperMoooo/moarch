import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/api_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// The spec an earlier `moarch api generate` saved, in YAML.
const _savedSpec = '''
openapi: 3.0.0
info:
  title: Shop API
  version: "1"
paths: {}
''';

/// A JSON spec hand-edited with a trailing comma: the YAML parser the check
/// uses accepts it, `jsonDecode` (what swagger_parser reads a `.json` with)
/// does not.
const _specWithTrailingComma =
    '{"openapi": "3.0.0", "info": {"title": "Shop API", "version": "1"}, '
    '"paths": {},}';

void main() {
  late Directory tempDir;
  late String root;

  File projectFile(String relative) =>
      File(p.joinAll([root, ...relative.split('/')]));

  /// Runs `api generate --from` on [served], saved as a downloaded
  /// `openapi.json` outside `api/`.
  Future<int?> generateFrom(String served) {
    final from = File(p.join(root, 'downloads', 'openapi.json'))
      ..createSync(recursive: true)
      ..writeAsStringSync(served);
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(
        ApiCommand(
          logger: Logger(level: Level.quiet),
          runner: (executable, arguments, {required workingDirectory}) async =>
              0,
        ),
      );
    return runner.run(['api', 'generate', '--path', root, '--from', from.path]);
  }

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('ultron_lenient_spec');
    root = tempDir.path;
    projectFile('pubspec.yaml')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        'name: demo\ndependencies:\n  flutter:\n    sdk: flutter\n'
        '  dio: ^5.11.1\n',
      );
    projectFile('api/openapi.yaml')
      ..createSync(recursive: true)
      ..writeAsStringSync(_savedSpec);
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  test('api generate never leaves api/openapi.json holding JSON swagger_parser '
      'cannot read', () async {
    await generateFrom(_specWithTrailingComma);

    final json = projectFile('api/openapi.json');
    final yaml = projectFile('api/openapi.yaml');
    expect(
      json.existsSync() || yaml.existsSync(),
      isTrue,
      reason: 'the project must keep a spec to build from',
    );
    if (json.existsSync()) {
      expect(
        () => jsonDecode(json.readAsStringSync()),
        returnsNormally,
        reason:
            'swagger_parser reads a .json spec with jsonDecode; the saved '
            '${yaml.existsSync() ? '' : 'YAML spec was deleted and the '}'
            'replacement does not parse:\n${json.readAsStringSync()}',
      );
    }
  });
}
