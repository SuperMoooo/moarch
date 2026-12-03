import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// The README `flutter create` writes on Flutter 3.44 to 3.50, the versions
/// moarch scaffolds on: `packages/flutter_tools/templates/app/README.md.tmpl`
/// rendered for a project called `demo`, byte for byte apart from line
/// endings.
const _flutterCreateReadme = '''
# demo

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
''';

void main() {
  late Directory tempDir;
  late String root;

  Future<void> init() async {
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(InitCommand(logger: Logger(level: Level.quiet)));
    expect(
      await runner.run([
        'init',
        '--path',
        root,
        '--all',
        '--state',
        'riverpod',
      ]),
      0,
    );
  }

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('ultron_flutter_readme');
    root = tempDir.path;
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  test('init replaces the README flutter create 3.44 to 3.50 writes', () async {
    final readme = File(p.join(root, 'README.md'))
      ..writeAsStringSync(_flutterCreateReadme);

    await init();

    expect(
      readme.readAsStringSync(),
      isNot(contains('A new Flutter project.')),
      reason:
          "a project init just scaffolded must get moarch's README (the "
          'guides table), not keep the stock one',
    );
  });

  test('init replaces the stock README when flutter create wrote it with '
      'Windows line endings', () async {
    final readme = File(p.join(root, 'README.md'))
      ..writeAsStringSync(_flutterCreateReadme.replaceAll('\n', '\r\n'));

    await init();

    expect(
      readme.readAsStringSync(),
      isNot(contains('A new Flutter project.')),
    );
  });
}
