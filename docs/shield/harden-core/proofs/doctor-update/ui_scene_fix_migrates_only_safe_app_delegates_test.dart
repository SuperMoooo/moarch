@Tags(['security'])
library;

import 'dart:io';

import 'package:moarch/src/utils/project_inspector.dart';
import 'package:moarch/src/utils/swift_utils.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

const _plist = '''
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
	<key>CFBundleName</key>
	<string>demo</string>
</dict>
</plist>
''';

/// The platform-channel setup Flutter's own docs taught before UIScene: the
/// channel is built from the root FlutterViewController while launching.
///
/// Under the UIScene lifecycle the app delegate's `window` is nil at that
/// point, so the force cast crashes the app on launch. Flutter's migration
/// guide moves this code into `didInitializeImplicitFlutterEngine`
/// (https://docs.flutter.dev/release/breaking-changes/uiscenedelegate).
const _delegateWithChannel = '''
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    let controller: FlutterViewController = window?.rootViewController as! FlutterViewController
    let batteryChannel = FlutterMethodChannel(
      name: "samples.flutter.dev/battery",
      binaryMessenger: controller.binaryMessenger
    )
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
''';

/// The stock AppDelegate with a second type declared below it in the same
/// file.
const _delegateWithHelperType = '''
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

final class ShareHandler {
  static let shared = ShareHandler()
}
''';

void main() {
  late Directory tempDir;
  late String root;

  Future<void> write(String relative, String content) async {
    final file = File(p.joinAll([root, ...p.posix.split(relative)]));
    await file.create(recursive: true);
    await file.writeAsString(content);
  }

  Future<Diagnostic> uiSceneFinding() async => (await ProjectInspector.inspect(
    root,
  )).singleWhere((d) => d.message.contains('UIScene lifecycle'));

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('ultron_ui_scene');
    root = tempDir.path;
  });

  tearDown(() => tempDir.delete(recursive: true));

  test(
    'doctor leaves an AppDelegate that reads the FlutterViewController while '
    'launching to a hand migration',
    () async {
      await write('ios/Runner/Info.plist', _plist);
      await write('ios/Runner/AppDelegate.swift', _delegateWithChannel);

      final finding = await uiSceneFinding();

      // Migrating it automatically keeps `window?.rootViewController as!`
      // in didFinishLaunchingWithOptions, where UIScene leaves `window` nil.
      expect(SwiftUtils.migrateToUIScene(_delegateWithChannel), isNull);
      expect(finding.isFixable, isFalse);
      expect(finding.hint, contains('uiscenedelegate'));
    },
  );

  test(
    'doctor registers the plugins from AppDelegate, not from a type declared '
    'after it',
    () async {
      await write('ios/Runner/Info.plist', _plist);
      await write('ios/Runner/AppDelegate.swift', _delegateWithHelperType);

      final finding = await uiSceneFinding();
      if (!finding.isFixable) return; // Left to a hand migration: safe.
      await finding.fix!();

      final migrated = File(
        p.join(root, 'ios', 'Runner', 'AppDelegate.swift'),
      ).readAsStringSync();
      expect(
        migrated.indexOf('func didInitializeImplicitFlutterEngine'),
        lessThan(migrated.indexOf('final class ShareHandler')),
        reason:
            'AppDelegate declares FlutterImplicitEngineDelegate, so the '
            'callback that registers the plugins has to be its own',
      );
    },
  );
}
