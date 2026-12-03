@Tags(['security'])
library;

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/create/create_flavors_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// Flavor names flutter_flavorizr writes where they cannot go.
///
/// Each becomes an Android product flavor, and the Android Gradle Plugin
/// (9.4.1, offline Gradle run on flavorizr 2.5.0's output) stops on:
/// - `test`, `testing`: "ProductFlavor names cannot start with 'test'";
/// - `lint`: "ProductFlavor names cannot be lint";
/// - `debug`, `release`, and `profile` (the build type the Flutter Gradle
///   plugin adds): "ProductFlavor names cannot collide with BuildType names";
/// - `main`: "Could not create task ':app:generateMainDebugSources'.
///   Multiple entries with same key: main=[] and main=[]".
///
/// Each also becomes a value of `enum Flavor` in `lib/flavors.dart`, so a
/// Dart reserved word does not parse there: `default` gives
/// `enum Flavor { default, }` (`expected_identifier_but_got_keyword`).
const _refused = [
  'test',
  'testing',
  'lint',
  'debug',
  'release',
  'profile',
  'main',
  'default',
  'new',
];

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('moarch_flavor_names');
    File(
      p.join(tempDir.path, 'pubspec.yaml'),
    ).writeAsStringSync('name: shop_app\ndev_dependencies:\n');
  });

  tearDown(() async => tempDir.delete(recursive: true));

  for (final name in _refused) {
    test(
      'refuses the flavor name "$name" and writes no flavorizr.yaml',
      () async {
        final runner = CommandRunner<int>(
          'moarch',
          'test',
        )..addCommand(CreateFlavorsCommand(logger: Logger(level: Level.quiet)));

        final exitCode = await runner.run([
          'flavors',
          '--path',
          tempDir.path,
          name,
          'prod',
        ]);

        expect(exitCode, 1);
        expect(
          File(p.join(tempDir.path, 'flavorizr.yaml')).existsSync(),
          isFalse,
        );
      },
    );
  }
}
