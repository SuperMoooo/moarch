@Tags(['security'])
library;

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/package_name_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// Package segments that are valid Android ids and are also names the
/// project walk skips as build output or caches. A source under such a folder
/// is moved to the new package's folder but never read by the walk that
/// rewrites its `package` line.
const _skippedNameSegments = ['build', 'ephemeral', 'Pods'];

void main() {
  late Directory dir;

  File file(String relative) => File(p.join(dir.path, relative));
  void write(String relative, String content) => file(relative)
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(content);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('ultron_moved_source_package');
  });

  tearDown(() => dir.deleteSync(recursive: true));

  Future<int?> rename(String id) =>
      (CommandRunner<int>(
            'moarch',
            'test',
          )..addCommand(PackageNameCommand(logger: Logger(level: Level.quiet))))
          .run(['package-name', id, '--path', dir.path]);

  /// The `package` every `MainActivity.kt` under `src/main/kotlin` declares.
  List<String> mainActivityPackages() =>
      Directory(p.join(dir.path, 'android/app/src/main/kotlin'))
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => p.basename(f.path) == 'MainActivity.kt')
          .map(
            (f) => RegExp(
              r'^package\s+(\S+)',
              multiLine: true,
            ).firstMatch(f.readAsStringSync())![1]!,
          )
          .toList();

  for (final segment in _skippedNameSegments) {
    test('MainActivity declares the namespace it is launched from after a '
        'rename away from com.acme.$segment', () async {
      final oldId = 'com.acme.$segment';
      write('pubspec.yaml', 'name: my_app\n');
      write(
        'android/app/build.gradle.kts',
        'android {\n'
            '    namespace = "$oldId"\n'
            '    defaultConfig {\n'
            '        applicationId = "$oldId"\n'
            '    }\n'
            '}\n',
      );
      write(
        'android/app/src/main/AndroidManifest.xml',
        '<activity android:name=".MainActivity" />\n',
      );
      write(
        'android/app/src/main/kotlin/com/acme/$segment/MainActivity.kt',
        'package $oldId\n\n'
            'import io.flutter.embedding.android.FlutterActivity\n\n'
            'class MainActivity : FlutterActivity()\n',
      );

      await rename('com.acme.shop');

      // `.MainActivity` in the manifest resolves against the namespace, so
      // a MainActivity in any other package is a ClassNotFoundException at
      // launch, though Kotlin compiles it.
      final namespace = RegExp(
        r'namespace = "([^"]+)"',
      ).firstMatch(file('android/app/build.gradle.kts').readAsStringSync())![1];
      expect(mainActivityPackages(), [namespace]);
    });
  }
}
