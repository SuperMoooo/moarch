import 'dart:io';

import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart' as p;

import '../templates/core/zero_tap_templates.dart';
import '../templates/misc/android_templates.dart';
import '../templates/misc/deep_links_templates.dart';
import '../utils/app_id_utils.dart';
import '../utils/file_utils.dart';
import '../utils/gradle_utils.dart';
import '../utils/kotlin_utils.dart';
import '../utils/manifest_utils.dart';
import '../utils/platform_requirements.dart';
import '../utils/plist_utils.dart';
import '../utils/podfile_utils.dart';
import '../utils/swift_utils.dart';
import 'init_options.dart';
import 'init_plan.dart';

/// Patches the native files `flutter create` wrote with what the selected
/// options need of Android and iOS.
class NativePatcher {
  /// Creates a patcher for [plan]. With [dryRun] it only says what it would
  /// change.
  NativePatcher({
    required Logger logger,
    required InitPlan plan,
    required bool dryRun,
  }) : _logger = logger,
       _plan = plan,
       _dryRun = dryRun;

  final Logger _logger;
  final InitPlan _plan;
  final bool _dryRun;

  /// The files [patch] may change, for the rollback.
  List<File> get files => [
    _infoPlist,
    _appDelegate,
    _podfile,
    _buildGradle,
    _androidManifest,
    ?_mainActivity,
  ];

  /// Patches the files that exist and says what to do about the others.
  Future<void> patch() async {
    await _patchInfoPlist(_infoPlist);
    await _patchAppDelegate(_appDelegate);
    await _patchPodfile(_podfile);
    await _patchBuildGradle(_buildGradle);
    await _patchAndroidManifest(_androidManifest);
    await _patchMainActivity(_mainActivity);
    await _writeProguardRules(_plan.projectRoot);
    if (_plan.hasZeroTapSignIn) {
      await _writeRestoreKeyChannel(_plan.projectRoot);
    }
  }

  late final File _infoPlist = _file('ios/Runner/Info.plist');
  late final File _appDelegate = _file('ios/Runner/AppDelegate.swift');
  late final File _podfile = _file('ios/Podfile');
  late final File _buildGradle = _file('android/app/build.gradle.kts');
  late final File _androidManifest = _file(
    'android/app/src/main/AndroidManifest.xml',
  );
  late final File? _mainActivity = AppIdUtils.findMainActivity(
    _plan.projectRoot,
  );

  File _file(String path) =>
      File(p.joinAll([_plan.projectRoot, ...p.posix.split(path)]));

