import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart' as p;

import '../init/init_checklists.dart';
import '../init/init_options.dart';
import '../init/init_plan.dart';
import '../init/native_patcher.dart';
import '../templates/assets/bundled_fonts.dart';
import '../templates/misc/assets_templates.dart';
import '../templates/misc/deep_links_templates.dart';
import '../templates/misc/dev_templates.dart';
import '../utils/app_id_utils.dart';
import '../utils/checklist.dart';
import '../utils/file_utils.dart';
import '../utils/gitignore_utils.dart';
import '../utils/project_file.dart';
import '../utils/project_manifest.dart';
import '../utils/pubspec_utils.dart';
import '../utils/scaffold_catalog.dart';
import '../utils/state_management.dart';
import '../utils/widget_catalog.dart';
import '../version.dart';

/// Creates the project-initialization CLI command.
class InitCommand extends Command<int> {
  /// Creates the project initialization command.
  InitCommand({required Logger logger}) : _logger = logger {
    argParser
      ..addOption(
        'path',
        abbr: 'p',
        help: 'Target project path (defaults to current directory).',
        defaultsTo: '.',
      )
      ..addFlag(
        'all',
        abbr: 'a',
        negatable: false,
        help: 'Skip checklist and generate everything.',
      )
      ..addOption(
        'preset',
        allowed: [for (final preset in initPresets) preset.slug],
        allowedHelp: {
          for (final preset in initPresets) preset.slug: preset.name,
        },
        help:
            'Start the checklists from a kind of app. Skips the "Project '
            'type" question; the checklists still follow.',
      )
      ..addOption(
        'state',
        abbr: 's',
        allowed: ['riverpod', 'bloc'],
        help:
            'State management. Skips that checklist; the only way to pick '
            'one with --all.',
      )
      ..addFlag(
        'dry-run',
        negatable: false,
        help: 'Preview the files that would be created without writing them.',
      );
  }

  final Logger _logger;

  @override
  String get name => 'init';

  @override
  String get description => 'Scaffold a full Flutter project structure.';

