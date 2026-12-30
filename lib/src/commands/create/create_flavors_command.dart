import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import '../../templates/config/flavor_templates.dart';
import '../../templates/misc/dev_templates.dart';
import '../../utils/file_utils.dart';
import '../../utils/flavorizr_config.dart';
import '../../utils/gitignore_utils.dart';
import '../../utils/package_versions.dart';
import '../../utils/process_runner.dart';
import '../../utils/project_file.dart';
import '../../utils/project_manifest.dart';
import '../../utils/pubspec_utils.dart';
import '../../utils/scaffold_catalog.dart';
import '../../utils/scaffold_refresh.dart';
import '../../utils/string_utils.dart';

/// Sets a project up for flavors via [flutter_flavorizr].
///
/// moarch writes the configuration (`flavorizr.yaml`, an icon and a
/// `.env.<flavor>` per flavor) and the Dart side (`AppFlavor`); the user then
/// runs `dart run flutter_flavorizr`, which patches Gradle, the Android
/// manifest and the Xcode project. The project keeps its single `main.dart`.
///
/// Running it again follows `flavorizr.yaml`: a flavor added there gets its
/// files too.
///
/// [flutter_flavorizr]: https://pub.dev/packages/flutter_flavorizr
class CreateFlavorsCommand extends Command<int> {
  /// Creates the flavors command.
  CreateFlavorsCommand({required Logger logger}) : _logger = logger {
    argParser.addOption(
      'path',
      abbr: 'p',
      defaultsTo: '.',
      help: 'Target project path (defaults to current directory).',
    );
  }

  final Logger _logger;

  @override
  String get name => 'flavors';

  @override
  String get description =>
      'Set up flavors: flavorizr.yaml, a .env and an icon per flavor, and '
      'AppFlavor (single main.dart).';

  @override
  String get invocation => 'moarch create flavors [<name>...]';