  /// iOS refuses to activate non-default locales and rejects permission
  /// prompts whose usage description is missing, so the selected options
  /// need matching Info.plist entries. Existing keys are never overwritten.
  Future<void> _patchInfoPlist(File plistFile) async {
    final wantsLocales =
        _plan.has(InitOptions.localizations) ||
        _plan.has(InitOptions.easyLocalization);
    final wantsMedia = _plan.has(InitOptions.mediaService);
    final wantsUrlLauncher = _plan.has(InitOptions.launchUrlService);
    final wantsFcm = _plan.has(InitOptions.firebaseNotifications);
    final wantsBiometrics = _plan.has(InitOptions.biometricAuth);
    final wantsSync = _plan.has(InitOptions.sync);
    final wantsGoogleSignIn = _plan.hasGoogleSignIn;
    final serviceRequirements = [
      for (final option in _plan.services)
        if (option.requirement case final requirement?
            when requirement.usageDescriptions.isNotEmpty)
          requirement,
    ];
    final wantsAnalytics = _plan.has(InitOptions.analytics);
    if (serviceRequirements.isEmpty &&
        !wantsAnalytics &&
        !wantsLocales &&
        !wantsMedia &&
        !wantsUrlLauncher &&
        !wantsFcm &&
        !wantsBiometrics &&
        !wantsSync &&
        !wantsGoogleSignIn) {
      return;
    }

    final additions = [
      if (wantsLocales) 'CFBundleLocalizations (en, pt)',
      if (wantsAnalytics) 'FIREBASE_ANALYTICS_COLLECTION_ENABLED (off)',
      if (wantsMedia) 'camera/photo library/microphone usage descriptions',
      if (wantsUrlLauncher) 'LSApplicationQueriesSchemes',
      if (wantsFcm)
        'UIBackgroundModes (remote-notification) and '
            'FirebaseMessagingInstallationIdEnabled',
      if (wantsBiometrics) 'NSFaceIDUsageDescription',
      if (wantsSync)
        'UIBackgroundModes (fetch) and BGTaskSchedulerPermittedIdentifiers',
      if (wantsGoogleSignIn) 'GIDClientID + the Google sign-in URL scheme',
      for (final requirement in serviceRequirements)
        ...requirement.usageDescriptions.keys,
    ].join(' and ');

    if (_dryRun) {
      _logger.info('  Would add $additions to ios/Runner/Info.plist');
      return;
    }
    if (!plistFile.existsSync()) {
      _logger.info(
        '  Note: ios/Runner/Info.plist not found — add $additions manually '
        'once the iOS folder exists.',
      );
      return;
    }

    var content = await plistFile.readAsString();
    if (wantsLocales) {
      content = PlistUtils.ensureLocalizations(content, ['en', 'pt']);
    }
    if (wantsMedia) {
      content = PlatformRequirement.media.patchPlist(content);
    }
    if (wantsBiometrics) {
      // Face ID requires an explicit usage description on iOS; Touch ID does
      // not, but the key is harmless to include either way.
      content = PlatformRequirement.biometric.patchPlist(content);
    }
    if (wantsUrlLauncher) {
      // canLaunchUrl returns false on iOS for schemes not declared here,
      // which would force every link into the in-app web view fallback.
      content = PlistUtils.ensureArray(content, 'LSApplicationQueriesSchemes', [
        'https',
        'http',
        'mailto',
        'tel',
        'sms',
      ]);
    }
    if (wantsFcm) {
      // Without the remote-notification background mode, FCM messages are
      // only delivered while the app is in the foreground.
      content = PlatformRequirement.pushNotifications.patchPlist(content);
    }
    if (wantsSync) {
      // A background app refresh only runs for an identifier listed here.
      content = PlatformRequirement.backgroundSync.patchPlist(content);
    }
    if (wantsAnalytics) {
      content = PlatformRequirement.analyticsConsent.patchPlist(content);
    }
    for (final requirement in serviceRequirements) {
      content = requirement.patchPlist(content);
    }
    if (wantsGoogleSignIn) {
      content = _patchGoogleSignInPlist(plistFile, content);
    }
    await plistFile.writeAsString(content);
    _logger.info('  Updated ios/Runner/Info.plist with $additions.');
  }

  /// Adds the two iOS keys Google sign-in needs in `Info.plist`: `GIDClientID`
  /// and the `REVERSED_CLIENT_ID` URL scheme. The plugin never reads
  /// GoogleService-Info.plist itself.
  ///
  /// Real values are lifted from that plist when `flutterfire configure` has
  /// run; otherwise placeholders go in and `moarch doctor --fix` finishes.
  String _patchGoogleSignInPlist(File plistFile, String content) {
    final googleServices = File(
      p.join(p.dirname(plistFile.path), 'GoogleService-Info.plist'),
    );

    String? clientId;
    String? reversedClientId;
    if (googleServices.existsSync()) {
      final source = googleServices.readAsStringSync();
      clientId = PlistUtils.readString(source, 'CLIENT_ID');
      reversedClientId = PlistUtils.readString(source, 'REVERSED_CLIENT_ID');
    }

    if (clientId == null || reversedClientId == null) {
      _logger.warn(
        '  ios/Runner/GoogleService-Info.plist not found — Info.plist got '
        'placeholder Google client ids.',
      );
      _logger.info(
        '    Run `flutterfire configure`, then `moarch doctor --fix`'
        ' to fill them in.',
      );
    }

    final patched = PlistUtils.ensureEntries(content, {
      'GIDClientID': clientId ?? PlistUtils.googleClientIdPlaceholder,
    });

    return PlistUtils.ensureUrlScheme(
      patched,
      reversedClientId ?? PlistUtils.googleReversedClientIdPlaceholder,
      comment: reversedClientId == null
          ? 'moarch: replace with REVERSED_CLIENT_ID from GoogleService-Info.plist'
          : 'Google sign-in (REVERSED_CLIENT_ID)',
    );
  }

