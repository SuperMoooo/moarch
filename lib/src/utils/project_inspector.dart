import 'dart:io';

import 'package:path/path.dart' as p;

import '../templates/core/zero_tap_templates.dart';
import '../templates/misc/deep_links_templates.dart';
import '../templates/misc/dev_templates.dart';
import '../templates/misc/project_docs_templates.dart';
import '../templates/misc/skills_templates.dart';
import 'api_constants_utils.dart';
import 'app_id_utils.dart';
import 'file_utils.dart';
import 'flavorizr_config.dart';
import 'gradle_utils.dart';
import 'package_versions.dart';
import 'injector_utils.dart';
import 'kotlin_utils.dart';
import 'platform_requirements.dart';
import 'plist_utils.dart';
import 'project_file.dart';
import 'project_manifest.dart';
import 'router_utils.dart';
import 'pubspec_utils.dart';
import 'scaffold_catalog.dart';
import 'state_management.dart';
import 'support_window.dart';
import 'widget_catalog.dart';
import '../version.dart';

/// How much a [Diagnostic] matters.
enum DiagnosticSeverity {
  /// The project is broken or will not build as generated.
  error,

  /// Works, but something is inconsistent or half-configured.
  warning,

  /// Informational — nothing is wrong.
  info,
}

/// Applies a fix for a [Diagnostic], returning a description of what it did.
typedef DiagnosticFix = Future<String> Function();

/// One finding from [ProjectInspector.inspect].
class Diagnostic {
  /// Creates a diagnostic.
  const Diagnostic({
    required this.severity,
    required this.message,
    this.hint,
    this.fix,
  });

  /// An error-level finding.
  const Diagnostic.error(this.message, {this.hint, this.fix})
    : severity = DiagnosticSeverity.error;

  /// A warning-level finding.
  const Diagnostic.warning(this.message, {this.hint, this.fix})
    : severity = DiagnosticSeverity.warning;

  /// An informational finding. Nothing is wrong, so `doctor` prints it and
  /// still exits 0.
  const Diagnostic.info(this.message, {this.hint, this.fix})
    : severity = DiagnosticSeverity.info;

  /// How much this finding matters.
  final DiagnosticSeverity severity;

  /// One-line description of what is wrong.
  final String message;

  /// What the user should do about it, when there is no automatic fix.
  final String? hint;

  /// Applies the fix, or null when this needs a human decision.
  final DiagnosticFix? fix;

  /// This finding, left for the developer to resolve.
  Diagnostic withoutFix() =>
      Diagnostic(severity: severity, message: message, hint: hint);

  /// Whether `doctor --fix` can resolve this without asking.
  bool get isFixable => fix != null;
}

/// Inspects a project previously scaffolded by moarch: `doctor` reports and
/// fixes the findings, `update` reuses the widget detection.
abstract final class ProjectInspector {
  /// Every check, in reporting order.
  ///
  /// Structural checks come first because a missing `lib/core/` makes the
  /// widget and dependency findings below it noise rather than signal.
  static Future<List<Diagnostic>> inspect(String projectRoot) async {
    final root = p.absolute(projectRoot);
    final libPath = p.join(root, 'lib');
    final pubspecFile = File(p.join(root, 'pubspec.yaml'));
    final tooOldVersion = SupportWindow.tooOldVersionOf(root);
    final unreadable = UnreadableFiles();

    List<Diagnostic> check(
      List<Diagnostic> Function(ReadProjectFile read) findingsOf,
    ) {
      final ofThisCheck = UnreadableFiles();
      final findings = findingsOf(ofThisCheck.read);
      unreadable.addAll(ofThisCheck);
      return ofThisCheck.isEmpty ? findings : const [];
    }

    List<Diagnostic> checkPubspec(
      List<Diagnostic> Function(String pubspec, ReadProjectFile read)
      findingsOf,
    ) => check(
      (read) => pubspecFile.existsSync()
          ? findingsOf(read(pubspecFile), read)
          : const [],
    );

    final findings = [
      if (tooOldVersion != null)
        Diagnostic.info(
          'Scaffolded by moarch $tooOldVersion; this one looks after projects '
          'from $supportedSince on, so only the general checks ran',
          hint: SupportWindow.adviceFor(tooOldVersion),
        ),
      ..._structure(root, libPath),
      ...check((read) => _fvm(root, read)),
      ...checkPubspec((pubspec, read) => _dependencies(libPath, pubspec, read)),
      ...checkPubspec(
        (pubspec, _) => _firebasePackages(root, libPath, pubspec),
      ),
      ...checkPubspec(
        (pubspec, read) => _firebaseSetup(root, libPath, pubspec, read),
      ),
      ...checkPubspec((pubspec, _) => _localization(libPath, pubspec)),
      ...checkPubspec((pubspec, read) => _l10nHeader(root, pubspec, read)),
      ..._codegen(libPath),
      ...checkPubspec(
        (pubspec, read) => _databaseEncryption(
          root,
          pubspec,
          ScaffoldContext.detect(root, read: read),
        ),
      ),
      ...check((read) => _endpoints(libPath, read)),
      ...check(
        (read) =>
            _platforms(root, ScaffoldContext.detect(root, read: read), read),
      ),
      ...checkPubspec((pubspec, read) => _compileSdk(root, pubspec, read)),
      ...check((read) => _placeholderAppId(root, read)),
      ...check((read) => _flavorTargets(root, read)),
      if (tooOldVersion == null) ...[
        ...check(
          (read) => _newSkills(root, ScaffoldContext.detect(root, read: read)),
        ),
        ...check(
          (read) => _newGuides(root, ScaffoldContext.detect(root, read: read)),
        ),
        ...check(
          (read) =>
              _releaseFiles(root, ScaffoldContext.detect(root, read: read)),
        ),
        ...check(
          (read) => _zeroTapSignIn(
            root,
            ScaffoldContext.detect(root, read: read),
            read,
          ),
        ),
        ...check(
          (read) => _widgets(
            root,
            libPath,
            pubspecFile.existsSync() ? read(pubspecFile) : null,
          ),
        ),
      ],
    ];

    final canFix = !unreadable.contains(pubspecFile.path);
    return [
      for (final file in unreadable.all) unreadableFinding(root, file),
      for (final finding in findings) canFix ? finding : finding.withoutFix(),
    ];
  }

  /// The error `doctor` reports for a [file] it could not read.
  static Diagnostic unreadableFinding(String root, UnreadableFile file) =>
      Diagnostic.error(
        '${file.pathIn(root)} ${file.problem}',
        hint: '${file.advice} What needs it was skipped.',
      );

  // ── App id ──────────────────────────────────────────────────────────────────

  /// The app still has the `com.example.<name>` id `flutter create` gave it.
  ///
  /// A note, not a warning: it builds and runs, and a project fresh from
  /// `flutter create` should not fail `doctor` for it. It matters at the first
  /// upload, which Google Play refuses, and every day it stays the id is
  /// written into more places (Firebase, deep-link files, store listings).
  static List<Diagnostic> _placeholderAppId(String root, ReadProjectFile read) {
    final ids = AppIdUtils.detect(root, read: read);
    final placeholder = {
      ...ids.android,
      ...ids.apple,
    }.where((id) => id == 'com.example' || id.startsWith('com.example.'));
    if (placeholder.isEmpty) return const [];
    return [
      Diagnostic.info(
        'the app id is still the placeholder ${placeholder.first}',
        hint:
            'Google Play refuses `com.example` ids. `moarch package-name '
            '<your.app.id>` sets yours on every platform and moves '
            'MainActivity to it.',
      ),
    ];
  }