  @override
  Future<int> run() async {
    final root = p.absolute(argResults?['path'] as String? ?? '.');
    final dryRun = argResults?['dry-run'] as bool? ?? false;
    final presetFlag = argResults?['preset'] as String?;
    final everything = argResults?['all'] as bool? ?? false;
    if (everything && presetFlag != null) {
      throw UsageException(
        '--all and --preset both choose the options; pass one of them.',
        usage,
      );
    }

    _logger.info('');
    _logger.info('🧱 moarch — Initializing project...');
    _logger.info('');

    final stateFlag = switch (argResults?['state'] as String?) {
      'bloc' => StateManagement.bloc,
      'riverpod' => StateManagement.riverpod,
      _ => null,
    };
    final Set<String> options;
    final StateManagement stateManagement;
    if (everything) {
      options = {...InitOptions.everything};
      stateManagement = stateFlag ?? StateManagement.riverpod;
    } else {
      try {
        (:options, :stateManagement) = InitChecklists.ask(
          presetFlag: presetFlag,
          stateFlag: stateFlag,
        );
      } on ChecklistCancelled {
        _logger.info('Cancelled — nothing was generated.');
        return 0;
      }
    }

    if (options.contains(InitOptions.authFeature) &&
        options.contains(InitOptions.firebaseAuth) &&
        options.contains(InitOptions.dio)) {
      _logger.info(
        '  Note: the auth feature is generated against Firebase Auth.',
      );
    }
    for (final note in InitOptions.reconcile(options)) {
      _logger.info('  Note: $note');
    }

    final plan = InitPlan(
      options: options,
      stateManagement: stateManagement,
      projectRoot: root,
      projectName: ScaffoldContext.detect(
        root,
        read: UnreadableFiles().read,
      ).projectName,
    );
    final unreadable = _unreadableFilesIn(root, plan);
    if (unreadable.isNotEmpty) {
      _logger.err('Nothing was written: moarch cannot read these files.');
      for (final file in unreadable.all) {
        _logger.err('    ${file.describeIn(root)}');
      }
      return 1;
    }

    final patcher = NativePatcher(logger: _logger, plan: plan, dryRun: dryRun);
    final progress = _logger.progress(
      dryRun ? 'Previewing structure' : 'Creating structure',
    );

    // A project that already has a manifest keeps its records: init only
    // writes what is missing, so a new one would make `update` forget every
    // file it vouched for.
    final earlier = ProjectManifest.load(root);
    final manifest = ProjectManifest(
      version: packageVersion,
      generatedAt: DateTime.now(),
      generatedWith: earlier?.generatedWith,
      files: earlier?.files,
      stack: [
        ...options,
        stateManagement.isBloc ? InitOptions.bloc : InitOptions.riverpod,
      ]..sort(),
    );
    FileUtils.beginSession(
      dryRun: dryRun,
      manifest: manifest,
      projectRoot: root,
    );
    FileUtils.keepOriginal([
      for (final path in ['pubspec.yaml', 'analysis_options.yaml'])
        p.join(root, path),
      GitignoreUtils.fileIn(root).path,
      for (final file in patcher.files) file.path,
    ]);

    // False when a main.dart the developer wrote was left in place.
    final bool wroteMainDart;
    try {
      wroteMainDart = await _writeCatalogFiles(plan);
      await _writeProjectFiles(plan, dryRun: dryRun);
      await _writeAssets(plan);
      if (dryRun) {
        _describePubspecChanges(plan);
      } else {
        await _patchPubspec(plan);
      }
      await patcher.patch();
      progress.complete('Done');
    } catch (e) {
      progress.fail('Failed: $e');
      if (!dryRun) {
        FileUtils.rollback();
        _logger.info('  Rolled back partially generated files.');
      }
      return 1;
    }

    if (dryRun) {
      _logger.info('');
      _logger.info('Dry run — the following files would be created:');
      for (final path in FileUtils.plannedWrites) {
        _logger.info('  ${p.relative(path, from: root)}');
      }
      _logger.info('');
      _logger.info('Run without --dry-run to actually scaffold.');
      return 0;
    }

    // Written last, so it only ever describes a scaffold that completed.
    if (!await manifest.save(root)) {
      _logger.warn(ProjectManifest.unrecordedWarning(root));
    }
    _printNextSteps(plan, wroteMainDart: wroteMainDart);
    return 0;
  }

  /// Writes the plan's catalog entries and widgets. Returns whether
  /// `main.dart` was written.
  Future<bool> _writeCatalogFiles(InitPlan plan) async {
    var wroteMainDart = false;
    for (final spec in plan.specs) {
      final wrote = await FileUtils.writeFile(
        plan.context.resolve(spec.path),
        spec.template(plan.context),
        overwriteWhen: _isFlutterCreateOutput[spec.name],
      );
      if (spec.name == 'main') wroteMainDart = wrote;
    }
    final libPath = p.join(plan.projectRoot, 'lib');
    for (final widget in plan.widgets) {
      await FileUtils.writeFile(
        widget.pathIn(libPath),
        WidgetCatalog.sourceFor(widget, plan.widgetVariants),
      );
    }
    for (final widget in plan.skippedWidgets) {
      _logger.info(
        '  Skipped ${widget.title} (needs the GoRouter option) — add it later '
        'with: moarch create widget ${widget.name}',
      );
    }
    return wroteMainDart;
  }

  /// The files `flutter create` writes that moarch replaces, by catalog slug.
  static final Map<String, bool Function(String)> _isFlutterCreateOutput = {
    'main': _isFlutterCounterDemo,
    'widget-test': _isFlutterCounterTest,
    'readme': _isFlutterStockReadme,
  };