  /// flutter_local_notifications needs the UNUserNotificationCenter delegate
  /// wired up in AppDelegate.swift; without it, foreground notifications and
  /// taps are not delivered on iOS. Skipped when the user already touched
  /// UNUserNotificationCenter or customized away the registrant anchor line.
  Future<void> _patchAppDelegate(File appDelegateFile) async {
    if (!_plan.has(InitOptions.notificationsService)) return;

    const addition = 'UNUserNotificationCenter delegate wiring';

    if (_dryRun) {
      _logger.info('  Would add $addition to ios/Runner/AppDelegate.swift');
      return;
    }
    if (!appDelegateFile.existsSync()) {
      _logger.info(
        '  Note: ios/Runner/AppDelegate.swift not found — add the '
        'UNUserNotificationCenter delegate manually once the iOS folder '
        'exists (see the comment in notifications_service.dart).',
      );
      return;
    }

    final content = await appDelegateFile.readAsString();
    final patched = SwiftUtils.ensureNotificationDelegate(content);
    if (patched == content) return;
    await appDelegateFile.writeAsString(patched);
    _logger.info('  Updated ios/Runner/AppDelegate.swift with $addition.');
  }

  /// Under CocoaPods, permission_handler compiles every permission group's
  /// native code by default, pulling in usage-description requirements for
  /// permissions the app never requests; the Podfile block turns on only
  /// camera/photos.
  ///
  /// Only an existing `ios/Podfile` is patched. Since Flutter 3.44 plugins
  /// are integrated through Swift Package Manager and a new project has no
  /// Podfile — one appears only while a plugin still needs CocoaPods — and a
  /// Podfile's mere presence makes the Flutter tool run `pod install` again.
  /// Under SwiftPM, permission_handler compiles exactly the groups whose
  /// usage description is in `Info.plist`, which [_patchInfoPlist] writes.
  Future<void> _patchPodfile(File podfileFile) async {
    final wantsMedia = _plan.has(InitOptions.mediaService);

    if (!podfileFile.existsSync()) {
      if (wantsMedia) {
        _logger.info(
          '  No ios/Podfile (Swift Package Manager) — permission_handler '
          'compiles the camera and photo groups from the usage descriptions '
          'in Info.plist.',
        );
      }
      return;
    }

    const addition =
        'permission_handler GCC_PREPROCESSOR_DEFINITIONS (camera/photos only)';
    if (_dryRun) {
      _logger.info('  Would add $addition to ios/Podfile');
      return;
    }

    final content = await podfileFile.readAsString();
    final patched = PodfileUtils.ensurePermissionHandlerDefinitions(
      content,
      camera: wantsMedia,
      photos: wantsMedia,
    );
    if (patched == content) return;
    await podfileFile.writeAsString(patched);
    _logger.info('  Updated ios/Podfile with $addition.');
  }

