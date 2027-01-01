import '../templates/auth/auth_screen_templates.dart';
import '../templates/misc/project_docs_templates.dart';
import '../templates/misc/skills_templates.dart';
import '../utils/package_versions.dart';
import '../utils/planned_context.dart';
import '../utils/scaffold_catalog.dart';
import '../utils/service_options.dart';
import '../utils/state_management.dart';
import '../utils/widget_catalog.dart';
import 'init_options.dart';

/// What `init` writes for a checklist selection: the packages, the catalog
/// entries, the widgets, and the [context] their templates render against.
class InitPlan {
  /// Plans [options] for the project called [projectName] at [projectRoot].
  InitPlan({
    required this.options,
    required this.stateManagement,
    required this.projectRoot,
    required this.projectName,
  });

  /// The checklist labels selected, reconciled ([InitOptions.reconcile]).
  final Set<String> options;

  /// The state-management stack.
  final StateManagement stateManagement;

  /// Absolute path of the project.
  final String projectRoot;

  /// The package name in `pubspec.yaml`.
  final String projectName;

  /// Whether the user selected [option].
  bool has(String option) => options.contains(option);

  /// The project answers as if everything in this plan were already on disk.
  late final PlannedScaffoldContext context = PlannedScaffoldContext(
    projectRoot: projectRoot,
    projectName: projectName,
    packages: [...packages, ...devPackages],
    files: {
      for (final name in _specNames) _pathOf(name),
      for (final widget in widgets) 'lib/${widget.libFile}',
    },
    hasDarkTheme: has(InitOptions.darkTheme),
    hasPushEntitlement: has(InitOptions.firebaseNotifications),
    hasAppleSignInEntitlement: _hasAppleSignIn,
    hasHealthKitEntitlement: has(InitOptions.health),
    hasMemoryEntitlement: has(InitOptions.localAi),
  );

  /// The catalog entries to write.
  late final List<ScaffoldSpec> specs = [
    for (final name in _specNames) ScaffoldCatalog.byName(name)!,
    for (final doc in ProjectDocsTemplates.written)
      if (doc.applies(context.docsOptions)) ScaffoldCatalog.byName(doc.slug)!,
  ];

  /// The widgets to write: the common set, and what an option adds.
  late final List<WidgetSpec> widgets = [
    for (final spec in _selectedWidgets)
      if (!spec.needsRouter || has(InitOptions.router)) spec,
  ];

  /// The common widgets left out because the project has no router.
  late final List<WidgetSpec> skippedWidgets = [
    for (final spec in _selectedWidgets)
      if (spec.needsRouter && !has(InitOptions.router)) spec,
  ];

  /// What the widgets' templates vary with.
  late final WidgetVariants widgetVariants = WidgetVariants(
    hasBiometric: context.hasBiometric,
    hasFirestore: context.hasFirestore,
    hasDio: context.hasDio,
    hasDarkTheme: context.hasDarkTheme,
    hasPreferences: context.hasPreferences,
    apiEndpoints: context.apiEndpoints,
    stateManagement: stateManagement,
  );

  /// The optional services selected, in table order.
  late final List<ServiceOption> services = [
    for (final option in ServiceOptions.all)
      if (has(option.label)) option,
  ];

  /// Whether the auth feature signs in through Firebase Auth. It wins over
  /// Dio, which the project can still use for everything else.
  bool get hasFirebaseAuthFeature =>
      has(InitOptions.authFeature) && has(InitOptions.firebaseAuth);

  /// Whether the auth feature calls a REST API.
  bool get hasRestAuthFeature =>
      has(InitOptions.authFeature) && !has(InitOptions.firebaseAuth);

  /// Whether the REST auth feature restores the session on a new phone.
  bool get hasZeroTapSignIn =>
      hasRestAuthFeature && has(InitOptions.zeroTapSignIn);

  /// Whether the auth feature signs in with Google, on either backend.
  bool get hasGoogleSignIn => hasFirebaseAuthFeature || _hasRestGoogleSignIn;

  bool get _hasAppleSignIn => hasFirebaseAuthFeature || _hasRestAppleSignIn;

  bool get _hasRestGoogleSignIn =>
      hasRestAuthFeature && has(InitOptions.googleSignIn);

  bool get _hasRestAppleSignIn =>
      hasRestAuthFeature && has(InitOptions.appleSignIn);

  /// Whether anything selected needs `firebase_core` and its config files.
  bool get usesFirebase => const {
    InitOptions.firestore,
    InitOptions.firebaseAuth,
    InitOptions.crashlytics,
    InitOptions.analytics,
    InitOptions.firebaseNotifications,
  }.any(has);