  /// Writes what a project owns from its first day, so `update` never
  /// refreshes it: the `.env` pair, the ignore rules, the folders and the
  /// translations.
  Future<void> _writeProjectFiles(InitPlan plan, {required bool dryRun}) async {
    final root = plan.projectRoot;
    for (final folder in ['lib/features', 'test/unit', 'test/integration']) {
      await FileUtils.createDir(plan.context.resolve(folder));
    }
    await FileUtils.writeFile(p.join(root, '.env'), 'BASE_URL=\n');
    await FileUtils.writeFile(
      p.join(root, '.env.example'),
      '# Copy to `.env` and fill in. `.env` is gitignored; this file is not,\n'
      '# so keep it free of real values and add a line here whenever you add\n'
      '# an @EnviedField to lib/config/env/app_env.dart.\n'
      'BASE_URL=\n',
    );

    final gitignore = GitignoreUtils.fileIn(root);
    if (!gitignore.existsSync() || dryRun) {
      await FileUtils.writeFile(
        gitignore.path,
        GitignoreUtils.render(_ignoreRules),
      );
    } else {
      await GitignoreUtils.ensureRules(root, _ignoreRules);
    }

    if (plan.has(InitOptions.localizations)) {
      await FileUtils.writeFile(
        p.join(root, 'lib', 'l10n', 'app_en.arb'),
        '{\n  "@@locale": "en",\n  "appTitle": "Moarch App",\n  "welcome": "Welcome"\n}\n',
      );
      await FileUtils.writeFile(
        p.join(root, 'lib', 'l10n', 'app_pt.arb'),
        '{\n  "@@locale": "pt",\n  "appTitle": "App Moarch",\n  "welcome": "Bem-vindo"\n}\n',
      );
      await FileUtils.writeFile(
        p.join(root, 'lib', 'l10n', 'l10n.dart'),
        "import 'dart:ui';\n"
        '\n'
        'class L10n {\n'
        "  static const all = [Locale('en'), Locale('pt')];\n"
        '}\n',
      );
      await FileUtils.writeFile(
        p.join(root, 'l10n.yaml'),
        DevTemplates.l10nYaml(),
      );
    }
    if (plan.has(InitOptions.easyLocalization)) {
      await FileUtils.writeFile(
        p.join(root, 'assets', 'translations', 'en.json'),
        '{\n  "appTitle": "Moarch App",\n  "welcome": "Welcome"\n}\n',
      );
      await FileUtils.writeFile(
        p.join(root, 'assets', 'translations', 'pt.json'),
        '{\n  "appTitle": "App Moarch",\n  "welcome": "Bem-vindo"\n}\n',
      );
    }
  }

  /// Secrets and generated files that must never be committed. The models'
  /// generated halves are among them because CI runs `build_runner` before it
  /// analyzes.
  static const _ignoreRules = [
    '.fvm/',
    'android/key.properties',
    'android/*.jks',
    '*.jks',
    '*.jks.old',
    '*.keystore',
    '.env',
    // The template is meant to be committed; the negation keeps it that
    // way under a broader `.env*` rule further up someone's file.
    '!.env.example',
    'lib/config/env/app_env.g.dart',
    // build_runner's output. Committed nowhere: CI runs
    // `build_runner build` before it analyzes or tests, so the files are
    // always a command away, and keeping them out spares every branch the
    // merge conflicts a regenerated file guarantees.
    '*.freezed.dart',
    '*.g.dart',
    // Claude Code's per-person settings; `.claude/settings.json` is the
    // shared half and is committed.
    '.claude/settings.local.json',
  ];

  /// Writes the asset folders and the two bundled fonts. Git keeps no empty
  /// folder, and a declared one that is missing breaks the build.
  Future<void> _writeAssets(InitPlan plan) async {
    for (final folder in [
      ...AssetsTemplates.bundledFolders,
      AssetsTemplates.launcherFolder,
    ]) {
      await FileUtils.writeFile(
        p.joinAll([plan.projectRoot, ...folder.split('/'), '.gitkeep']),
        '',
      );
    }
    await FileUtils.writeFile(
      p.join(plan.projectRoot, 'assets', 'README.md'),
      AssetsTemplates.readme(
        withTranslations: plan.has(InitOptions.easyLocalization),
      ),
    );
    for (final font in BundledFont.all) {
      await FileUtils.writeBytes(
        plan.context.resolve(font.assetPath),
        font.bytes,
      );
      await FileUtils.writeFile(
        plan.context.resolve(font.licensePath),
        font.license,
      );
    }
  }

