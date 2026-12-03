@Tags(['security'])
library;

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/commands/package_name_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

const _gradle = '''
android {
    namespace = "com.example.my_app"
    defaultConfig {
        applicationId = "com.example.my_app"
    }
}
''';

const _mainActivity =
    'android/app/src/main/kotlin/com/example/my_app/MainActivity.kt';

void main() {
  late Directory dir;

  File file(String relative) => File(p.join(dir.path, relative));
  String read(String relative) => file(relative).readAsStringSync();
  void write(String relative, String content) => file(relative)
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(content);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('ultron_detected_ids');
    write('pubspec.yaml', 'name: my_app\n');
  });

  tearDown(() => dir.deleteSync(recursive: true));

  Future<int?> rename(String id) =>
      (CommandRunner<int>(
            'moarch',
            'test',
          )..addCommand(PackageNameCommand(logger: Logger(level: Level.quiet))))
          .run(['package-name', id, '--path', dir.path]);

  test('a comment line in MainActivity is not read as its package', () async {
    write('android/app/build.gradle.kts', _gradle);
    write(_mainActivity, '''
/*
package for the Android entry point: keep FlutterFragmentActivity.
*/
package com.example.my_app

class MainActivity : FlutterFragmentActivity()
''');
    write('lib/main.dart', '''
void main() {
  for (final flavor in ['dev', 'prod']) {
    print(flavor);
  }
}
''');

    await rename('com.acme.shop');

    expect(read('lib/main.dart'), contains('  for (final flavor in'));
  });

  test(
    "Groovy's hasProperty(\"namespace\") guard is not read as the namespace",
    () async {
      write('android/app/build.gradle', '''
android {
    if (project.android.hasProperty("namespace")) {
        namespace "com.example.my_app"
    }
    defaultConfig {
        applicationId "com.example.my_app"
    }
}
''');
      write(_mainActivity, 'package com.example.my_app\n');

      await rename('com.acme.shop');

      expect(
        read('android/app/build.gradle'),
        contains('    if (project.android.hasProperty("namespace")) {\n'),
      );
    },
  );

  test('a build setting in AppInfo.xcconfig is not read as an id', () async {
    write('android/app/build.gradle.kts', _gradle);
    write(_mainActivity, 'package com.example.my_app\n');
    write(
      'ios/Runner.xcodeproj/project.pbxproj',
      '\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.example.myApp;\n'
          '\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = "\$(BUNDLE_ID)";\n',
    );
    write(
      'macos/Runner/Configs/AppInfo.xcconfig',
      'PRODUCT_NAME = my_app\nPRODUCT_BUNDLE_IDENTIFIER = \$(BUNDLE_ID)\n',
    );

    await rename('com.acme.shop');

    // Each flavor's build configuration sets BUNDLE_ID: a literal id in its
    // place gives every flavor the same id.
    expect(
      read('ios/Runner.xcodeproj/project.pbxproj'),
      contains(r'PRODUCT_BUNDLE_IDENTIFIER = "$(BUNDLE_ID)";'),
    );
    expect(
      read('macos/Runner/Configs/AppInfo.xcconfig'),
      contains(r'PRODUCT_BUNDLE_IDENTIFIER = $(BUNDLE_ID)'),
    );
  });
}
