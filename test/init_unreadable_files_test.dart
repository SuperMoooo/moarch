import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:test/test.dart';

import 'support/unreadable_files.dart';

const _xcodeProject = 'ios/Runner.xcodeproj/project.pbxproj';

/// What `flutter create` leaves in the files `init` reads.
const _flutterCreated = {
  'pubspec.yaml':
      'name: shop\n\nenvironment:\n  sdk: ^3.13.0\n\n'
      'dependencies:\n  flutter:\n    sdk: flutter\n\n'
      'dev_dependencies:\n  flutter_test:\n    sdk: flutter\n\n'
      'flutter:\n  uses-material-design: true\n',
  'analysis_options.yaml': 'include: package:flutter_lints/flutter.yaml\n',
  '.gitignore': '.dart_tool/\n',
  'README.md': '# shop\n\nA new Flutter project.\n',
  'lib/main.dart': '// the counter\nvoid main() {}\n',
  'test/widget_test.dart': '// the counter test\nvoid main() {}\n',
  'android/app/build.gradle.kts':
      'android {\n  namespace = "com.example.shop"\n  defaultConfig {\n'
      '    applicationId = "com.example.shop"\n  }\n}\n',
  'android/app/src/main/AndroidManifest.xml':
      '<manifest xmlns:android="http://schemas.android.com/apk/res/android">\n'
      '  <application android:label="shop">\n  </application>\n</manifest>\n',
  'android/app/src/main/kotlin/com/example/shop/MainActivity.kt':
      'package com.example.shop\n\n'
      'import io.flutter.embedding.android.FlutterActivity\n\n'
      'class MainActivity : FlutterActivity()\n',
  'ios/Runner/Info.plist':
      '<?xml version="1.0" encoding="UTF-8"?>\n<plist version="1.0">\n'
      '<dict>\n</dict>\n</plist>\n',
  'ios/Runner/AppDelegate.swift':
      'import Flutter\nimport UIKit\n\n@main\n'
      '@objc class AppDelegate: FlutterAppDelegate {\n}\n',
  'ios/Podfile': "platform :ios, '15.0'\n",
  _xcodeProject: 'PRODUCT_BUNDLE_IDENTIFIER = com.example.shop;\n',
};

/// A developer who types [_lines] and then only presses Enter.
class _TypedLines implements Stdin {
  _TypedLines(List<String> lines) : _lines = [...lines];

  final List<String> _lines;

  @override
  bool get hasTerminal => false;

  @override
  String? readLineSync({
    Encoding encoding = systemEncoding,
    bool retainNewlines = false,
  }) => _lines.isEmpty ? '' : _lines.removeAt(0);

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late Directory tempDir;
  late String root;
  late RecordingLogger logger;

  Future<int?> init(List<String> arguments) {
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(InitCommand(logger: logger));
    return runner.run(['init', '--path', root, ...arguments]);
  }

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('moarch_init_unreadable');
    root = tempDir.path;
    logger = RecordingLogger();
    _flutterCreated.forEach(
      (relative, content) => fileIn(root, relative)
        ..createSync(recursive: true)
        ..writeAsStringSync(content),
    );
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  for (final MapEntry(key: encoding, value: encode)
      in unreadableEncodings.entries) {
    for (final relative in _flutterCreated.keys) {
      test('init --all writes nothing and names $relative when it is '
          '$encoding', () async {
        fileIn(root, relative).saveUnreadable(encode);
        final before = snapshotOf(root);

        expect(await init(['--all', '--state', 'riverpod']), 1);

        expect(snapshotOf(root), before);
        expect(
          logger.errors.join('\n'),
          contains('$relative is not UTF-8 text'),
        );
      });
    }

    test('init names both files when two are $encoding', () async {
      fileIn(root, '.gitignore').saveUnreadable(encode);
      fileIn(root, _xcodeProject).saveUnreadable(encode);

      expect(await init(['--all', '--state', 'bloc']), 1);

      expect(
        logger.errors.join('\n'),
        allOf(contains('.gitignore'), contains(_xcodeProject)),
      );
    });
  }

  for (final (backend, preset, typed) in [
    ('REST auth', <String>[], ['', '', '3']),
    ('Firebase Auth', ['--preset', 'social'], <String>[]),
  ]) {
    test('init with Google sign-in on $backend writes nothing when '
        'GoogleService-Info.plist cannot be read', () async {
      const plist = 'ios/Runner/GoogleService-Info.plist';
      fileIn(root, plist)
        ..writeAsStringSync('<plist>\n</plist>\n')
        ..saveUnreadable(utf16Le);
      final before = snapshotOf(root);
      final developer = _TypedLines(typed);

      final code = await IOOverrides.runZoned(
        () => init(['--state', 'riverpod', ...preset]),
        stdin: () => developer,
      );

      expect(code, 1);
      expect(snapshotOf(root), before);
      expect(logger.errors.join('\n'), contains(plist));
    });
  }

  test('init is not stopped by GoogleService-Info.plist without the '
      'Info.plist it would patch', () async {
    fileIn(root, 'ios/Runner/Info.plist').deleteSync();
    fileIn(root, 'ios/Runner/GoogleService-Info.plist')
      ..writeAsStringSync('<plist>\n</plist>\n')
      ..saveUnreadable(utf16Le);
    final developer = _TypedLines([]);

    final code = await IOOverrides.runZoned(
      () => init(['--state', 'riverpod', '--preset', 'social']),
      stdin: () => developer,
    );

    expect(code, 0);
  });

  test('init is not stopped by an unreadable file it does not read', () async {
    // `--all` scaffolds the REST auth feature, which has no Google sign-in.
    fileIn(root, 'ios/Runner/GoogleService-Info.plist')
      ..writeAsStringSync('<plist>\n</plist>\n')
      ..saveUnreadable(utf16Le);

    expect(await init(['--all', '--state', 'riverpod']), 0);

    expect(fileIn(root, 'docs/DEEP_LINKS.md').existsSync(), isTrue);
  });
}