  /// Whether something selected saves a small setting.
  bool get hasPreferences => {
    InitOptions.darkTheme,
    InitOptions.onboarding,
    InitOptions.analytics,
    InitOptions.updateGate,
    InitOptions.review,
  }.any(has);

  /// The `dependencies:` entries.
  late final List<String> packages = <String>{
    'flutter:\n    sdk: flutter',
    if (stateManagement.isBloc) ...[
      PackageVersions.entry('flutter_bloc'),
      // Declared as well as flutter_bloc, which re-exports it: the blocs
      // import `package:bloc/bloc.dart` so they stay pure Dart — which is
      // what the avoid_flutter_imports lint rule is there to keep true.
      PackageVersions.entry('bloc'),
      // Value equality on states and events. Bloc drops an emit whose state
      // equals the current one and BlocConsumer rebuilds on the same test,
      // so without it every emit repaints.
      PackageVersions.entry('equatable'),
      // How events queue before a handler sees them: `droppable()` on the
      // auth bloc's submits, and whatever a feature's handlers need.
      PackageVersions.entry('bloc_concurrency'),
    ] else
      PackageVersions.entry('flutter_riverpod'),
    // The service locator, in both stacks: dependency injection is get_it's
    // job either way. What Riverpod keeps is state — the notifiers, which
    // read what they depend on out of here.
    PackageVersions.entry('get_it'),
    // Material and Cupertino are packages since Flutter 3.47, and the
    // in-framework copies are deprecated from 3.50: every generated file
    // imports these.
    PackageVersions.entry('material_ui'),
    PackageVersions.entry('cupertino_ui'),
    PackageVersions.entry('flutter_native_splash'),
    PackageVersions.entry('envied'),
    PackageVersions.entry('skeletonizer'),
    // Every model is a freezed class, so the annotations are a
    // runtime dependency of the app itself — the generated `.freezed.dart`
    // and `.g.dart` parts reference them. The generators are dev-only,
    // below.
    PackageVersions.entry('freezed_annotation'),
    PackageVersions.entry('json_annotation'),
    PackageVersions.entry('intl'),
    PackageVersions.entry('logger'),
    PackageVersions.entry('connectivity_plus'),
    if (has(InitOptions.router)) PackageVersions.entry('go_router'),
    if (has(InitOptions.dio)) PackageVersions.entry('dio'),
    if (has(InitOptions.dio)) PackageVersions.entry('dio_smart_retry'),
    if (has(InitOptions.offlineFirst)) PackageVersions.entry('drift'),
    if (has(InitOptions.offlineFirst)) PackageVersions.entry('drift_flutter'),
    if (has(InitOptions.sync)) PackageVersions.entry('workmanager'),
    if (has(InitOptions.encryptedDb)) PackageVersions.entry('path_provider'),
    PackageVersions.entry('flutter_secure_storage'),
    if (hasPreferences) PackageVersions.entry('shared_preferences'),
    if (has(InitOptions.pinning)) PackageVersions.entry('crypto'),
    for (final option in services)
      for (final package in option.packages) PackageVersions.entry(package),
    if (usesFirebase) PackageVersions.entry('firebase_core'),
    if (has(InitOptions.firebaseNotifications))
      PackageVersions.entry('firebase_messaging'),
    if (has(InitOptions.crashlytics))
      PackageVersions.entry('firebase_crashlytics'),
    if (has(InitOptions.analytics)) PackageVersions.entry('firebase_analytics'),
    if (has(InitOptions.mixpanel)) PackageVersions.entry('mixpanel_flutter'),
    if (has(InitOptions.sentry)) PackageVersions.entry('sentry_flutter'),
    if (has(InitOptions.sentry) && has(InitOptions.dio))
      PackageVersions.entry('sentry_dio'),
    if (has(InitOptions.firebaseAuth)) PackageVersions.entry('firebase_auth'),
    if (has(InitOptions.firestore)) PackageVersions.entry('cloud_firestore'),
    if (hasFirebaseAuthFeature || _hasRestGoogleSignIn)
      PackageVersions.entry('google_sign_in'),
    if (_hasRestAppleSignIn) PackageVersions.entry('sign_in_with_apple'),
    if (has(InitOptions.mediaService)) PackageVersions.entry('file_picker'),
    if (has(InitOptions.mediaService)) PackageVersions.entry('image_picker'),
    PackageVersions.entry('permission_handler'),
    // The update gate opens the store and the consent question the privacy
    // policy, whether or not the links service was picked.
    if (has(InitOptions.launchUrlService) ||
        has(InitOptions.updateGate) ||
        has(InitOptions.analytics))
      PackageVersions.entry('url_launcher'),
    if (has(InitOptions.updateGate)) PackageVersions.entry('package_info_plus'),
    if (has(InitOptions.notificationsService))
      PackageVersions.entry('flutter_local_notifications'),
    if (has(InitOptions.notificationsService))
      PackageVersions.entry('timezone'),
    if (has(InitOptions.biometricAuth)) PackageVersions.entry('local_auth'),
    if (has(InitOptions.biometricAuth))
      PackageVersions.entry('local_auth_android'),
    if (has(InitOptions.biometricAuth))
      PackageVersions.entry('local_auth_darwin'),
    if (has(InitOptions.localAi)) PackageVersions.entry('flutter_edge_ai'),
    if (has(InitOptions.localAi))
      PackageVersions.entry('flutter_edge_ai_litertlm'),
    if (has(InitOptions.localizations))
      'flutter_localizations:\n    sdk: flutter',
    if (has(InitOptions.easyLocalization))
      PackageVersions.entry('easy_localization'),
  }.toList();

