import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart' as p;

import '../../utils/flavorizr_config.dart';
import '../../utils/process_runner.dart';
import '../../utils/scaffold_catalog.dart';

/// Registers every flavor as its own app in one Firebase project.
///
/// Runs `flutterfire configure` once per flavor, with that flavor's ids and
/// output paths. Android then reads `android/app/src/<flavor>/` and iOS the
/// plist flutterfire links to the flavor's Xcode configurations, so
/// `Firebase.initializeApp()` in `main.dart` stays as it is.
class CreateFirebaseAppsCommand extends Command<int> {
  /// Creates the command. Tests pass their own [runner], and [onMacOS] to
  /// stand in for the machine.
  CreateFirebaseAppsCommand({
    required Logger logger,
    ProcessRunner runner = runInTerminal,
    bool? onMacOS,
  }) : _logger = logger,
       _runner = runner,
       _onMacOS = onMacOS ?? Platform.isMacOS {
    argParser.addOption(
      'path',
      abbr: 'p',
      defaultsTo: '.',
      help: 'Target project path (defaults to current directory).',
    );
  }

  final Logger _logger;
  final ProcessRunner _runner;
  final bool _onMacOS;

  static const List<String> _iosBuildModes = ['Debug', 'Profile', 'Release'];

  @override
  String get name => 'firebase-apps';

  @override
  String get description =>
      'Register each flavor as an app in one Firebase project (flutterfire '
      'configure, once per flavor).';

  @override
  String get invocation => 'moarch create firebase-apps <firebase-project-id>';

  @override
  Future<int> run() async {
    final root = p.absolute(argResults?['path'] as String? ?? '.');
    final rest = argResults?.rest ?? const <String>[];
    // The id goes to a shell on Windows, so only what Firebase allows passes.
    if (rest.length != 1 ||
        !RegExp(r'^[a-z][a-z0-9-]{4,28}[a-z0-9]$').hasMatch(rest.single)) {
      _logger.err('Say which Firebase project: $invocation');
      _logger.info(
        '  Its id (my-app-1a2b3) is in the Firebase console, under Project '
        'settings.',
      );
      return 1;
    }

    final context = ScaffoldContext.detect(root);
    final flavors = context.flavors;
    if (!context.hasAnyFirebase) {
      _logger.err('This project has no Firebase packages in pubspec.yaml.');
      return 1;
    }
    if (flavors.isEmpty) {
      _logger.err(
        'This project has no flavors. Run `flutterfire configure` for a '
        'single app, or `moarch create flavors` first.',
      );
      return 1;
    }
    final incomplete = flavors.where(
      (flavor) => flavor.androidId == null || flavor.iosId == null,
    );
    if (incomplete.isNotEmpty) {
      _logger.err(
        'flavorizr.yaml has no applicationId or bundleId for '
        '${incomplete.map((flavor) => flavor.name).join(', ')}.',
      );
      return 1;
    }
    if (_onMacOS && !_hasFlavorConfigurations(root, flavors.first.name)) {
      _logger.err(
        'The Xcode project has no ${flavors.first.name} configurations yet. '
        'Run `dart run flutter_flavorizr` first.',
      );
      return 1;
    }

    for (final flavor in flavors) {
      _logger.info('🧱 Firebase app for ${flavor.name}');
      for (final arguments in _runsFor(rest.single, flavor)) {
        final exitCode = await _runner(
          'flutterfire',
          arguments,
          workingDirectory: root,
        );
        if (exitCode != 0) {
          _logger.err('flutterfire stopped with exit code $exitCode.');
          _logger.info(
            '  It needs the Firebase CLI signed in (firebase login) and '
            '`dart pub global activate flutterfire_cli`. Running this '
            'command again is safe: an app that exists is reused.',
          );
          return exitCode;
        }
      }
    }

    _logger.success('');
    _logger.success('✅ One Firebase app per flavor in ${rest.single}.');
    if (!_onMacOS) {
      _logger.warn(
        '  flutterfire writes the iOS files only on a Mac: run this command '
        'there once, or download each GoogleService-Info.plist from the '
        'console into ios/config/<flavor>/.',
      );
    }
    _logger.info(
      '  main.dart needs no change: Firebase.initializeApp() reads the '
      "flavor's own files.",
    );
    return 0;
  }

  /// The `flutterfire configure` runs for [flavor]: one on Windows and
  /// Linux, and one per build mode on macOS, where each Xcode configuration
  /// is linked to its plist on its own.
  List<List<String>> _runsFor(String project, FlavorIds flavor) {
    final common = [
      'configure',
      '--yes',
      '--project=$project',
      '--platforms=android,ios',
      '--android-package-name=${flavor.androidId}',
      '--ios-bundle-id=${flavor.iosId}',
      '--out=lib/config/firebase/firebase_options_${flavor.name}.dart',
      '--android-out=android/app/src/${flavor.name}/google-services.json',
    ];
    if (!_onMacOS) return [common];
    return [
      for (final mode in _iosBuildModes)
        [
          ...common,
          '--ios-build-config=$mode-${flavor.name}',
          '--ios-out=ios/config/${flavor.name}/GoogleService-Info.plist',
        ],
    ];
  }

  static bool _hasFlavorConfigurations(String root, String flavor) {
    final project = File(
      p.join(root, 'ios', 'Runner.xcodeproj', 'project.pbxproj'),
    );
    return project.existsSync() &&
        project.readAsStringSync().contains('Debug-$flavor');
  }
}