  // ── Flavors ─────────────────────────────────────────────────────────────────

  /// A `flavorizr.yaml` that never makes the Xcode configurations and schemes,
  /// so `--flavor` builds Android and fails on iOS.
  static List<Diagnostic> _flavorTargets(String root, ReadProjectFile read) {
    final config = File(p.join(root, FlavorizrConfig.path));
    if (!config.existsSync() ||
        !Directory(p.join(root, 'ios')).existsSync() ||
        !FlavorizrConfig.lacksIosTargets(read(config))) {
      return const [];
    }
    return [
      Diagnostic.warning(
        'flavorizr.yaml leaves out the iOS build configurations and schemes, '
        'so `flutter run --flavor` fails on iOS',
        hint:
            'Add them with `moarch doctor --fix`, then run '
            '`fvm dart run flutter_flavorizr`.',
        fix: () async {
          final source = await config.readAsString();
          await config.writeAsString(FlavorizrConfig.addIosTargets(source));
          return 'added ios:buildTargets and ios:schema to flavorizr.yaml — '
              'now run `fvm dart run flutter_flavorizr`';
        },
      ),
    ];
  }

  // ── Android compileSdk ──────────────────────────────────────────────────────

  /// The lowest major of [package] in [pubspec], or null when absent or
  /// unversioned.
  static int? _majorOf(String pubspec, String package) {
    final match = RegExp(
      '^\\s+${RegExp.escape(package)}:\\s*[\\^]?(\\d+)',
      multiLine: true,
    ).firstMatch(pubspec);
    return match == null ? null : int.parse(match.group(1)!);
  }

  /// `build.gradle.kts` still compiling against the Flutter default while a
  /// plugin in the pubspec compiles against API 37 — permission_handler from
  /// 13, flutter_local_notifications from 23. Gradle builds, but every run
  /// prints the mismatch, and the plugins' API-37 code paths are compiled
  /// out.
  static List<Diagnostic> _compileSdk(
    String root,
    String pubspec,
    ReadProjectFile read,
  ) {
    final needs =
        (_majorOf(pubspec, 'permission_handler') ?? 0) >= 13 ||
        (_majorOf(pubspec, 'flutter_local_notifications') ?? 0) >= 23;
    if (!needs) return const [];
    final gradle = File(p.join(root, 'android', 'app', 'build.gradle.kts'));
    if (!gradle.existsSync()) return const [];
    final source = read(gradle);
    final patched = GradleUtils.ensureCompileSdk(source);
    if (patched == source) return const [];

    return [
      Diagnostic.warning(
        'android/app/build.gradle.kts compiles against the Flutter default '
        'SDK, below the ${GradleUtils.requiredCompileSdk} permission_handler '
        'and flutter_local_notifications need',
        hint:
            'Set `compileSdk = maxOf(flutter.compileSdkVersion, '
            '${GradleUtils.requiredCompileSdk})` — `moarch doctor --fix` does.',
        fix: () async {
          await gradle.writeAsString(patched);
          return 'floored compileSdk at ${GradleUtils.requiredCompileSdk} in '
              'android/app/build.gradle.kts';
        },
      ),
    ];
  }

  // ── Database ────────────────────────────────────────────────────────────────

  /// An encrypted database whose pubspec does not select the cipher build.
  ///
  /// Plain SQLite ignores `PRAGMA key`, so the app would write the "encrypted"
  /// database in the clear; only a debug build's assert notices.
  static List<Diagnostic> _databaseEncryption(
    String root,
    String pubspec,
    ScaffoldContext context,
  ) {
    if (!context.hasEncryptedDatabase) return const [];
    final source = PubspecUtils.hookUserDefine(pubspec, 'sqlite3', 'source');
    if (source == 'sqlite3mc') return const [];

    return [
      Diagnostic.error(
        source == null
            ? 'The database is meant to be encrypted, but pubspec.yaml does '
                  'not select the cipher build of SQLite'
            : 'The database key is for SQLite3MultipleCiphers, but pubspec.yaml '
                  'selects sqlite3 source "$source"',
        hint:
            'Add hooks: user_defines: sqlite3: source: sqlite3mc to '
            'pubspec.yaml, then rebuild the app.',
        fix: source != null
            ? null
            : () async {
                await PubspecUtils.ensureHookUserDefine(
                  root,
                  package: 'sqlite3',
                  key: 'source',
                  value: 'sqlite3mc',
                );
                return 'set hooks.user_defines.sqlite3.source: sqlite3mc';
              },
      ),
    ];
  }

  // ── Endpoints ───────────────────────────────────────────────────────────────

  /// `api_constants.dart` without the anchor `create feature` inserts
  /// endpoints above (someone removed it). Nothing is
  /// broken — new features call their path inline — so it is a note.
  static List<Diagnostic> _endpoints(String libPath, ReadProjectFile read) {
    final file = File(ApiConstantsUtils.fileFor(libPath));
    if (!file.existsSync() || read(file).contains(ApiConstantsUtils.anchor)) {
      return const [];
    }
    return const [
      Diagnostic.info(
        'api_constants.dart has no `${ApiConstantsUtils.anchor}` line, so '
        '`create feature` cannot add endpoints',
        hint:
            'Run `moarch update api-constants` if you never edited it; '
            'otherwise add `// moarch:endpoints` as the last line inside '
            'ApiConstants.',
      ),
    ];
  }

  // ── Platform declarations ───────────────────────────────────────────────────

  /// Services whose permissions, receivers or usage descriptions are missing
  /// from `AndroidManifest.xml` or `Info.plist` — one was removed, or the
  /// service was added by hand. Nothing fails
  /// to build; the calls fail at runtime instead.
  static List<Diagnostic> _platforms(
    String root,
    ScaffoldContext context,
    ReadProjectFile read,
  ) {
    final requirements = PlatformRequirement.forProject(context);
    if (requirements.isEmpty) return const [];

    final manifest = File(
      p.join(root, 'android', 'app', 'src', 'main', 'AndroidManifest.xml'),
    );
    final plist = File(p.join(root, 'ios', 'Runner', 'Info.plist'));
    final manifestSource = manifest.existsSync() ? read(manifest) : null;
    final plistSource = plist.existsSync() ? read(plist) : null;

    final missing = [
      for (final requirement in requirements)
        if ((manifestSource != null &&
                !requirement.isDeclaredIn(manifestSource)) ||
            (plistSource != null && !requirement.isDescribedIn(plistSource)))
          requirement,
    ];
    if (missing.isEmpty) return const [];

    final services = missing.map((r) => r.service).join(', ');
    return [
      Diagnostic.warning(
        '$services ${missing.length == 1 ? 'is' : 'are'} missing platform '
        'declarations, so ${missing.length == 1 ? 'its' : 'their'} calls fail '
        'at runtime',
        hint:
            'Add the permissions and receivers to AndroidManifest.xml and the '
            'usage descriptions to Info.plist with `moarch doctor --fix`.',
        fix: () async {
          final patched = <String>[];
          // Both files are read again: another fix of the same run may have
          // written to them since `inspect` read them, and writing the old
          // text back would undo it.
          if (manifestSource != null) {
            final current = await manifest.readAsString();
            var out = current;
            for (final requirement in missing) {
              out = requirement.patchManifest(out);
            }
            if (out != current) {
              await manifest.writeAsString(out);
              patched.add('AndroidManifest.xml');
            }
          }
          if (plistSource != null) {
            final current = await plist.readAsString();
            var out = current;
            for (final requirement in missing) {
              out = requirement.patchPlist(out);
            }
            if (out != current) {
              await plist.writeAsString(out);
              patched.add('Info.plist');
            }
          }
          return patched.isEmpty
              ? 'nothing written'
              : 'declared what $services need in ${patched.join(' and ')}';
        },
      ),
    ];
  }