  /// The `dev_dependencies:` entries.
  late final List<String> devPackages = [
    PackageVersions.entry('build_runner'),
    PackageVersions.entry('envied_generator'),
    // What writes the model classes' other half. Nothing in
    // `lib/` analyzes until these have run once — see the README's
    // getting-started steps and the CI workflow, which both run
    // `build_runner build` before `analyze`.
    PackageVersions.entry('freezed'),
    PackageVersions.entry('json_serializable'),
    // The database's generator; `build_runner` runs it with the others.
    if (has(InitOptions.offlineFirst)) PackageVersions.entry('drift_dev'),
    // What `moarch create tests` writes against: mocktail for every
    // generated unit test, bloc_test for a bloc's. The generator itself is
    // part of moarch, so nothing of it lands in the app's pubspec.
    PackageVersions.entry('mocktail'),
    if (stateManagement.isBloc) PackageVersions.entry('bloc_test'),
    // Makes the app icon from flutter_launcher_icons.yaml.
    PackageVersions.entry('flutter_launcher_icons'),
    PackageVersions.entry('flutter_lints'),
    // The bloc team's own rules — file naming, no Flutter imports in a
    // bloc, no public fields on a state. Run with `bloc lint .` (see
    // `dart pub global activate bloc_tools`); analysis_options.yaml
    // carries the ruleset.
    if (stateManagement.isBloc) PackageVersions.entry('bloc_lint'),
  ];

  String _pathOf(String specName) => ScaffoldCatalog.byName(specName)!.path;

  late final List<WidgetSpec> _selectedWidgets = {
    ...WidgetCatalog.commonFor(stateManagement),
    ...WidgetCatalog.resolve([
      if (has(InitOptions.maintenanceGate)) 'maintenance-gate',
      if (has(InitOptions.updateGate)) 'update-gate',
      if (has(InitOptions.moAdapt)) 'mo-adapt',
      if (has(InitOptions.onboarding)) 'onboarding-gate',
      if (has(InitOptions.signaturePad)) 'signature-pad',
      // The account screen's rows, and the emailed codes.
      if (has(InitOptions.authFeature)) ...['list-tile', 'otp'],
      // SyncStatusBanner is an AppBanner.
      if (has(InitOptions.sync)) 'banner',
    ], stateManagement: stateManagement),
  }.toList();

  /// The catalog slugs, apart from the topic guides: those apply to a set of
  /// options [context] derives from these files.
  late final List<String> _specNames = [
    ..._coreSpecs,
    ..._networkSpecs,
    ..._serviceSpecs,
    ..._configSpecs,
    if (has(InitOptions.authFeature)) ..._authSpecs,
    ..._docsSpecs,
    if (has(InitOptions.agents)) ..._agentSpecs,
    ..._releaseSpecs,
    ..._projectSpecs,
  ];

  late final List<String> _coreSpecs = [
    'exception',
    'extensions',
    'logger',
    if (stateManagement.isBloc) ...[
      'app-status',
      'bloc-observer',
    ] else
      'action-notifier',
    'constants',
    'app-texts',
    'app-assets',
    'app-info',
    'api-constants',
    'main',
    if (has(InitOptions.offlineFirst)) ...['app-database', 'local-cache'],
    if (has(InitOptions.encryptedDb)) 'database-key',
    if (has(InitOptions.sync)) ...[
      'sync-queue',
      'sync-service',
      'background-sync',
      'sync-status',
    ],
  ];

  late final List<String> _networkSpecs = [
    if (has(InitOptions.dio)) ...[
      'dio-client',
      'request-id',
      'safe-api-call',
      'paginated',
      'paging',
      'dio-client-test',
    ],
    if (has(InitOptions.pinning)) 'certificate-pins',
    if (has(InitOptions.firestore) || has(InitOptions.firebaseAuth)) ...[
      'safe-firebase-call',
      'firebase-providers',
    ],
    if (has(InitOptions.firestore)) 'timestamp-converter',
  ];