  static List<String> _assetFolders(InitPlan plan) => [
    if (plan.has(InitOptions.easyLocalization)) 'assets/translations/',
    ...AssetsTemplates.bundledFolders,
  ];

  static List<String> _flutterFlags(InitPlan plan) => [
    if (plan.has(InitOptions.localizations)) 'generate: true',
    'uses-material-design: true',
  ];

  Future<void> _patchPubspec(InitPlan plan) async {
    final root = plan.projectRoot;
    await PubspecUtils.ensureDependencies(
      root,
      dependencies: plan.packages,
      devDependencies: plan.devPackages,
      // `flutter create` writes its own `material_ui` (3.50 on), at a floor
      // below the API the templates use.
      raiseFloors: true,
    );
    // sqlite3's build hook then downloads SQLite3MultipleCiphers instead of
    // plain SQLite, which ignores `PRAGMA key`.
    if (plan.has(InitOptions.encryptedDb)) {
      await PubspecUtils.ensureHookUserDefine(
        root,
        package: 'sqlite3',
        key: 'source',
        value: 'sqlite3mc',
      );
    }
    await PubspecUtils.ensureFlutterFlags(root, flags: _flutterFlags(plan));
    await PubspecUtils.ensureAssets(root, assets: _assetFolders(plan));
    await PubspecUtils.ensureFonts(
      root,
      assetsByFamily: {
        for (final font in BundledFont.all) font.family: font.assetPath,
      },
    );
  }

  void _describePubspecChanges(InitPlan plan) {
    _logger.info('  Would update pubspec.yaml with:');
    for (final package in [...plan.packages, ...plan.devPackages]) {
      _logger.info('    + $package');
    }
    _logger.info(
      '  Would set ${_flutterFlags(plan).join(' and ')} in pubspec.yaml',
    );
    _logger.info(
      '  Would declare ${BundledFont.all.map((f) => f.family).join(' and ')} '
      'under flutter: fonts and ${_assetFolders(plan).join(', ')} under '
      'flutter: assets in pubspec.yaml',
    );
  }

