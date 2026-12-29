import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:moarch/src/commands/package_name_command.dart';
import 'package:test/test.dart';

import 'support/unreadable_files.dart';

const _gradle = 'android/app/build.gradle.kts';
const _xcodeProject = 'ios/Runner.xcodeproj/project.pbxproj';
const _macosInfo = 'macos/Runner/Configs/AppInfo.xcconfig';
const _packageFolder = 'android/app/src/main/kotlin/com/example/my_app';
const _mainActivity = '$_packageFolder/MainActivity.kt';
const _infoPlist = 'ios/Runner/Info.plist';

const _project = <String, String>{
  'pubspec.yaml': 'name: my_app\n',
  _gradle: '''
android {
    namespace = "com.example.my_app"
    defaultConfig {
        applicationId = "com.example.my_app"
    }
}
''',
  _mainActivity: 'package com.example.my_app\n\nclass MainActivity\n',
  '$_packageFolder/Notes.kt': '// no id in here\n',
  _xcodeProject: 'PRODUCT_BUNDLE_IDENTIFIER = com.example.myApp;\n',
  _macosInfo: 'PRODUCT_BUNDLE_IDENTIFIER = com.example.myApp\n',
  _infoPlist: '<plist>\n<dict>\n</dict>\n</plist>\n',
  'README.md': 'A shop.\n',
  'docs/DEEP_LINKS.md': '"package_name": "com.example.my_app"\n',
  'docs/IOS.md': '"appID": "com.example.myApp"\n',
  'android/app/google-services.json': '"package_name": "com.example.my_app"\n',
};

void main() {
  late Directory tempDir;
  late String root;
  late RecordingLogger logger;

  File file(String relative) => fileIn(root, relative);

  Future<int?> rename([List<String> flags = const []]) {
    logger = RecordingLogger();
    final runner = CommandRunner<int>('moarch', 'test')
      ..addCommand(PackageNameCommand(logger: logger));
    return runner.run([
      ...['package-name', 'com.acme.shop', '--path', root],
      ...flags,
    ]);
  }

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('moarch_rename_unreadable');
    root = tempDir.path;
    _project.forEach(
      (relative, content) => file(relative)
        ..createSync(recursive: true)
        ..writeAsStringSync(content),
    );
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  /// Runs the rename and expects it to stop on [blocking].
  Future<void> expectBlockedBy(
    List<String> blocking, {
    List<String> flags = const [],
  }) async {
    final before = snapshotOf(root);

    expect(await rename(flags), 1);

    expect(snapshotOf(root), before);
    for (final relative in blocking) {
      expect(
        logger.errors.join('\n'),
        allOf(contains(relative), contains('Save it as UTF-8 text')),
      );
    }
  }

  /// Runs the rename and expects it to finish, with a warning per [skipped]
  /// file that contains [advice].
  Future<void> expectRenamedWithout(
    List<String> skipped, {
    String advice = 'Save it as UTF-8 text',
  }) async {
    final before = snapshotOf(root);

    expect(await rename(), 0);

    final after = snapshotOf(root);
    expect(
      file(_gradle).readAsStringSync(),
      contains('applicationId = "com.acme.shop"'),
    );
    for (final relative in skipped) {
      expect(after[relative], before[relative]);
      final warnings = logger.warnings.where((w) => w.contains(relative));
      expect(warnings, hasLength(1));
      expect(warnings.single, contains(advice));
    }
  }

  for (final MapEntry(key: encoding, value: encode)
      in unreadableEncodings.entries) {
    group('with a $encoding file,', () {
      for (final relative in [
        _gradle,
        _mainActivity,
        _xcodeProject,
        _macosInfo,
      ]) {
        test('stops when it is $relative, which declares the id', () async {
          file(relative).saveUnreadable(encode);
          await expectBlockedBy([relative]);
        });
      }

      test('stops when it moves with the package, even with no id in '
          'it', () async {
        file('$_packageFolder/Notes.kt').saveUnreadable(encode);
        await expectBlockedBy(['$_packageFolder/Notes.kt']);
      });

      for (final relative in ['docs/DEEP_LINKS.md', 'docs/IOS.md']) {
        test('stops when $relative holds an old id', () async {
          file(relative).saveUnreadable(encode);
          await expectBlockedBy([relative]);
        });
      }

      test('renames the app around one that holds no id', () async {
        file('README.md').saveUnreadable(encode);
        await expectRenamedWithout(['README.md']);
      });

      test('renames the app around a Firebase config, id or not', () async {
        file('android/app/google-services.json').saveUnreadable(encode);
        await expectRenamedWithout(['android/app/google-services.json']);
      });

      for (final flags in [
        <String>[],
        ['--dry-run'],
      ]) {
        test('names both declaring files $flags', () async {
          file(_gradle).saveUnreadable(encode);
          file(_xcodeProject).saveUnreadable(encode);
          await expectBlockedBy([_gradle, _xcodeProject], flags: flags);
        });

        test('names both files that hold an old id $flags', () async {
          file('docs/DEEP_LINKS.md').saveUnreadable(encode);
          file('docs/IOS.md').saveUnreadable(encode);
          await expectBlockedBy([
            'docs/DEEP_LINKS.md',
            'docs/IOS.md',
          ], flags: flags);
        });
      }

      test('looks at no file when the id is already the one asked '
          'for', () async {
        expect(await rename(), 0);
        file('README.md').saveUnreadable(encode);

        expect(await rename(), 0);

        expect(logger.everything, isNot(contains('README.md')));
      });
    });
  }

  test('finds an old id in a UTF-16 big-endian file', () async {
    file('docs/DEEP_LINKS.md').saveUnreadable(utf16Be);
    await expectBlockedBy(['docs/DEEP_LINKS.md']);
  });

  test('renames the app around a binary property list and says how to '
      'convert it', () async {
    file(_infoPlist).writeAsBytesSync([
      ...ascii.encode('bplist00'),
      0xD1,
      0x00,
      ...ascii.encode('com.example.myApp'),
    ]);
    await expectRenamedWithout([_infoPlist], advice: 'plutil -convert xml1');
  });

  test('stops on a file that cannot be opened', () async {
    final before = snapshotOf(root);

    await withFileThatCannotBeOpened(file('README.md'), () async {
      await expectLater(rename(), throwsA(isA<FileSystemException>()));
    });

    expect(snapshotOf(root), before);
  });

  group('with an Xcode project in the binary format,', () {
    setUp(
      () => file(
        _xcodeProject,
      ).writeAsBytesSync([...'bplist00'.codeUnits, 0xD1, 0x01, 0x00]),
    );

    test('warns on every run and never says the id is already set', () async {
      await expectRenamedWithout([_xcodeProject], advice: 'in Xcode');

      expect(await rename(), 0);

      expect(logger.warnings.join('\n'), contains(_xcodeProject));
      expect(logger.everything, isNot(contains('Already')));
    });

    test('names it beside the file that stops the rename', () async {
      file(_gradle).saveUnreadable(utf16Le);

      expect(await rename(), 1);

      expect(
        logger.everything,
        allOf(contains(_gradle), contains(_xcodeProject)),
      );
    });

    test('names it instead of saying there is no app to rename', () async {
      for (final folder in ['android', 'macos']) {
        final directory = Directory('$root/$folder');
        if (directory.existsSync()) directory.deleteSync(recursive: true);
      }

      expect(await rename(), 1);

      expect(logger.errors.join('\n'), contains(_xcodeProject));
      expect(logger.everything, isNot(contains('No android/ or ios/')));
    });
  });
}
