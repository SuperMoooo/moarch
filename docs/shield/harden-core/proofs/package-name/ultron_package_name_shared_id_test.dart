@Tags(['security'])
library;

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/package_name_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// `flutter create shop`: one id, `com.example.shop`, on both platforms, and
/// a platform channel named after it on the Dart, Android and iOS sides.
const _project = <String, String>{
  'pubspec.yaml': 'name: shop\n',
  'android/app/build.gradle.kts': '''
android {
    namespace = "com.example.shop"
    defaultConfig {
        applicationId = "com.example.shop"
    }
}
''',
  'android/app/src/main/kotlin/com/example/shop/MainActivity.kt': '''
package com.example.shop

class MainActivity : FlutterActivity() {
    private val channel = "com.example.shop/battery"
}
''',
  'ios/Runner.xcodeproj/project.pbxproj':
      '\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.example.shop;\n',
  'ios/Runner/AppDelegate.swift':
      'let battery = FlutterMethodChannel(name: "com.example.shop/battery", '
      'binaryMessenger: messenger)\n',
  'lib/core/services/battery_service.dart':
      "const battery = MethodChannel('com.example.shop/battery');\n",
};

void main() {
  late Directory dir;

  File file(String relative) => File(p.join(dir.path, relative));

  /// The channel name in a source: the quoted string ending in `/battery`.
  String channelIn(String relative) => RegExp(
    r'''["']([^"']+/battery)["']''',
  ).firstMatch(file(relative).readAsStringSync())![1]!;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('ultron_shared_id');
    _project.forEach((path, content) {
      file(path)
        ..parent.createSync(recursive: true)
        ..writeAsStringSync(content);
    });
  });

  tearDown(() => dir.deleteSync(recursive: true));

  Future<int?> rename(List<String> args) =>
      (CommandRunner<int>(
            'moarch',
            'test',
          )..addCommand(PackageNameCommand(logger: Logger(level: Level.quiet))))
          .run(['package-name', ...args, '--path', dir.path]);

  for (final args in [
    ['com.acme.my_shop'],
    ['com.acme.shop', '--ios-bundle-id', 'com.acme.Shop'],
  ]) {
    test('a channel name Dart and iOS share stays one name '
        '(${args.join(' ')})', () async {
      await rename(args);

      // A channel answers only the exact name the Dart side calls: a
      // different string on iOS is a MissingPluginException at runtime.
      final dart = channelIn('lib/core/services/battery_service.dart');
      expect(channelIn('ios/Runner/AppDelegate.swift'), dart);
    });
  }
}