  // ── New features ────────────────────────────────────────────────────────────

  /// A project that has the skills, but not the ones added since it was
  /// scaffolded.
  ///
  /// `update` never adds a file, while a refreshed `AGENTS.md` lists every
  /// skill — so without this its table would link to files that are not
  /// there. The manifest's version cannot gate it, since every `create` and
  /// `update` restamps that; its file records can: a skill it has a hash for
  /// was generated here once and deleted since, which is a choice to respect.
  static List<Diagnostic> _newSkills(String root, ScaffoldContext context) {
    if (!context.hasAgentSkills) return const [];
    final manifest = ProjectManifest.load(root);
    final missing = [
      // The API skill only where there is an API client to work with.
      for (final skill in SkillsTemplates.forProject(
        withApiClient: context.hasApiClient,
      ))
        if (!File(
              p.joinAll([root, ...p.posix.split(skill.agentsPath)]),
            ).existsSync() &&
            manifest?.files[skill.agentsPath] == null)
          skill,
    ];
    if (missing.isEmpty) return const [];

    return [
      Diagnostic.info(
        'Agent skills added since this project was scaffolded: '
        '${missing.map((skill) => skill.name).join(', ')}',
        hint:
            'Generate them with `moarch doctor --fix`, then '
            '`moarch update agents` to list them in AGENTS.md.',
        fix: () async {
          final result = await _generate(root, [
            for (final skill in missing) ...[
              'skill-${skill.slug}',
              'claude-skill-${skill.slug}',
            ],
          ], 'the files already exist');
          return '$result — run `moarch update agents` to list them in '
              'AGENTS.md';
        },
      ),
    ];
  }

  /// A project without the topic guides in `docs/` that apply to it, because
  /// they were added since it was scaffolded.
  ///
  /// Gated like [_newSkills]: a guide the manifest has a record of was
  /// generated here and deleted since, and stays deleted. Only projects that
  /// have a README moarch wrote are offered them, since the README's guides
  /// table is what links them.
  static List<Diagnostic> _newGuides(String root, ScaffoldContext context) {
    final manifest = ProjectManifest.load(root);
    if (manifest?.files['README.md'] == null) return const [];
    final options = context.docsOptions;
    final missing = [
      for (final doc in ProjectDocsTemplates.written)
        if (doc.applies(options) &&
            !context.hasFile(doc.path) &&
            manifest?.files[doc.path] == null)
          doc,
    ];
    if (missing.isEmpty) return const [];

    return [
      Diagnostic.info(
        'Guides in docs/ this project does not have yet: '
        '${missing.map((doc) => doc.file).join(', ')}',
        hint:
            'Generate them with `moarch doctor --fix`, then '
            '`moarch update readme` to link them.',
        fix: () async {
          final result = await _generate(root, [
            for (final doc in missing) doc.slug,
          ], 'the files already exist');
          return '$result — run `moarch update readme` to link them';
        },
      ),
    ];
  }

  /// The release that added the Android build workflow, `AppInfo` and the
  /// analytics consent.
  static const _releaseFilesSince = '12.3.0';

  /// What a project from before [_releaseFilesSince] lacks for a release, one
  /// offer per feature. A file the manifest has a record of was deleted here,
  /// which is a choice to respect.
  static List<Diagnostic> _releaseFiles(String root, ScaffoldContext context) {
    if (!SupportWindow.predates(root, _releaseFilesSince)) return const [];
    final manifest = ProjectManifest.load(root);
    final hasAppInfo = context.hasAppInfo;

    Diagnostic? offer({
      required String lack,
      required List<String> specs,
      required String update,
      List<String> packages = const [],
    }) {
      final declined = specs.any((name) {
        final path = ScaffoldCatalog.byName(name)!.pathIn(context);
        return manifest?.files[path] != null && !context.hasFile(path);
      });
      if (declined) return null;
      return Diagnostic.info(
        lack,
        hint: 'Add it with `moarch doctor --fix`, then run `$update`.',
        fix: () async {
          final generated = await _generate(
            root,
            specs,
            'the files already exist',
          );
          if (packages.isNotEmpty) {
            await PubspecUtils.ensureDependencies(
              root,
              dependencies: [
                for (final package in packages) PackageVersions.entry(package),
              ],
            );
          }
          return '$generated — now run `$update`, which leaves a file you '
              'edited alone';
        },
      );
    }

    return [
      if (context.hasWorkflows &&
          !context.hasAndroidWorkflow &&
          context.hasFile('android/app/build.gradle.kts'))
        ?offer(
          lack:
              'No workflow builds the Android app bundle or sends it to Google '
              'Play',
          specs: const ['workflow-android'],
          update: 'moarch update release-doc workflow-doc',
        ),
      if (!hasAppInfo)
        ?offer(
          lack:
              'No AppInfo: the support email, the privacy and terms addresses '
              'and the store ids in one file',
          specs: const ['app-info'],
          update: 'moarch update di-core services-doc agents',
        ),
      if (context.hasAnalytics && !context.hasAnalyticsConsent)
        ?offer(
          lack:
              'Analytics are collected without asking the user, which the '
              'GDPR requires in the EU',
          specs: [
            if (!hasAppInfo) 'app-info',
            if (!context.hasPreferences) 'preferences',
            'analytics-consent',
            'analytics-consent-gate',
          ],
          packages: const ['shared_preferences', 'url_launcher'],
          update:
              'moarch update analytics-service di-core main services-doc && '
              'moarch doctor --fix',
        ),
    ];
  }

  /// The release that added zero-tap sign-in to the REST auth feature.
  static const _zeroTapSince = '12.2.0';

  static const _zeroTapSpecs = [
    'restore-key-store',
    'restore-key-datasource',
    'session-restorer',
    'restore-key-channel',
  ];

  static const _zeroTapUpdate =
      '`moarch update api-constants`, then '
      '`moarch update auth auth-doc di-core di-data dio-client`';

