import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:moarch/src/commands/init_command.dart';
import 'package:test/test.dart';

import 'support/typed_lines.dart';
import 'support/unreadable_files.dart';

const _gradle = 'android/app/build.gradle.kts';

const _flutterCreated = {
  'pubspec.yaml':
      'name: shop\n\nenvironment:\n  sdk: ^3.13.0\n\n'
      'dependencies:\n  flutter:\n    sdk: flutter\n\n'
      'dev_dependencies:\n  flutter_test:\n    sdk: flutter\n',
  _gradle:
      'android {\n    compileSdk = flutter.compileSdkVersion\n'
      '    defaultConfig {\n        minSdk = flutter.minSdkVersion\n    }\n}\n',
};

void main() {
  for (final (selection, minSdk) in [
    (['--preset', 'health'], 'maxOf(flutter.minSdkVersion, 26)'),
    (['--preset', 'mvp'], 'flutter.minSdkVersion'),
    (['--preset', 'ai'], 'maxOf(flutter.minSdkVersion, 30)'),
  ]) {
    test('init ${selection.join(' ')} sets minSdk = $minSdk', () async {
      final project = Directory.systemTemp.createTempSync('moarch_min_sdk');
      addTearDown(() => project.deleteSync(recursive: true));
      _flutterCreated.forEach(
        (relative, content) => fileIn(project.path, relative)
          ..createSync(recursive: true)
          ..writeAsStringSync(content),
      );
      final runner = CommandRunner<int>('moarch', 'test')
        ..addCommand(InitCommand(logger: RecordingLogger()));

      final code = await IOOverrides.runZoned(
        () => runner.run([
          ...['init', '--path', project.path, '--state', 'riverpod'],
          ...selection,
        ]),
        stdin: () => TypedLines([]),
      );

      expect(code, 0);
      expect(
        fileIn(project.path, _gradle).readAsStringSync(),
        contains('minSdk = $minSdk\n'),
      );
    });
  }
}