  @override
  Future<int> run() async {
    final root = p.absolute(argResults?['path'] as String? ?? '.');
    final named = argResults?.rest ?? const <String>[];

    final pubspecFile = File(p.join(root, 'pubspec.yaml'));
    final configFile = File(p.join(root, FlavorizrConfig.path));
    final declared = configFile.existsSync()
        ? FlavorizrConfig.flavors(
            readProjectFile(configFile),
          ).map((flavor) => flavor.name).toList()
        : const <String>[];
    if (declared.isNotEmpty &&
        named.isNotEmpty &&
        !_sameNames(declared, named)) {
      _logger.err(
        'flavorizr.yaml already declares ${declared.join(', ')}. Add or '
        'rename flavors there, then run `moarch create flavors` without '
        'names.',
      );
      return 1;
    }
    final flavors = declared.isNotEmpty
        ? declared
        : named.isNotEmpty
        ? named
        : FlavorTemplates.defaultFlavors;

    final invalid = flavors
        .where((f) => !RegExp(r'^[a-z][a-z0-9]*$').hasMatch(f))
        .toList();
    if (invalid.isNotEmpty) {
      _logger.err('Invalid flavor name(s): ${invalid.join(', ')}');
      _logger.info(
        '  Flavor names must be lowercase letters/digits — they '
        'become Gradle flavor names and bundle id suffixes.',
      );
      return 1;
    }

    final problem = _flavorsProblem(flavors);
    if (problem != null) {
      _logger.err(problem);
      return 1;
    }

    if (!pubspecFile.existsSync()) {
      _logger.err('No pubspec.yaml at $root — is this a Flutter project?');
      return 1;
    }

    final unreadable = _unreadableFilesIn(root);
    if (unreadable.isNotEmpty) {
      _logger.err('Nothing was written: moarch cannot read these files.');
      for (final file in unreadable.all) {
        _logger.err('    ${file.describeIn(root)}');
      }
      return 1;
    }

    final before = ScaffoldContext.detect(root);
    final appTitle = _appTitle(pubspecFile);
    final androidId = before.androidApplicationId ?? 'com.example.app';
    final iosId = before.iosBundleId ?? androidId;

    _logger.info('');
    _logger.info('🧱 moarch — flavors: ${flavors.join(', ')}');
    _logger.info('   app name: $appTitle');
    _logger.info('   android:  $androidId   ios: $iosId');
    _logger.info('');

    if (!Directory(p.join(root, 'android')).existsSync()) {
      _logger.warn(
        "  android/ not found — flavorizr's Android processors "
        'will have nothing to patch.',
      );
    }
    if (!Directory(p.join(root, 'ios')).existsSync()) {
      _logger.warn(
        "  ios/ not found — flavorizr's iOS processors "
        'will have nothing to patch.',
      );
    }

    final progress = _logger.progress('Writing flavor configuration');
    FileUtils.beginSession();
    final changes = <String>[];
    final edited = <ScaffoldSpec>[];
    try {
      FileUtils.keepOriginal([
        configFile.path,
        pubspecFile.path,
        GitignoreUtils.fileIn(root).path,
        p.join(root, ProjectManifest.fileName),
        for (final spec in _describingSpecs)
          before.resolve(spec.pathIn(before)),
      ]);
      final manifest = ProjectManifest.loadOrCreate(root);

      Future<void> write(String relative, String content) async {
        final path = before.resolve(relative);
        if (!await FileUtils.writeFile(path, content)) return;
        manifest.record(root, path, content);
        changes.add('+ $relative');
      }

      await write(
        FlavorizrConfig.path,
        FlavorTemplates.flavorizrYaml(
          appTitle: appTitle,
          androidId: androidId,
          iosId: iosId,
          flavors: flavors,
        ),
      );
      if (_addIosTargets(root, configFile, manifest)) {
        changes.add('~ flavorizr.yaml: the iOS configurations and schemes');
      }
      // One icon per flavor, so the builds are told apart on a home screen.
      for (final flavor in flavors) {
        await write(
          'flutter_launcher_icons-$flavor.yaml',
          DevTemplates.launcherIconsFlavor(flavor),
        );
        if (await _copyIosIcon(root, flavor)) {
          changes.add('+ AppIcon-$flavor (a copy of the current iOS icon)');
        }
        if (await _seedEnv(root, flavor)) changes.add('+ .env.$flavor');
      }
      await write(
        'lib/config/env/app_flavor.dart',
        FlavorTemplates.appFlavor(flavors),
      );
      await write('.vscode/tasks.json', DevTemplates.vscodeTasks(flavors));
      final ignored = await GitignoreUtils.ensureRules(root, [
        for (final flavor in flavors) '.env.$flavor',
      ]);
      if (ignored.isNotEmpty) changes.add('~ .gitignore: ${ignored.join(' ')}');
      await PubspecUtils.ensureDependencies(
        root,
        dependencies: const [],
        devDependencies: [
          PackageVersions.entry('flutter_flavorizr'),
          PackageVersions.entry('flutter_launcher_icons'),
        ],
      );

      // Read again: flavorizr.yaml now exists, so these render per flavor.
      final after = ScaffoldContext.detect(root);
      for (final spec in _describingSpecs) {
        switch (refreshUntouched(after, manifest, spec)) {
          case RefreshOutcome.refreshed:
            changes.add('~ ${spec.pathIn(after)}');
          case RefreshOutcome.edited:
            edited.add(spec);
          case RefreshOutcome.unchanged:
            break;
        }
      }
      if (!await manifest.save(root)) {
        _logger.warn(ProjectManifest.unrecordedWarning(root));
      }
      progress.complete('Done');
    } catch (e) {
      progress.fail('Failed: $e');
      FileUtils.rollback();
      return 1;
    }

    _report(root, before, flavors, changes, edited);
    return 0;
  }

  void _report(
    String root,
    ScaffoldContext context,
    List<String> flavors,
    List<String> changes,
    List<ScaffoldSpec> edited,
  ) {
    _logger.success('');
    for (final change in changes) {
      _logger.info('  $change');
    }
    for (final spec in edited) {
      _logger.info(
        '  · ${spec.pathIn(context)} was edited: `moarch update ${spec.name} '
        '--diff` shows what the flavors change in it.',
      );
    }
    final first = flavors.first;
    final steps = [
      'Review the app names and ids in flavorizr.yaml',
      ProjectSdk.display(ProjectSdk.of(root).flutter(['pub', 'get'])),
      'dart run flutter_flavorizr   (native side only; lib/ is not touched)',
      'Fill in ${flavors.map((flavor) => '.env.$flavor').join(', ')}, then '
          'pick one: moarch env $first',
      if (context.hasAnyFirebase)
        'moarch create firebase-apps <firebase-project-id>   (one Firebase '
            'app per flavor)',
      'flutter run --flavor $first, or "$first" in Run & Debug',
      'Icons: put assets/brand/launcher/<flavor>.png (1024x1024) for each '
          'flavor, then dart run flutter_launcher_icons',
    ];
    _logger.info('');
    _logger.info('  Next:');
    for (final (index, step) in steps.indexed) {
      _logger.info('    ${index + 1}. $step');
    }
    _logger.info('');
  }