  /// Zero-tap sign-in: offered to a REST auth feature from before it existed,
  /// and checked where it was generated, since a half of it that is missing
  /// only logs a warning at runtime.
  ///
  /// A project scaffolded since then was asked by `init`, so leaving it out
  /// was a choice.
  static List<Diagnostic> _zeroTapSignIn(
    String root,
    ScaffoldContext context,
    ReadProjectFile read,
  ) {
    if (!context.hasRestAuthFeature || !context.hasDio) return const [];
    if (!context.hasZeroTapSignIn) return _zeroTapOffer(root, context);

    final missing = _zeroTapNativeGaps(root, context, read);
    final repository = File(
      context.resolve(
        'lib/features/auth/data/repositories/auth_repository.dart',
      ),
    );
    return [
      if (missing.isNotEmpty)
        Diagnostic.warning(
          'Zero-tap sign-in is missing its Android side: ${missing.join(', ')}',
          hint:
              'Add it with `moarch doctor --fix`; docs/AUTH.md has the parts.',
          fix: () => _addZeroTapNative(root),
        ),
      if (repository.existsSync() &&
          !read(repository).contains('SessionRestorer'))
        const Diagnostic.warning(
          'auth_repository.dart never uses SessionRestorer, so no session is '
          'restored on a new phone',
          hint:
              'Run $_zeroTapUpdate. It leaves a file you edited alone: add the '
              'lines docs/AUTH.md lists under "Adding it to an auth feature '
              'you have edited".',
        ),
    ];
  }

  static List<Diagnostic> _zeroTapOffer(String root, ScaffoldContext context) {
    final manifest = ProjectManifest.load(root);
    final declined = _zeroTapSpecs.any(
      (name) =>
          manifest?.files[ScaffoldCatalog.byName(name)!.pathIn(context)] !=
          null,
    );
    if (declined ||
        !SupportWindow.predates(root, _zeroTapSince) ||
        !context.hasFile('android/app/build.gradle.kts')) {
      return const [];
    }
    return [
      Diagnostic.info(
        'The auth feature does not restore the session on a new Android phone, '
        'which Google Play requires from April 2027 (except of permanently '
        'private apps)',
        hint:
            'Add zero-tap sign-in with `moarch doctor --fix`, then run '
            '$_zeroTapUpdate. Your backend needs four endpoints, which '
            'docs/AUTH.md then describes.',
        fix: () async {
          final generated = await _generate(
            root,
            _zeroTapSpecs,
            'the files already exist',
          );
          final native = await _addZeroTapNative(root);
          return '$generated; $native — now run $_zeroTapUpdate, which leaves '
              'a file you edited alone (docs/AUTH.md lists the lines for it)';
        },
      ),
    ];
  }

  static File _appGradle(String root) =>
      File(p.join(root, 'android', 'app', 'build.gradle.kts'));

  /// What [root] lacks for the Kotlin side to run, of the parts it has files
  /// for.
  static List<String> _zeroTapNativeGaps(
    String root,
    ScaffoldContext context,
    ReadProjectFile read,
  ) {
    final gradle = _appGradle(root);
    if (!gradle.existsSync()) return const [];
    final mainActivity = AppIdUtils.findMainActivity(root);
    return [
      if (!context.hasFile(ZeroTapTemplates.channelPath))
        'RestoreKeyChannel.kt',
      if (!GradleUtils.hasCredentials(read(gradle)))
        'androidx.credentials in build.gradle.kts',
      if (mainActivity != null &&
          !KotlinUtils.registersRestoreKeyChannel(read(mainActivity)))
        'its registration in MainActivity',
    ];
  }

  /// Writes the Kotlin side of zero-tap sign-in, and says what is left when
  /// `MainActivity` is not in a shape moarch can edit.
  static Future<String> _addZeroTapNative(String root) async {
    await _generate(root, const ['restore-key-channel'], 'it already exists');

    final gradle = _appGradle(root);
    final gradleSource = await gradle.readAsString();
    final patchedGradle = GradleUtils.ensureCredentials(gradleSource);
    if (patchedGradle != gradleSource) {
      await gradle.writeAsString(patchedGradle);
    }

    final mainActivity = AppIdUtils.findMainActivity(root);
    if (mainActivity != null) {
      final source = await mainActivity.readAsString();
      final patched = KotlinUtils.ensureRestoreKeyChannel(source);
      if (patched != source) await mainActivity.writeAsString(patched);
      if (KotlinUtils.registersRestoreKeyChannel(patched)) {
        return 'set up its Android side';
      }
    }
    return 'added its Android side, but you have to call '
        '`RestoreKeyChannel.register(flutterEngine, applicationContext)` in '
        "MainActivity's configureFlutterEngine yourself";
  }

  /// Writes the catalog entries [names] into [root] and records them in the
  /// manifest. Never clobbers: a file the team wrote is left alone. Throws an
  /// [UnreadableFilesException] before writing when a template needs a file
  /// that cannot be read.
  static Future<String> _generate(
    String root,
    List<String> names,
    String whenNothing,
  ) async {
    final unreadable = UnreadableFiles();
    final context = ScaffoldContext.detect(root, read: unreadable.read);
    final sources = {
      for (final spec in names.map((name) => ScaffoldCatalog.byName(name)!))
        spec.pathIn(context): spec.template(context),
    };
    if (unreadable.isNotEmpty) throw UnreadableFilesException(unreadable);

    final written = <String>[];
    final updated = ProjectManifest.loadOrCreate(root);
    for (final MapEntry(key: relative, value: content) in sources.entries) {
      final path = context.resolve(relative);
      if (await FileUtils.writeFile(path, content)) {
        updated.record(root, path, content);
        written.add(relative);
      }
    }
    if (written.isNotEmpty) await updated.save(root);
    if (written.isEmpty) return 'nothing written — $whenNothing';
    return written.length > 4
        ? 'generated ${written.length} files'
        : 'generated ${written.join(', ')}';
  }

  // ── Structure ───────────────────────────────────────────────────────────────

  static List<Diagnostic> _structure(String root, String libPath) {
    final expected = <String, bool>{
      'lib/core/': Directory(p.join(libPath, 'core')).existsSync(),
      'lib/config/': Directory(p.join(libPath, 'config')).existsSync(),
      'lib/shared/': Directory(p.join(libPath, 'shared')).existsSync(),
      'lib/main.dart': File(p.join(libPath, 'main.dart')).existsSync(),
      'pubspec.yaml': File(p.join(root, 'pubspec.yaml')).existsSync(),
      '.env': File(p.join(root, '.env')).existsSync(),
      '.fvmrc': File(p.join(root, '.fvmrc')).existsSync(),
    };

    // `.env` is gitignored on purpose, so every fresh clone lacks it; the
    // committed `.env.example` is what to copy, not `init`.
    final example = File(p.join(root, '.env.example'));
    return [
      for (final entry in expected.entries)
        if (!entry.value)
          entry.key == '.env'
              ? Diagnostic.error(
                  '.env is missing',
                  hint: example.existsSync()
                      ? 'Copy .env.example to .env and fill it in — '
                            '`moarch doctor --fix` copies it.'
                      : 'Create it with the keys lib/config/env/app_env.dart '
                            'reads (at least BASE_URL=).',
                  fix: example.existsSync()
                      ? () async {
                          await File(
                            p.join(root, '.env'),
                          ).writeAsBytes(_bytesToCopy(example));
                          return 'copied .env.example to .env — fill in the '
                              'values, then run build_runner';
                        }
                      : null,
                )
              : Diagnostic.error(
                  '${entry.key} is missing',
                  hint: 'Run `moarch init` to scaffold it.',
                ),
    ];
  }

  /// The bytes of [file], or an [UnreadableFilesException] when it cannot be
  /// opened. A copy keeps whatever encoding the file has.
  static List<int> _bytesToCopy(File file) {
    try {
      return file.readAsBytesSync();
    } on FileSystemException catch (error) {
      throw UnreadableFilesException(UnreadableFiles()..add(file.path, error));
    }
  }

