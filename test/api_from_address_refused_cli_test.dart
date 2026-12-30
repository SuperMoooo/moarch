@Tags(['security'])
library;

import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// `moarch api generate --from` takes only a file. Every spelling of an
/// address the real CLI accepts is refused before anything is read or
/// written, and the refusal never prints the address, so credentials typed
/// into it do not reach the terminal or a CI log.
void main() {
  late Directory cliDir;
  late String cli;
  late Directory tempDir;
  late String root;

  const password = 's3cret-pass';
  const apiKey = 'k3y-value';
  const savedSpec = 'openapi: 3.0.0\n';

  File projectFile(String relative) =>
      File(p.joinAll([root, ...relative.split('/')]));

  /// Runs the real CLI, as a user would, and returns its exit code and
  /// everything it printed.
  Future<(int, String)> runCli(List<String> arguments) async {
    final result = await Process.run(Platform.resolvedExecutable, [
      cli,
      'api',
      'generate',
      '--path',
      root,
      ...arguments,
    ]);
    return (result.exitCode, '${result.stdout}\n${result.stderr}');
  }

  // Compiled once: each run would otherwise compile it again.
  setUpAll(() async {
    cliDir = Directory.systemTemp.createTempSync('api_from_address_cli');
    cli = p.join(cliDir.path, 'moarch.dill');
    final compiled = await Process.run(Platform.resolvedExecutable, [
      'compile',
      'kernel',
      'bin/main.dart',
      '-o',
      cli,
    ]);
    expect(compiled.exitCode, 0, reason: '${compiled.stderr}');
  });

  tearDownAll(() => cliDir.deleteSync(recursive: true));

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('api_from_address');
    root = tempDir.path;
    projectFile('pubspec.yaml')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        'name: demo\ndependencies:\n  flutter:\n    sdk: flutter\n'
        '  dio: ^5.11.1\n',
      );
    projectFile('api/openapi.yaml')
      ..createSync(recursive: true)
      ..writeAsStringSync(savedSpec);
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  const address =
      'http://user:$password@api.example.com/openapi.json'
      '?api_key=$apiKey';

  // Each spelling the args parser accepts for the option, and the address
  // shapes earlier rounds found printed: one the URL parser refuses (an
  // unclosed `[`), another scheme, an upper-case scheme, and a password with
  // an unencoded `/`.
  final spellings = <String, List<String>>{
    '--from <address>': ['--from', address],
    '--from=<address>': ['--from=$address'],
    '-f <address>': ['-f', address],
    '-f<address>': ['-f$address'],
    'an address the URL parser refuses': [
      '-f',
      'http://user:$password@[::1/openapi.json?api_key=$apiKey',
    ],
    'an ftp:// address': [
      '--from',
      'ftp://user:$password@host/openapi.json?api_key=$apiKey',
    ],
    'an upper-case scheme': [
      '--from',
      'HTTPS://user:$password@host/openapi.json?api_key=$apiKey',
    ],
    'a password with an unencoded slash': [
      '--from',
      'http://user:pa/ss-$password@host/openapi.json',
    ],
  };

  for (final MapEntry(key: spelling, value: arguments) in spellings.entries) {
    test('an address given as $spelling is refused, its credentials are not '
        'printed, and the saved spec stays', () async {
      final (exitCode, printed) = await runCli(arguments);

      expect(exitCode, 1);
      expect(printed, contains('--from takes a file, not an address'));
      expect(printed, contains('curl -o openapi.json'));
      expect(printed, isNot(contains(password)));
      expect(printed, isNot(contains(apiKey)));
      expect(projectFile('api/openapi.yaml').readAsStringSync(), savedSpec);
      expect(projectFile('api/openapi.json').existsSync(), isFalse);
      expect(projectFile('swagger_parser.yaml').existsSync(), isFalse);
    }, timeout: const Timeout(Duration(minutes: 1)));
  }
}
