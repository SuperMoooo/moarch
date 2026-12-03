import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:moarch/src/utils/project_manifest.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// The README `flutter create` writes.
const _stockReadme = '''
# demo

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
''';

/// The README `flutter create` writes on Flutter 3.29 to 3.38:
/// `packages/flutter_tools/templates/app/README.md.tmpl` rendered for a
/// project called `demo`, byte for byte.
const _flutter338Readme = '''
# demo

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
''';

/// What `flutter create --empty` writes: the title and description only.
const _flutterEmptyReadme = '# demo\n\nA new Flutter project.\n';

/// The counter app `flutter create` writes, cut to what matters here.
const _stockMain = '''
import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) => const MaterialApp(home: MyHomePage());
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _counter = 0;
  void _incrementCounter() => setState(() => _counter++);

  @override
  Widget build(BuildContext context) => Text('\$_counter');
}
''';

void main() {
  late Directory tempDir;
  late String root;

  File file(String relative) => File(p.join(root, relative));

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
    tempDir = Directory.systemTemp.createTempSync('moarch_init_rerun');
    root = tempDir.path;
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  group('the README flutter create wrote', () {
    test('is replaced while it is untouched', () async {
      file('README.md').writeAsStringSync(_stockReadme);

      await init();

      expect(
        file('README.md').readAsStringSync(),
        isNot(contains('A new Flutter project.')),
      );
    });

    test('is replaced when it is the 3.29 to 3.38 template', () async {
      file('README.md').writeAsStringSync(_flutter338Readme);

      await init();

      expect(
        file('README.md').readAsStringSync(),
        isNot(contains('A new Flutter project.')),
      );
    });

    test('is replaced when flutter create --empty wrote it', () async {
      file('README.md').writeAsStringSync(_flutterEmptyReadme);

      await init();

      expect(
        file('README.md').readAsStringSync(),
        isNot(contains('A new Flutter project.')),
      );
    });

    test('is kept when the team added a link of their own', () async {
      final edited = _flutter338Readme.replaceFirst(
        '- [Cookbook',
        '- [Our style guide](https://docs.flutter.dev/team)\n- [Cookbook',
      );
      file('README.md').writeAsStringSync(edited);

      await init();

      expect(file('README.md').readAsStringSync(), edited);
    });

    test('is kept when the team added to it', () async {
      const edited =
          '$_stockReadme\n## Deploying\n\nTag a release, then run fastlane.\n';
      file('README.md').writeAsStringSync(edited);

      await init();

      expect(file('README.md').readAsStringSync(), edited);
    });
  });

  group('the main.dart flutter create wrote', () {
    test('is replaced while it is the counter app', () async {
      file('lib/main.dart')
        ..createSync(recursive: true)
        ..writeAsStringSync(_stockMain);

      await init();

      expect(
        file('lib/main.dart').readAsStringSync(),
        isNot(contains('_incrementCounter')),
      );
    });

    test('is kept when the team set up Firebase in it', () async {
      final edited = _stockMain
          .replaceFirst(
            "import 'package:flutter/material.dart';",
            "import 'package:flutter/material.dart';\nimport 'package:firebase_core/firebase_core.dart';",
          )
          .replaceFirst(
            'void main() {',
            'Future<void> main() async {\n  await Firebase.initializeApp();',
          );
      file('lib/main.dart')
        ..createSync(recursive: true)
        ..writeAsStringSync(edited);

      await init();

      expect(file('lib/main.dart').readAsStringSync(), edited);
    });
  });

  test('running init again keeps what the manifest records', () async {
    await init();
    final first = ProjectManifest.load(root)!;
    // A project scaffolded by an older moarch, then refreshed since.
    file('.moarch.yaml').writeAsStringSync(
      file('.moarch.yaml').readAsStringSync().replaceFirst(
        "generated_with: '${first.generatedWith}'",
        "generated_with: '9.0.0'",
      ),
    );

    await init();

    final second = ProjectManifest.load(root)!;
    expect(second.files.length, first.files.length);
    expect(second.generatedWith, '9.0.0');
  });
}