  /// permission_handler compiles against API 37, above the template's
  /// default, so `compileSdk` gets a floor; `minSdk` gets the highest one a
  /// selected service needs; and flutter_local_notifications
  /// needs Java 8+ core library desugaring enabled on Android, or
  /// `flutter build apk`/`appbundle` fails the first time it runs with the
  /// notifications service enabled.
  Future<void> _patchBuildGradle(File buildGradleFile) async {
    final wantsDesugaring = _plan.has(InitOptions.notificationsService);
    final minSdkService = PlatformRequirement.highestMinSdk(
      _androidRequirements,
    );
    final wantsCredentials = _plan.hasZeroTapSignIn;
    final addition = [
      'compileSdk ${GradleUtils.requiredCompileSdk}',
      if (minSdkService != null) 'minSdk ${minSdkService.minSdk}',
      if (wantsDesugaring)
        'core library desugaring (isCoreLibraryDesugaringEnabled + '
            'desugar_jdk_libs)',
      if (wantsCredentials) 'androidx.credentials (zero-tap sign-in)',
    ].join(' and ');

    if (!buildGradleFile.existsSync()) {
      _logger.info(
        '  Note: android/app/build.gradle.kts not found — set $addition '
        'manually once the android folder exists.',
      );
      return;
    }

    if (_dryRun) {
      _logger.info('  Would add $addition to android/app/build.gradle.kts');
      return;
    }

    final content = await buildGradleFile.readAsString();
    var patched = GradleUtils.ensureCompileSdk(content);
    if (minSdkService != null) {
      patched = GradleUtils.ensureMinSdk(
        patched,
        minimum: minSdkService.minSdk!,
        service: minSdkService.service,
      );
    }
    if (wantsDesugaring) {
      patched = GradleUtils.ensureCoreLibraryDesugaring(patched);
    }
    if (wantsCredentials) patched = GradleUtils.ensureCredentials(patched);
    if (patched == content) return;
    await buildGradleFile.writeAsString(patched);
    _logger.info('  Updated android/app/build.gradle.kts with $addition.');
  }

  /// What the selected services need from Android.
  List<PlatformRequirement> get _androidRequirements => [
    if (_plan.has(InitOptions.dio)) PlatformRequirement.internet,
    if (_plan.has(InitOptions.mediaService)) PlatformRequirement.media,
    if (_plan.has(InitOptions.notificationsService))
      PlatformRequirement.localNotifications,
    if (_plan.has(InitOptions.firebaseNotifications))
      PlatformRequirement.pushNotifications,
    if (_plan.has(InitOptions.analytics)) PlatformRequirement.analyticsConsent,
    if (_plan.has(InitOptions.launchUrlService))
      PlatformRequirement.urlLauncher,
    if (_plan.has(InitOptions.biometricAuth)) PlatformRequirement.biometric,
    if (_plan.has(InitOptions.sync)) PlatformRequirement.backgroundSync,
    if (_plan.has(InitOptions.localAi)) PlatformRequirement.localAi,
    for (final option in _plan.services) ?option.requirement,
  ];

  /// What the selected services need declared on Android — without it their
  /// calls fail at runtime, not at build time (see [PlatformRequirement]) —
  /// and the App Links intent filter.
  Future<void> _patchAndroidManifest(File manifestFile) async {
    final requirements = _androidRequirements;
    final deepLinks = _plan.has(InitOptions.deepLinks);
    if (requirements.isEmpty && !deepLinks) return;

    final addition = [
      if (requirements.isNotEmpty)
        'what ${requirements.map((r) => r.service).join(', ')} '
            '${requirements.length == 1 ? 'needs' : 'need'}',
      if (deepLinks) 'the App Links intent filter',
    ].join(' and ');

    if (!manifestFile.existsSync()) {
      _logger.info(
        '  Note: android/app/src/main/AndroidManifest.xml not found — add '
        'the $addition manually once the android folder exists.',
      );
      return;
    }

    if (_dryRun) {
      _logger.info(
        '  Would add $addition to android/app/src/main/AndroidManifest.xml',
      );
      return;
    }

    final content = await manifestFile.readAsString();
    var patched = content;
    for (final requirement in requirements) {
      patched = requirement.patchManifest(patched);
    }
    if (deepLinks) {
      patched = ManifestUtils.ensureActivityIntentFilter(
        patched,
        intentFilter: DeepLinksTemplates.androidIntentFilter(
          DeepLinksTemplates.placeholderHost,
        ),
        marker: 'android:autoVerify="true"',
      );
    }
    if (patched == content) return;
    await manifestFile.writeAsString(patched);
    _logger.info(
      '  Updated android/app/src/main/AndroidManifest.xml with $addition.',
    );
  }