  // ── FVM ─────────────────────────────────────────────────────────────────────

  /// Matches the `dart.flutterSdkPath` entry in `.vscode/settings.json`.
  ///
  /// Parsed by hand rather than with `jsonDecode`: the generated file is JSONC
  /// — the comments explaining the setting would make decoding throw.
  static final RegExp _sdkPathPattern = RegExp(
    r'"dart\.flutterSdkPath"\s*:\s*"([^"]*)"',
  );

  /// The editor half of the FVM pin.
  ///
  /// A `dart.flutterSdkPath` that points nowhere is the worst case here and
  /// the reason these checks exist: the Dart extension does not error on it,
  /// it silently falls back to the first Flutter on PATH. Debug runs, hot
  /// reload and the analyzer then all use the SDK `.fvmrc` exists to avoid,
  /// and the only symptom is analyzer output that disagrees with
  /// `fvm flutter analyze`.
  static List<Diagnostic> _fvm(String root, ReadProjectFile read) {
    // Not an fvm project — `_structure` already reports the missing .fvmrc.
    if (!File(p.join(root, '.fvmrc')).existsSync()) return const [];

    final findings = <Diagnostic>[];
    final settingsFile = File(p.join(root, '.vscode', 'settings.json'));
    if (!settingsFile.existsSync()) {
      return [
        const Diagnostic.warning(
          '.vscode/settings.json is missing, so the editor ignores .fvmrc',
          hint:
              'Run `moarch init` to scaffold it, or set '
              '"dart.flutterSdkPath": ".fvm/flutter_sdk" yourself.',
        ),
      ];
    }

    final settings = read(settingsFile);
    final configured = _sdkPathPattern.firstMatch(settings)?.group(1);
    if (configured == null) {
      return [
        const Diagnostic.warning(
          '.vscode/settings.json has no dart.flutterSdkPath, so the editor '
          'runs whatever Flutter is on PATH',
          hint:
              'Add "dart.flutterSdkPath": ".fvm/flutter_sdk" — without it '
              'the .fvmrc pin only applies to `fvm flutter` on the CLI.',
        ),
      ];
    }

    // `fvm use` rewrites the setting to the resolved version — .fvm/versions/
    // <version> — which pins the editor a second time, in a second place, and
    // silently stops tracking .fvmrc the next time the pin changes.
    if (configured.contains('.fvm/versions/')) {
      findings.add(
        Diagnostic.warning(
          'dart.flutterSdkPath is "$configured", a versioned path that stops '
          'following .fvmrc',
          hint:
              'Point it at ".fvm/flutter_sdk" instead — that symlink '
              'follows the pin, so switching SDKs needs no editor change.',
          fix: () async {
            await settingsFile.writeAsString(
              settings.replaceFirst(
                _sdkPathPattern,
                '"dart.flutterSdkPath": ".fvm/flutter_sdk"',
              ),
            );
            return 'pointed dart.flutterSdkPath back at .fvm/flutter_sdk '
                '(reload the VS Code window)';
          },
        ),
      );
    }

    // Only a project-relative path is ours to check — an absolute one is a
    // deliberate override of the pin.
    if (p.isAbsolute(configured)) return findings;

    final sdkPath = p.join(root, p.normalize(configured));
    final linked =
        FileSystemEntity.typeSync(sdkPath, followLinks: false) !=
        FileSystemEntityType.notFound;
    if (!linked) {
      findings.add(
        Diagnostic.error(
          'dart.flutterSdkPath points at $configured, which does not exist — '
          'the editor is silently using the Flutter on your PATH',
          hint:
              'Run `fvm use` in the project root to create it, then reload '
              'the VS Code window. `.fvm/` is gitignored, so every fresh '
              'clone needs this once.',
        ),
      );
    } else if (!Directory(sdkPath).existsSync()) {
      // The symlink survived but its target did not — usually the pinned
      // version was removed from the fvm cache.
      findings.add(
        Diagnostic.error(
          '$configured is a dangling link — the pinned SDK is not installed',
          hint:
              'Run `fvm install` to restore the version .fvmrc pins, then '
              'reload the VS Code window.',
        ),
      );
    }

    return findings;
  }

  // ── The locator ──────────────────────────────────────────────

  /// Checks `lib/config/di/`, in whichever of the two shapes the project has.
  ///
  /// A project with no locator has nothing to resolve a dependency from, and
  /// the failure is a runtime "Object/factory with type X is not registered".
  /// One with a locator but no anchor is worse: `create feature` writes the
  /// feature and silently wires up none of it.
  static List<Diagnostic> _locator(
    String libPath,
    StateManagement stateManagement,
    ReadProjectFile read,
  ) {
    final findings = <Diagnostic>[];
    final injector = File(InjectorUtils.fileFor(libPath));

    if (!injector.existsSync()) {
      return [
        Diagnostic.error(
          'lib/config/di/injector.dart is missing',
          hint:
              'The generated '
              '${stateManagement.isBloc ? 'pages resolve their blocs' : 'notifiers resolve their repositories'} '
              'with `getIt<...>()`. Run `moarch update injector`, or write '
              'it by hand.',
        ),
      ];
    }

    // Each module `injector.dart` calls has to be there, and the two `create`
    // writes into have to keep their anchor.
    const modules = {
      'external_module.dart': 'registerExternals()',
      'core_module.dart': 'registerCoreServices()',
      'data_module.dart': 'registerDataLayer()',
    };
    for (final entry in modules.entries) {
      if (!File(p.join(libPath, 'config', 'di', entry.key)).existsSync()) {
        findings.add(
          Diagnostic.error(
            'lib/config/di/${entry.key} is missing',
            hint:
                'setupInjector() calls ${entry.value} from it, so the '
                'project does not compile without it. Run '
                '`moarch update injector` to see the current shape, or write '
                'the file by hand.',
          ),
        );
      }
    }
    if (stateManagement.isBloc &&
        !File(InjectorUtils.presentationFileFor(libPath)).existsSync()) {
      findings.add(
        const Diagnostic.error(
          'lib/config/di/presentation_module.dart is missing',
          hint:
              'On bloc the state holders are registered like any other '
              'dependency, and setupInjector() calls registerBlocs() from '
              'this file.',
        ),
      );
    }

    // The anchors. One per file `create` writes into, and each is the only
    // thing telling it where to write.
    final anchored = <String, String>{
      InjectorUtils.dataPath: InjectorUtils.dataFileFor(libPath),
      if (stateManagement.isBloc)
        InjectorUtils.presentationPath: InjectorUtils.presentationFileFor(
          libPath,
        ),
    };
    for (final entry in anchored.entries) {
      final file = File(entry.value);
      if (!file.existsSync()) continue;
      if (read(file).contains(InjectorUtils.anchor)) continue;
      findings.add(
        Diagnostic.warning(
          '${entry.key} has no `${InjectorUtils.anchor}` comment',
          hint:
              'That line is where `moarch create feature` inserts new '
              'registrations. Without it a generated feature is written but '
              'never wired up. Put it back anywhere inside the registrar '
              'function.',
        ),
      );
    }

    return findings;
  }

  // ── Dependencies ────────────────────────────────────────────────────────────