  void _printNextSteps(InitPlan plan, {required bool wroteMainDart}) {
    _logger.success('');
    _logger.success('✅  Project scaffolded!');
    _logger.info('');
    // .vscode/settings.json points dart.flutterSdkPath at .fvm/flutter_sdk,
    // and only `fvm use` creates it. Until then the Dart extension does not
    // complain — it quietly falls back to the Flutter on PATH, which is the
    // version .fvmrc exists to stop using. So this comes before pub get.
    _logger.info('  Run: fvm use   (creates .fvm/flutter_sdk, which');
    _logger.info(
      '       .vscode/settings.json points the editor at — until it',
    );
    _logger.info(
      '       exists, debug and the analyzer use your PATH Flutter)',
    );
    _logger.info('');
    _logger.info(
      '  The selected scaffold dependencies were added to pubspec.yaml.',
    );
    _logger.info('  Then:  fvm flutter pub get');
    // config/env/app_env.dart is a `part` of an envied-generated file, so the
    // project does not analyze cleanly until build_runner has produced
    // app_env.g.dart. Say so here rather than letting it look like a bug.
    _logger.info('  Then:  fvm dart run build_runner build');
    _logger.info(
      '         (generates config/env/app_env.g.dart from .env — required)',
    );
    _logger.info('');
    // Nothing in the scaffold is reachable without its root wiring, and a
    // main.dart moarch was not allowed to touch has none.
    if (!wroteMainDart) {
      _logger.warn('  lib/main.dart is yours, so it was left alone.');
      _logger.info('    Call `await setupInjector()` before runApp and');
      if (plan.stateManagement.isBloc) {
        _logger.info(
          '    provide the app-wide blocs — see the App widget moarch',
        );
        _logger.info('    generates for the shape it expects.');
      } else {
        _logger.info('    wrap your app in a ProviderScope — see the App');
        _logger.info('    widget moarch generates for the shape it expects.');
      }
      _logger.info('');
    }
    _logger.info(
      '  Dependencies are registered in lib/config/di/injector.dart,',
    );
    _logger.info('  and `moarch create feature` adds to it.');
    if (!plan.stateManagement.isBloc) {
      _logger.info('  Notifiers stay Riverpod providers and read the locator.');
    }
    _logger.info('');
    if (plan.stateManagement.isBloc) {
      _logger.info('  For the bloc lint rules in analysis_options.yaml,');
      _logger.info('  install the CLI once:');
      _logger.info('    dart pub global activate bloc_tools');
      _logger.info('    bloc lint .');
      _logger.info('');
    }
    if (plan.has(InitOptions.authFeature) && !plan.hasFirebaseAuthFeature) {
      _logger.info(
        '  Auth feature generated at lib/features/auth/ — adjust the /auth/*',
      );
      _logger.info(
        '  paths in core/constants/api_constants.dart, the payload keys in',
      );
      _logger.info(
        '  auth_remote_datasource.dart and the fields GET /auth/me returns in',
      );
      _logger.info('  data/models/user_model.dart to your API contract.');
      if (plan.hasZeroTapSignIn) {
        _logger.info(
          '  Zero-tap sign-in needs four endpoints on your backend: '
          'docs/AUTH.md.',
        );
      }
      _logger.info('');
    }
    if (plan.hasFirebaseAuthFeature) {
      _logger.info(
        '  Auth feature generated at lib/features/auth/ — Firebase Auth with',
      );
      _logger.info('  email/password and Google sign-in. Before it runs:');
      _logger.info(
        '    1. flutterfire configure  (writes the google-services files)',
      );
      _logger.info(
        '    2. Firebase console → Authentication → Sign-in method: enable',
      );
      _logger.info('       Email/Password and Google');
      _logger.info(
        '    3. Android: add your SHA-1 and SHA-256 to the Firebase project,',
      );
      _logger.info('       then re-download google-services.json');
      _logger.info(
        '    4. iOS: GIDClientID + the REVERSED_CLIENT_ID URL scheme in',
      );
      _logger.info(
        '       Info.plist — `moarch doctor --fix` copies them across',
      );
      _logger.info('');
      _logger.info('  Full guide: docs/FIREBASE_SETUP.md');
      _logger.info('');
    } else if (plan.usesFirebase) {
      _logger.info(
        '  Firebase selected — run `flutterfire configure` before the first',
      );
      _logger.info('  launch. See docs/FIREBASE_SETUP.md.');
      _logger.info('');
    }
    if (plan.has(InitOptions.deepLinks)) {
      _logger.info(
        '  Deep links — replace ${DeepLinksTemplates.placeholderHost} with your '
        'domain in AndroidManifest.xml,',
      );
      _logger.info(
        '  then host the two files in docs/DEEP_LINKS.md and add the iOS '
        'capability.',
      );
      _logger.info('');
    }
    // Said here rather than left to the docs: the palette is the first file
    // most people open, and it is the one place the choice is invisible.
    if (!plan.has(InitOptions.darkTheme)) {
      _logger.info('  One brand palette in core/constants/app_design.dart —');
      _logger.info(
        '  add the dark half later with `moarch create theme --dark`.',
      );
      _logger.info('');
    }
    _logger.info('  moarch create feature <name>   → generate a feature');
    _logger.info('');
  }

  /// Whether [source] is still the counter app `flutter create` writes.
  ///
  /// Matched on private names only that template declares, and on a `main()`
  /// that does nothing but `runApp`, so a main.dart the developer wrote or
  /// set up (Firebase, a binding, an extra import) is never mistaken for it.
  static bool _isFlutterCounterDemo(String source) {
    if (!source.contains('_MyHomePageState') ||
        !source.contains('_incrementCounter')) {
      return false;
    }
    final code = source.replaceAll(RegExp(r'//.*'), '');
    final imports = RegExp(r"import\s+'([^']+)'").allMatches(code);
    final onlyFlutterImports = imports.every(
      (match) => const {
        'package:flutter/material.dart',
        'package:material_ui/material_ui.dart',
      }.contains(match[1]),
    );
    final plainMain = RegExp(
      r'void\s+main\(\)\s*\{\s*runApp\(const MyApp\(\)\);\s*\}',
    ).hasMatch(code);
    return onlyFlutterImports && plainMain;
  }