  /// What the options need of `MainActivity`: local_auth's biometric prompt is
  /// a dialog fragment, so its host has to be a FragmentActivity, which the
  /// default FlutterActivity is not; and zero-tap sign-in registers its
  /// method channel there.
  Future<void> _patchMainActivity(File? mainActivityFile) async {
    final wantsFragment =
        _plan.has(InitOptions.biometricAuth) || _plan.has(InitOptions.health);
    final wantsRestoreKey = _plan.hasZeroTapSignIn;
    if (!wantsFragment && !wantsRestoreKey) return;

    final addition = [
      if (wantsFragment)
        'FlutterFragmentActivity (required by local_auth and health)',
      if (wantsRestoreKey) 'the restore key channel (zero-tap sign-in)',
    ].join(' and ');

    if (mainActivityFile == null || !mainActivityFile.existsSync()) {
      _logger.info(
        '  Note: MainActivity.kt not found — add $addition to it manually '
        'once the android folder exists.',
      );
      return;
    }

    if (_dryRun) {
      _logger.info('  Would update MainActivity with $addition');
      return;
    }

    final content = await mainActivityFile.readAsString();
    var patched = content;
    if (wantsFragment) patched = KotlinUtils.ensureFragmentActivity(patched);
    if (wantsRestoreKey) {
      patched = KotlinUtils.ensureRestoreKeyChannel(patched);
      if (!KotlinUtils.registersRestoreKeyChannel(patched)) {
        _logger.warn(
          '  MainActivity was not in a shape moarch can edit — call '
          '`RestoreKeyChannel.register(flutterEngine, applicationContext)` '
          'in its configureFlutterEngine (docs/AUTH.md).',
        );
      }
    }
    if (patched == content) return;
    await mainActivityFile.writeAsString(patched);
    _logger.info('  Updated MainActivity with $addition.');
  }

  /// R8 renames and strips whatever it cannot see being called, which is most
  /// of what the Flutter engine and its plugins reach for reflectively. The
  /// rules go in from the start so that turning minification on before a
  /// release is the one gradle block in docs/SECURITY_BEFORE_DEPLOYMENT.md,
  /// not that block plus an evening of chasing release-only crashes.
  ///
  /// Written whether or not R8 is enabled yet — an unreferenced
  /// `proguard-rules.pro` costs the build nothing.
  Future<void> _writeProguardRules(String projectRoot) async {
    final appDir = Directory(p.join(projectRoot, 'android', 'app'));
    if (!appDir.existsSync()) {
      _logger.info(
        '  Note: android/app not found — copy the ProGuard rules '
        'from docs/SECURITY_BEFORE_DEPLOYMENT.md once the android folder '
        'exists.',
      );
      return;
    }
    await FileUtils.writeFile(
      p.join(appDir.path, 'proguard-rules.pro'),
      AndroidTemplates.proguardRules(),
    );
  }

  /// The Kotlin half of zero-tap sign-in, which `_patchMainActivity`
  /// registers.
  Future<void> _writeRestoreKeyChannel(String projectRoot) async {
    if (!Directory(p.join(projectRoot, 'android', 'app')).existsSync()) {
      _logger.info(
        '  Note: android/app not found — run `moarch doctor --fix` once the '
        'android folder exists, for the Kotlin side of zero-tap sign-in.',
      );
      return;
    }
    await FileUtils.writeFile(
      p.joinAll([projectRoot, ...p.posix.split(ZeroTapTemplates.channelPath)]),
      ZeroTapTemplates.restoreKeyChannel(),
    );
  }
}