  static List<Diagnostic> _dependencies(
    String libPath,
    String pubspec,
    ReadProjectFile read,
  ) {
    final stateManagement = StateManagement.fromPubspec(pubspec);

    final findings = <Diagnostic>[
      // Both stacks: get_it is the DI in either. What follows the stack is
      // only the state-management package beside it.
      if (!pubspec.contains('get_it:'))
        const Diagnostic.error(
          'get_it is missing from pubspec.yaml',
          hint:
              'config/di/injector.dart registers every dependency in it, '
              'and the generated code resolves them through it.',
        ),
      if (!stateManagement.isBloc && !pubspec.contains('flutter_riverpod:'))
        const Diagnostic.error(
          'flutter_riverpod is missing from pubspec.yaml',
          hint: 'The generated notifiers and providers need it.',
        ),
      if (!pubspec.contains('envied:'))
        const Diagnostic.error(
          'envied is missing from pubspec.yaml',
          hint: 'config/env/app_env.dart is generated from .env by envied.',
        ),
    ];

    findings.addAll(_locator(libPath, stateManagement, read));

    // go_router and config/router/ are generated together — one without the
    // other means an edit went half-applied.
    final hasRouterDep = pubspec.contains('go_router:');
    final hasRouterFiles = File(
      p.join(libPath, 'config', 'router', 'app_router.dart'),
    ).existsSync();
    if (hasRouterDep != hasRouterFiles) {
      findings.add(
        Diagnostic.warning(
          hasRouterDep
              ? 'go_router is in pubspec.yaml but config/router/ is missing'
              : 'config/router/ exists but go_router is not in pubspec.yaml',
          hint: hasRouterDep
              ? 'Re-run `moarch init` and select the router option, or drop the dependency.'
              : 'Add `go_router` to pubspec.yaml and run `flutter pub get`.',
        ),
      );
    }

    // The intent filter is written with a placeholder domain, and nothing
    // fails while it is there — links just never open the app.
    final manifest = File(
      p.join(
        p.dirname(libPath),
        'android',
        'app',
        'src',
        'main',
        'AndroidManifest.xml',
      ),
    );
    if (manifest.existsSync() &&
        read(
          manifest,
        ).contains('android:host="${DeepLinksTemplates.placeholderHost}"')) {
      findings.add(
        const Diagnostic.info(
          'AndroidManifest.xml still links ${DeepLinksTemplates.placeholderHost}, '
          'so no deep link opens the app',
          hint:
              'Put your domain in the App Links intent filter, and follow '
              'docs/DEEP_LINKS.md for the rest.',
        ),
      );
    }

    // Without its anchor `create feature` prints the route instead of adding
    // it. Nothing is broken, so it is a note.
    if (hasRouterFiles) {
      final missing =
          [
                RouterUtils.routesFileFor(libPath),
                RouterUtils.routerFileFor(libPath),
              ]
              .where((path) {
                final file = File(path);
                return file.existsSync() &&
                    !read(file).contains(RouterUtils.anchor);
              })
              .map(p.basename)
              .toList();
      if (missing.isNotEmpty) {
        findings.add(
          Diagnostic.info(
            '${missing.join(' and ')} ${missing.length == 1 ? 'has' : 'have'} '
            'no `${RouterUtils.anchor}` line, so `create feature` cannot add '
            'routes',
            hint:
                'Run `moarch update router routes` if you never edited them; '
                'otherwise add `// moarch:routes` inside AppRoutes and at the '
                'end of the routes list.',
          ),
        );
      }
    }

    return findings;
  }

  // ── Firebase ────────────────────────────────────────────────────────────────

  /// Packages the generated Firebase code imports and `pubspec.yaml` lacks.
  static List<Diagnostic> _firebasePackages(
    String root,
    String libPath,
    String pubspec,
  ) {
    if (!_usesFirebase(pubspec)) return const [];

    final findings = <Diagnostic>[];

    // The generated app_exception.dart and safe_firebase_call.dart import
    // firebase_core directly, so a transitive dependency is not enough.
    if (!pubspec.contains('firebase_core:')) {
      findings.add(
        Diagnostic.error(
          'firebase_core is missing from pubspec.yaml',
          hint: 'The generated Firebase error mapping imports it directly.',
          fix: () async {
            await PubspecUtils.ensureDependencies(
              root,
              dependencies: [PackageVersions.entry('firebase_core')],
            );
            return 'added firebase_core to pubspec.yaml (run `flutter pub get`)';
          },
        ),
      );
    }

    if (_usesGoogleSignIn(libPath) && !pubspec.contains('google_sign_in:')) {
      findings.add(
        Diagnostic.error(
          'google_sign_in is missing from pubspec.yaml but the auth feature '
          'signs in with Google',
          hint:
              'Add `${PackageVersions.entry('google_sign_in')}` and run '
              '`flutter pub get`.',
          fix: () async {
            await PubspecUtils.ensureDependencies(
              root,
              dependencies: [PackageVersions.entry('google_sign_in')],
            );
            return 'added google_sign_in to pubspec.yaml (run `flutter pub get`)';
          },
        ),
      );
    }

    return findings;
  }

  static bool _usesFirebase(String pubspec) =>
      pubspec.contains('cloud_firestore:') ||
      pubspec.contains('firebase_auth:');

  /// The Firebase auth feature's datasource is the only generated file that
  /// imports google_sign_in.
  static bool _usesGoogleSignIn(String libPath) {
    final authData = p.join(libPath, 'features', 'auth', 'data');
    return File(
          p.join(authData, 'datasources', 'auth_remote_datasource.dart'),
        ).existsSync() &&
        File(p.join(authData, 'models', 'auth_user_model.dart')).existsSync();
  }