  /// The lines of the README `flutter create` writes, compared lowercased.
  ///
  /// Both template generations, read from the SDK's
  /// `templates/app/README.md.tmpl`: 3.29 to 3.38 link a lab and a cookbook,
  /// 3.44 on three learning pages. The links are matched by their exact text,
  /// so a link the team added to the list keeps the README theirs.
  static final List<RegExp> _flutterReadmeLines = [
    RegExp(r'^# \S.*$'),
    RegExp(r'^a new flutter project\.$'),
    RegExp(r'^## getting started$'),
    RegExp(r'^this project is a starting point for a flutter application\.$'),
    RegExp(
      r'^a few resources to get you started if this is your first flutter '
      r'project:$',
    ),
    RegExp(
      r'^- \[(lab: write your first flutter app|cookbook: useful flutter '
      r'samples|learn flutter|write your first flutter app|flutter learning '
      r'resources)\]\(https://docs\.flutter\.dev/[^)\s]*\)$',
    ),
    RegExp(r'^for help getting started with flutter development, view the$'),
    RegExp(
      r'^\[online documentation\]\(https://docs\.flutter\.dev/?\), which '
      r'offers tutorials,$',
    ),
    RegExp(
      r'^samples, guidance on mobile development, and a full api '
      r'reference\.$',
    ),
  ];

  /// Whether [source] is still the README `flutter create` writes.
  ///
  /// Every non-empty line has to be one the template has, so a README the
  /// team added a section to is never mistaken for it, even though it still
  /// carries the template's own sentences.
  static bool _isFlutterStockReadme(String source) {
    final lines = source
        .split('\n')
        .map((line) => line.trim().toLowerCase())
        .where((line) => line.isNotEmpty);
    return source.contains('A new Flutter project.') &&
        lines.every(
          (line) =>
              _flutterReadmeLines.any((pattern) => pattern.hasMatch(line)),
        );
  }

  /// Whether [source] is still the counter test `flutter create` writes — the
  /// one that pumps the demo app [_isFlutterCounterDemo] matches.
  static bool _isFlutterCounterTest(String source) =>
      source.contains('Counter increments smoke test') &&
      source.contains('MyApp()');

  /// The files already in [root] that `init` reads and cannot, all of them
  /// found before the first write.
  static UnreadableFiles _unreadableFilesIn(String root, InitPlan plan) {
    final unreadable = UnreadableFiles();
    final mainActivity = AppIdUtils.findMainActivity(root);
    final patchesInfoPlist = File(
      p.join(root, 'ios', 'Runner', 'Info.plist'),
    ).existsSync();
    for (final file in [
      for (final relative in [
        'pubspec.yaml',
        'analysis_options.yaml',
        '.gitignore',
        'README.md',
        'lib/main.dart',
        'test/widget_test.dart',
        'android/app/build.gradle.kts',
        'android/app/src/main/AndroidManifest.xml',
        'ios/Podfile',
        'ios/Runner/AppDelegate.swift',
        'ios/Runner/Info.plist',
        if (plan.hasGoogleSignIn && patchesInfoPlist)
          'ios/Runner/GoogleService-Info.plist',
      ])
        File(p.joinAll([root, ...p.posix.split(relative)])),
      ?mainActivity,
    ]) {
      if (file.existsSync()) unreadable.read(file);
    }
    final context = ScaffoldContext.detect(root, read: unreadable.read);
    context.androidApplicationId;
    context.flavorsWithEnvTask;
    if (plan.has(InitOptions.deepLinks) ||
        plan.has(InitOptions.storeScreenshots)) {
      context.iosBundleId;
    }
    return unreadable;
  }
}