  late final List<String> _serviceSpecs = [
    'secure-storage',
    'validation',
    'permission-service',
    if (has(InitOptions.biometricAuth)) 'biometric',
    if (has(InitOptions.mediaService)) 'media-service',
    if (has(InitOptions.localAi)) ...['llm-service', 'edge-ai'],
    for (final option in services) option.name,
    if (has(InitOptions.purchases) && has(InitOptions.dio))
      'purchase-service-test',
    if (has(InitOptions.launchUrlService)) 'url-service',
    if (has(InitOptions.notificationsService)) 'notifications-service',
    if (has(InitOptions.firebaseNotifications)) 'firebase-notifications',
    if (has(InitOptions.debouncerService)) 'debouncer',
    if (has(InitOptions.appLifecycle)) 'app-lifecycle',
    if (has(InitOptions.analytics)) ...[
      'analytics-service',
      'analytics-consent',
      'analytics-consent-gate',
    ],
    if (has(InitOptions.featureFlags)) 'feature-flags',
    // The sync's reconnect trigger reads the connection too.
    if (has(InitOptions.offlineGate) || has(InitOptions.sync)) 'connectivity',
    if (has(InitOptions.offlineGate)) 'offline-gate',
    if (hasPreferences) 'preferences',
    if (has(InitOptions.darkTheme)) 'theme-mode',
    if (has(InitOptions.localizations)) 'language-service',
  ];

  late final List<String> _configSpecs = [
    'env',
    'theme',
    'shadows',
    'status-colors',
    if (has(InitOptions.router)) ...[
      'router',
      'routes',
      if (has(InitOptions.authFeature)) 'auth-redirect',
    ],
    'injector',
    'di-feature',
    'di-external',
    'di-core',
    'di-data',
    if (stateManagement.isBloc) 'di-presentation',
  ];

  late final List<String> _authSpecs = [
    if (hasFirebaseAuthFeature)
      'auth-user-model'
    else ...[
      'auth-model',
      'auth-me-model',
    ],
    'auth-datasource',
    'auth-repository',
    'auth-repository-test',
    if (hasZeroTapSignIn) ...[
      'restore-key-store',
      'restore-key-datasource',
      'session-restorer',
    ],
    if (has(InitOptions.router)) ...['auth-routes', 'auth-redirect-test'],
    'auth-state',
    if (stateManagement.isBloc) ...[
      'auth-event',
      'auth-bloc',
    ] else
      'auth-notifier',
    for (final screen in AuthScreen.values)
      for (final file in [
        'state',
        if (stateManagement.isBloc) ...[
          'event',
          'bloc',
          'page',
        ] else
          'notifier',
        'view',
      ])
        'auth-${screen.file.replaceAll('_', '-')}-$file',
  ];

  late final List<String> _docsSpecs = [
    'readme',
    'ui-kit',
    'deploy-checklist',
    'security-checklist',
    'jks-doc',
    'workflow-doc',
    if (has(InitOptions.offlineFirst)) 'offline-doc',
    if (has(InitOptions.sync)) 'sync-setup',
    if (has(InitOptions.deepLinks)) 'deep-links-doc',
    if (usesFirebase) 'firebase-doc',
  ];

  late final List<String> _agentSpecs = [
    'agents',
    'claude-md',
    for (final skill in SkillsTemplates.forProject(withApiClient: false)) ...[
      'skill-${skill.slug}',
      'claude-skill-${skill.slug}',
    ],
    'claude-settings',
    'gemini-settings',
    'mcp',
  ];

  late final List<String> _releaseSpecs = [
    if (has(InitOptions.workflows)) ...[
      'workflow-ci',
      'workflow-scan',
      'dependabot',
      'workflow-ios',
      'workflow-android',
    ],
    if (has(InitOptions.landingSite)) ...[
      'site-landing',
      'site-privacy',
      'site-terms',
      'site-style',
      'workflow-site',
    ],
    if (has(InitOptions.storeScreenshots)) ...[
      'screenshots-flow',
      'fastfile',
      'gemfile',
    ],
    if (has(InitOptions.codePush)) 'workflow-shorebird',
  ];

  late final List<String> _projectSpecs = [
    'analysis-options',
    'splash',
    'launcher-icons',
    'build-yaml',
    'fvmrc',
    'widget-test',
    'vscode-settings',
    'vscode-launch',
    // An entitlement the provisioning profile lacks makes codesigning fail,
    // so the files exist only when an option declares one.
    if (has(InitOptions.firebaseNotifications) ||
        _hasAppleSignIn ||
        has(InitOptions.health) ||
        has(InitOptions.localAi)) ...[
      'ios-entitlements',
      'ios-profile-entitlements',
    ],
    if (usesFirebase) 'xcode-script',
  ];
}