  /// Firebase's packages are there but `main.dart` or a platform is not set up
  /// for them, which only shows at runtime, on the first call.
  static List<Diagnostic> _firebaseSetup(
    String root,
    String libPath,
    String pubspec,
    ReadProjectFile read,
  ) {
    if (!_usesFirebase(pubspec)) return const [];

    final findings = <Diagnostic>[];

    // Nothing Firebase works before initializeApp — reading any provider
    // first throws "No Firebase App '[DEFAULT]' has been created". Not
    // auto-fixed: by this point main.dart is the user's file.
    final mainFile = File(p.join(libPath, 'main.dart'));
    if (mainFile.existsSync() &&
        !read(mainFile).contains('Firebase.initializeApp')) {
      findings.add(
        const Diagnostic.warning(
          'lib/main.dart never calls Firebase.initializeApp()',
          hint:
              'Add `await Firebase.initializeApp();` before runApp — every '
              'Firestore/Auth call throws without it. Run `flutterfire '
              'configure` first and pass DefaultFirebaseOptions.currentPlatform.',
        ),
      );
    }

    // The per-platform config `flutterfire configure` writes. Without them
    // Firebase.initializeApp() fails on that platform at launch.
    final androidConfig = File(
      p.join(root, 'android', 'app', 'google-services.json'),
    );
    final iosConfig = File(
      p.join(root, 'ios', 'Runner', 'GoogleService-Info.plist'),
    );
    // With flavors each one has its own, which `create firebase-apps` writes.
    final flavorizr = File(p.join(root, FlavorizrConfig.path));
    final flavors = flavorizr.existsSync()
        ? FlavorizrConfig.flavors(read(flavorizr))
        : const <FlavorIds>[];
    List<String> missingOf(File shared, String Function(String) pathOf) {
      if (shared.existsSync()) return const [];
      final perFlavor = [for (final flavor in flavors) pathOf(flavor.name)];
      final missing = [
        for (final path in perFlavor)
          if (!File(p.join(root, path)).existsSync()) path,
      ];
      return perFlavor.isEmpty
          ? [p.relative(shared.path, from: root).replaceAll(r'\', '/')]
          : missing;
    }

    final missingConfigs = [
      if (Directory(p.join(root, 'android')).existsSync())
        ...missingOf(
          androidConfig,
          (flavor) => 'android/app/src/$flavor/google-services.json',
        ),
      if (Directory(p.join(root, 'ios')).existsSync())
        ...missingOf(
          iosConfig,
          (flavor) => 'ios/config/$flavor/GoogleService-Info.plist',
        ),
    ];
    if (missingConfigs.isNotEmpty) {
      findings.add(
        Diagnostic.warning(
          '${missingConfigs.join(' and ')} missing',
          hint:
              '${flavors.isEmpty ? 'Run `flutterfire configure`' : 'Run `moarch create firebase-apps <firebase-project-id>`'} '
              'to generate the platform config. '
              'Keep these files out of version control if the project is public.',
        ),
      );
    }

    findings.addAll(
      _googleSignInPlist(root, _usesGoogleSignIn(libPath), iosConfig, read),
    );

    return findings;
  }

  /// Google sign-in on iOS needs `GIDClientID` and the `REVERSED_CLIENT_ID`
  /// URL scheme in `Info.plist` — the plugin never reads
  /// `GoogleService-Info.plist` itself. This replaces the placeholders
  /// `moarch init` writes when it runs before `flutterfire configure`.
  static List<Diagnostic> _googleSignInPlist(
    String root,
    bool usesGoogleSignIn,
    File iosConfig,
    ReadProjectFile read,
  ) {
    if (!usesGoogleSignIn) return const [];

    final infoPlist = File(p.join(root, 'ios', 'Runner', 'Info.plist'));
    if (!infoPlist.existsSync()) return const [];

    final content = read(infoPlist);
    final hasClientId = content.contains('<key>GIDClientID</key>');
    final hasScheme = content.contains('com.googleusercontent.apps.');
    final hasPlaceholder =
        content.contains(PlistUtils.googleClientIdPlaceholder) ||
        content.contains(PlistUtils.googleReversedClientIdPlaceholder);

    if (hasClientId && hasScheme && !hasPlaceholder) return const [];

    // Nothing to copy from yet — say what is missing and leave it.
    if (!iosConfig.existsSync()) {
      return [
        Diagnostic.warning(
          hasPlaceholder
              ? 'ios/Runner/Info.plist still has placeholder Google client ids'
              : 'ios/Runner/Info.plist is missing the Google sign-in keys',
          hint:
              'Run `flutterfire configure` to get GoogleService-Info.plist, '
              'then `moarch doctor --fix` to copy CLIENT_ID and '
              'REVERSED_CLIENT_ID into Info.plist.',
        ),
      ];
    }

    final source = read(iosConfig);
    final clientId = PlistUtils.readString(source, 'CLIENT_ID');
    final reversed = PlistUtils.readString(source, 'REVERSED_CLIENT_ID');
    if (clientId == null || reversed == null) {
      return [
        const Diagnostic.warning(
          'GoogleService-Info.plist has no CLIENT_ID — Google sign-in is not '
          'enabled for this Firebase app',
          hint:
              'Firebase console → Authentication → Sign-in method → Google, '
              'then re-download GoogleService-Info.plist.',
        ),
      ];
    }

    return [
      Diagnostic.error(
        hasPlaceholder
            ? 'ios/Runner/Info.plist still has placeholder Google client ids'
            : 'ios/Runner/Info.plist is missing the Google sign-in keys',
        hint:
            'Copy CLIENT_ID into GIDClientID and REVERSED_CLIENT_ID into '
            'CFBundleURLSchemes.',
        fix: () async {
          // Read again, for the same reason as the other Info.plist fixes.
          var patched = (await infoPlist.readAsString())
              .replaceAll(PlistUtils.googleClientIdPlaceholder, clientId)
              .replaceAll(
                PlistUtils.googleReversedClientIdPlaceholder,
                reversed,
              );
          patched = PlistUtils.ensureEntries(patched, {
            'GIDClientID': clientId,
          });
          patched = PlistUtils.ensureUrlScheme(
            patched,
            reversed,
            comment: 'Google sign-in (REVERSED_CLIENT_ID)',
          );
          await infoPlist.writeAsString(patched);
          return 'wrote the Google client ids into ios/Runner/Info.plist';
        },
      ),
    ];
  }

  // ── Localization ────────────────────────────────────────────────────────────

  /// `moarch init` keeps the two localization approaches mutually exclusive,
  /// but nothing stops a later hand-edit from installing both — at which
  /// point `MaterialApp` has two competing sets of delegates.
  static List<Diagnostic> _localization(String libPath, String pubspec) {
    final hasFlutterL10n = pubspec.contains('flutter_localizations:');
    final hasEasyL10n = pubspec.contains('easy_localization:');

    if (hasFlutterL10n && hasEasyL10n) {
      return [
        const Diagnostic.warning(
          'both flutter_localizations and easy_localization are installed',
          hint:
              'moarch generates one or the other. Pick one and remove the '
              'other from pubspec.yaml — two sets of localization delegates '
              'will fight over MaterialApp.',
        ),
      ];
    }

    // The dependency without its files is a build failure waiting to happen.
    if (hasFlutterL10n &&
        !Directory(p.join(libPath, 'l10n')).existsSync() &&
        !File(p.join(p.dirname(libPath), 'l10n.yaml')).existsSync()) {
      return [
        const Diagnostic.warning(
          'flutter_localizations is installed but lib/l10n/ is missing',
          hint:
              'Run `flutter gen-l10n`, or re-run `moarch init` to scaffold '
              'the .arb files.',
        ),
      ];
    }

    return const [];
  }

  /// A flutter_localizations project pinned to Flutter 3.50 or later whose
  /// `l10n.yaml` has no `header`: gen-l10n writes the delegates 3.50
  /// deprecates into `app_localizations.dart`, and `flutter analyze` fails on
  /// them. A header of the project's own (`header` or `header-file`) is left
  /// alone. Projects still on an older pin are not told: nothing is wrong
  /// there yet.
  static List<Diagnostic> _l10nHeader(
    String root,
    String pubspec,
    ReadProjectFile read,
  ) {
    if (!pubspec.contains('flutter_localizations:')) return const [];
    final l10nYaml = File(p.join(root, 'l10n.yaml'));
    if (!l10nYaml.existsSync()) return const [];
    final source = read(l10nYaml);
    final pin = _flutterPin(root, read);
    if (pin == null || pin[0] < 3 || (pin[0] == 3 && pin[1] < 50)) {
      return const [];
    }
    if (RegExp(r'^header(-file)?\s*:', multiLine: true).hasMatch(source)) {
      return const [];
    }

    return [
      Diagnostic.warning(
        'l10n.yaml has no header, so on Flutter 3.50 the generated '
        "app_localizations.dart fails `flutter analyze` on flutter_localizations' "
        'deprecated delegates',
        hint:
            'Add `header: "// ignore_for_file: deprecated_member_use"` to '
            'l10n.yaml and run `fvm flutter gen-l10n` — `moarch doctor --fix` '
            'adds the line.',
        fix: () async {
          final separator = source.isEmpty || source.endsWith('\n')
              ? '\n'
              : '\n\n';
          await l10nYaml.writeAsString(
            '$source$separator${DevTemplates.l10nHeaderEntry}',
          );
          return 'added a header to l10n.yaml — run `fvm flutter gen-l10n`';
        },
      ),
    ];
  }

  /// The `[major, minor]` of the Flutter version `.fvmrc` pins, or null when
  /// there is no pin or it is a channel rather than a release.
  static List<int>? _flutterPin(String root, ReadProjectFile read) {
    final fvmrc = File(p.join(root, '.fvmrc'));
    if (!fvmrc.existsSync()) return null;
    final match = RegExp(
      r'"flutter"\s*:\s*"(\d+)\.(\d+)\.',
    ).firstMatch(read(fvmrc));
    if (match == null) return null;
    return [int.parse(match.group(1)!), int.parse(match.group(2)!)];
  }

  // ── Code generation ─────────────────────────────────────────────────────────

  /// `config/env/app_env.dart` is a `part` of an envied-generated file. Until
  /// `build_runner` has run, `app_env.g.dart` doesn't exist and the project
  /// does not compile — the single most common first-run failure.
  static List<Diagnostic> _codegen(String libPath) {
    final envDart = File(p.join(libPath, 'config', 'env', 'app_env.dart'));
    final envGenerated = File(
      p.join(libPath, 'config', 'env', 'app_env.g.dart'),
    );

    if (envDart.existsSync() && !envGenerated.existsSync()) {
      return [
        const Diagnostic.error(
          'config/env/app_env.g.dart has not been generated',
          hint:
              'Run: fvm dart run build_runner build --delete-conflicting-outputs',
        ),
      ];
    }
    return const [];
  }

  // ── Widget kit ──────────────────────────────────────────────────────────────

  /// The catalog entries whose file is present under `lib/shared/`.
  static List<WidgetSpec> generatedWidgets(String libPath) => WidgetCatalog.all
      .where((spec) => File(spec.pathIn(libPath)).existsSync())
      .toList();

  /// Two ways the kit drifts out of sync, both of which stop the project
  /// compiling: a widget whose dependency was never generated (broken
  /// import), and a widget whose pub package was never added (unresolved
  /// package import). Both are mechanically fixable from the catalog.
  static List<Diagnostic> _widgets(
    String root,
    String libPath,
    String? pubspec,
  ) {
    final present = generatedWidgets(libPath);
    if (present.isEmpty) return const [];

    final presentNames = {for (final spec in present) spec.name};
    final findings = <Diagnostic>[];
    // The preview screen lists the whole kit as its deps, but a stack's
    // source never imports the other stack's widgets, so those are not
    // missing — and generating them would add a file that cannot compile.
    final stateManagement = pubspec == null
        ? null
        : StateManagement.fromPubspec(pubspec);

    // Missing widget dependencies.
    final missingDeps = <String, Set<String>>{};
    for (final spec in present) {
      for (final dep in spec.deps) {
        final depSpec = WidgetCatalog.byName(dep);
        if (stateManagement != null &&
            depSpec != null &&
            !depSpec.supports(stateManagement)) {
          continue;
        }
        if (!presentNames.contains(dep)) {
          missingDeps.putIfAbsent(dep, () => <String>{}).add(spec.name);
        }
      }
    }

    for (final entry in missingDeps.entries) {
      final dep = WidgetCatalog.byName(entry.key);
      if (dep == null) continue;
      final dependents = entry.value.toList()..sort();
      findings.add(
        Diagnostic.error(
          '${dep.title} is missing but imported by '
          '${dependents.join(', ')}',
          hint: 'Run: moarch create widget ${dep.name}',
          // Does exactly what the hint says, dependencies and pub packages
          // included — generating the widget alone would just surface its own
          // missing dependency on the next run.
          fix: () async {
            final unreadable = UnreadableFiles();
            final sources = {
              for (final spec in WidgetCatalog.resolve([
                dep.name,
              ], stateManagement: stateManagement))
                spec: widgetSource(libPath, spec, read: unreadable.read),
            };
            if (unreadable.isNotEmpty) {
              throw UnreadableFilesException(unreadable);
            }

            final manifest = ProjectManifest.loadOrCreate(root);
            final written = <String>[];
            final packages = <String>{};

            for (final MapEntry(key: spec, value: content) in sources.entries) {
              final path = spec.pathIn(libPath);
              if (await FileUtils.writeFile(path, content)) {
                manifest.record(root, path, content);
                written.add(spec.libFile);
              }
              packages.addAll(spec.packages);
            }

            if (packages.isNotEmpty) {
              await PubspecUtils.ensureDependencies(
                root,
                dependencies: packages.toList(),
              );
            }
            if (written.isNotEmpty) await manifest.save(root);

            return 'generated ${written.join(', ')}';
          },
        ),
      );
    }

    // Missing pub packages for generated widgets.
    if (pubspec != null) {
      final missingPackages = <String, Set<String>>{};
      for (final spec in present) {
        for (final package in spec.packages) {
          final name = package.replaceAll(':', '').trim();
          if (!pubspec.contains('$name:')) {
            missingPackages.putIfAbsent(name, () => <String>{}).add(spec.title);
          }
        }
      }

      for (final entry in missingPackages.entries) {
        final users = entry.value.toList()..sort();
        findings.add(
          Diagnostic.error(
            '${entry.key} is missing from pubspec.yaml but needed by '
            '${users.join(', ')}',
            hint:
                'Add `${entry.key}` to pubspec.yaml and run `flutter pub get`.',
            fix: () async {
              await PubspecUtils.ensureDependencies(
                root,
                dependencies: ['${entry.key}: '],
              );
              return 'added ${entry.key} to pubspec.yaml (run `flutter pub get`)';
            },
          ),
        );
      }
    }

    // Router-dependent widgets need config/router/app_router.dart for the
    // rootNavigatorKey they import.
    final needsRouter = present.where((spec) => spec.needsRouter).toList();
    final hasRouter = File(
      p.join(libPath, 'config', 'router', 'app_router.dart'),
    ).existsSync();
    if (needsRouter.isNotEmpty && !hasRouter) {
      final names = needsRouter.map((spec) => spec.title).toList()..sort();
      findings.add(
        Diagnostic.error(
          '${names.join(', ')} import config/router/app_router.dart, which is missing',
          hint:
              'Generate the GoRouter setup, or point them at your own '
              'navigator key.',
        ),
      );
    }

    return findings;
  }

  /// The current template source for [spec], matching how the generator wrote
  /// it — the options are read back off the project, since that is the only
  /// record still true after the checklist is forgotten.
  ///
  /// [read] opens only the files [spec]'s template needs an option from.
  static String widgetSource(
    String libPath,
    WidgetSpec spec, {
    ReadProjectFile read = readProjectFile,
  }) => WidgetCatalog.sourceFor(
    spec,
    WidgetVariants.detectLazily(libPath, read: read),
  );
}