  /// The files that describe the flavors, refreshed while nobody has edited
  /// them.
  static final List<ScaffoldSpec> _describingSpecs = [
    'app-flavor',
    'vscode-tasks',
    'vscode-launch',
    'workflow-ios',
    'workflow-shorebird',
    'fastfile',
    'code-push-doc',
    'screenshots-doc',
    'workflow-android',
    'readme',
    'flavors-doc',
    'release-doc',
    'workflow-doc',
  ].map(ScaffoldCatalog.byName).nonNulls.toList();

  /// Reads everything the command will, so it stops before the first write.
  static UnreadableFiles _unreadableFilesIn(String root) {
    final unreadable = UnreadableFiles();
    final context = ScaffoldContext.detect(root, read: unreadable.read);
    context
      ..androidApplicationId
      ..iosBundleId;
    final gitignore = GitignoreUtils.fileIn(root);
    if (gitignore.existsSync()) unreadable.read(gitignore);
    for (final spec in _describingSpecs) {
      final file = File(context.resolve(spec.pathIn(context)));
      if (!file.existsSync()) continue;
      unreadable.read(file);
      spec.template(context);
    }
    return unreadable;
  }

  static bool _sameNames(List<String> declared, List<String> named) =>
      declared.length == named.length && declared.toSet().containsAll(named);

  /// Adds the instructions a flavorizr.yaml from before moarch 12.3 lacks.
  static bool _addIosTargets(
    String root,
    File config,
    ProjectManifest manifest,
  ) {
    final source = config.readAsStringSync();
    if (!FlavorizrConfig.lacksIosTargets(source)) return false;
    final patched = FlavorizrConfig.addIosTargets(source);
    final wasUntouched =
        manifest.recordedHash(root, config.path) ==
        ProjectManifest.hashContent(source);
    config.writeAsStringSync(patched);
    if (wasUntouched) manifest.record(root, config.path, patched);
    return true;
  }

  /// Each flavor's Xcode configurations ask for `AppIcon-<flavor>`, and a
  /// build without that set fails. The app's current icon stands in until
  /// the flavor has its own.
  static Future<bool> _copyIosIcon(String root, String flavor) async {
    final icons = p.join(root, 'ios', 'Runner', 'Assets.xcassets');
    final source = Directory(p.join(icons, 'AppIcon.appiconset'));
    final target = p.join(icons, 'AppIcon-$flavor.appiconset');
    if (!source.existsSync() || Directory(target).existsSync()) return false;
    for (final file in source.listSync().whereType<File>()) {
      await FileUtils.writeBytes(
        p.join(target, p.basename(file.path)),
        file.readAsBytesSync(),
      );
    }
    return true;
  }

  /// Starts `.env.<flavor>` as a copy of the values the app runs on today.
  static Future<bool> _seedEnv(String root, String flavor) async {
    for (final name in const ['.env', '.env.example']) {
      final source = File(p.join(root, name));
      if (!source.existsSync()) continue;
      return FileUtils.writeBytes(
        p.join(root, '.env.$flavor'),
        source.readAsBytesSync(),
      );
    }
    return false;
  }

  /// Android build types and source sets, which a product flavor cannot share
  /// a name with.
  static const _androidNames = {'debug', 'lint', 'main', 'profile', 'release'};

  /// Why [flavors] cannot be set up together, or null when they can.
  String? _flavorsProblem(List<String> flavors) {
    for (final flavor in flavors) {
      if (_androidNames.contains(flavor) || flavor.startsWith('test')) {
        return '"$flavor" cannot name a flavor: Android keeps it for its own '
            'builds. Pick another name (qa, staging, beta...).';
      }
      if (StringUtils.dartReservedWords.contains(flavor)) {
        return '"$flavor" cannot name a flavor: it is a reserved word in '
            'Dart, and each flavor is an enum value there.';
      }
      if (flavors.where((other) => other == flavor).length > 1) {
        return 'The flavor "$flavor" is named more than once.';
      }
    }
    if (flavors.contains('prod') && flavors.contains('production')) {
      return 'prod and production are both the production flavor, and would '
          'share one app id. Keep one of them.';
    }
    return null;
  }

  /// The app's display name, title-cased from the pubspec `name` field
  /// (`my_app` → `My App`).
  String _appTitle(File pubspecFile) {
    try {
      final doc = loadYaml(pubspecFile.readAsStringSync());
      final name = doc is Map ? '${doc['name']}' : 'App';
      final words = name
          .split(RegExp(r'[_\-\s]+'))
          .where((w) => w.isNotEmpty)
          .map((w) => '${w[0].toUpperCase()}${w.substring(1)}');
      return words.isEmpty ? 'App' : words.join(' ');
    } catch (_) {
      return 'App';
    }
  }
}
