import '../utils/init_presets.dart';
import '../utils/service_options.dart';

/// The checklist labels of `moarch init`. A set of them is what the user
/// selected.
abstract final class InitOptions {
  /// The `riverpod` option.
  static const riverpod = 'Riverpod (AsyncNotifier + runAction)';

  /// The `bloc` option.
  static const bloc = 'flutter_bloc (events + Bloc)';

  /// The `dio` option.
  static const dio = 'Dio (REST API)';

  /// The `firestore` option.
  static const firestore = 'Firebase Firestore';

  /// The `firebaseAuth` option.
  static const firebaseAuth = 'Firebase Auth';

  /// The `crashlytics` option.
  static const crashlytics = 'Firebase Crashlytics';

  /// The `analytics` option.
  static const analytics = 'Firebase Analytics';

  /// The `mixpanel` option.
  static const mixpanel = 'Mixpanel (beside Firebase Analytics)';

  /// The `sentry` option.
  static const sentry = 'Error reporting (Sentry)';

  /// The `offlineFirst` option.
  static const offlineFirst = 'Offline-first cache (drift)';

  /// The `sync` option.
  static const sync = 'Offline sync (outbox + background)';

  /// The `encryptedDb` option.
  static const encryptedDb =
      'Encrypted local database (SQLite3MultipleCiphers)';

  /// The `localAi` option.
  static const localAi = 'On-device AI (Gemma 4 via LiteRT-LM)';

  /// The `authFeature` option.
  static const authFeature =
      'Auth feature (login/register/refresh/logout/delete)';

  /// The `appleSignIn` option.
  static const appleSignIn = 'Sign in with Apple (REST auth)';

  /// The `googleSignIn` option.
  static const googleSignIn = 'Sign in with Google (REST auth)';

  /// The `zeroTapSignIn` option.
  static const zeroTapSignIn =
      'Zero-tap sign-in on a new Android phone (REST auth)';

  /// The `router` option.
  static const router = 'Router (GoRouter)';

  /// The `workflows` option.
  static const workflows = 'Workflows (security, tests, build)';

  /// The `landingSite` option.
  static const landingSite =
      'Landing page, privacy policy and terms (GitHub Pages)';

  /// The `storeScreenshots` option.
  static const storeScreenshots = 'Store screenshots (Maestro + Fastlane)';

  /// The `codePush` option.
  static const codePush = 'Code push (Shorebird)';

  /// The `mediaService` option.
  static const mediaService = 'Media Service (Image Picker and File Picker)';

  /// The `launchUrlService` option.
  static const launchUrlService = 'Url launcher for links';

  /// The `debouncerService` option.
  static const debouncerService = 'Debouncer for actions';

  /// The `appLifecycle` option.
  static const appLifecycle = 'App lifecycle service (revalidate on resume)';

  /// The `notificationsService` option.
  static const notificationsService = 'Notifications service';

  /// The `firebaseNotifications` option.
  static const firebaseNotifications = 'Firebase push notifications (FCM)';

  /// The `biometricAuth` option.
  static const biometricAuth = 'Biometric authentication';

  /// The `maintenanceGate` option.
  static const maintenanceGate = 'Maintenance gate (backend kill switch)';

  /// The `updateGate` option.
  static const updateGate = 'Update gate (backend minimum version)';

  /// The `featureFlags` option.
  static const featureFlags = 'Feature flags (backend switches)';

  /// The `offlineGate` option.
  static const offlineGate = 'Offline screen + reconnect hook';

  /// The `deepLinks` option.
  static const deepLinks = 'Deep links (App Links + Universal Links)';

  /// The `darkTheme` option.
  static const darkTheme = 'Dark theme + theme mode switch';

  /// The `moAdapt` option.
  static const moAdapt = 'MoAdapt (proportional UI scaling)';

  /// The `localizations` option.
  static const localizations = 'Localization (l10n)';

  /// The `easyLocalization` option.
  static const easyLocalization = 'Localization (easy_localization)';

  /// The `agents` option.
  static const agents = 'AI agent guide (AGENTS.md, CLAUDE.md, skills)';

  /// The `pinning` option.
  static const pinning = 'Certificate pinning (Dio)';

  /// The `onboarding` option.
  static const onboarding = 'Onboarding pages (first launch)';

  /// The `signaturePad` option.
  static const signaturePad = 'Signature pad';

  /// The `integrity` option.
  static final integrity = ServiceOptions.integrity.label;

  /// The `screenSecurity` option.
  static final screenSecurity = ServiceOptions.screenSecurity.label;

  /// The `sessionLock` option.
  static final sessionLock = ServiceOptions.sessionLock.label;

  /// The `moderation` option.
  static final moderation = ServiceOptions.moderation.label;

  /// The `share` option.
  static final share = ServiceOptions.share.label;

  /// The `review` option.
  static final review = ServiceOptions.review.label;

  /// The `appInfoBackend` option.
  static final appInfoBackend = ServiceOptions.appInfo.label;

  /// The `location` option.
  static final location = ServiceOptions.location.label;

  /// The `scanner` option.
  static final scanner = ServiceOptions.scanner.label;

  /// The `health` option.
  static final health = ServiceOptions.health.label;

  /// The `purchases` option.
  static final purchases = ServiceOptions.purchases.label;

  /// The `realtime` option.
  static final realtime = ServiceOptions.realtime.label;

  /// The `voice` option.
  static final voice = ServiceOptions.voice.label;

  /// The `knowledge` option.
  static final knowledge = ServiceOptions.knowledge.label;

  /// What `--all` selects.
  static const everything = {
    dio,
    authFeature,
    zeroTapSignIn,
    router,
    workflows,
    mediaService,
    launchUrlService,
    debouncerService,
    notificationsService,
    biometricAuth,
    maintenanceGate,
    updateGate,
    offlineGate,
    deepLinks,
    appLifecycle,
    moAdapt,
    darkTheme,
    localizations,
    agents,
  };

  /// Applies the rules between checklist options to [stack] in place: what an
  /// option needs is added or the option is dropped, and of two options that
  /// exclude each other one wins. Returns one note per change, for the user.
  static List<String> reconcile(Set<String> stack) {
    final notes = <String>[];
    final firebaseAuthFeature =
        stack.contains(authFeature) && stack.contains(firebaseAuth);

    // The REST auth feature calls the API through the Dio client and its
    // refresh interceptor, so generating it without Dio would produce broken
    // imports. Firebase Auth needs none of that.
    if (stack.contains(authFeature) &&
        !stack.contains(dio) &&
        !firebaseAuthFeature) {
      stack.add(dio);
      notes.add('Dio added — the auth feature depends on it.');
    }

    // The two localization options are mutually exclusive (the checklist
    // enforces this interactively); if both end up selected anyway,
    // easy_localization wins — matching the mainDart template.
    if (stack.contains(easyLocalization) && stack.contains(localizations)) {
      stack.remove(localizations);
      notes.add('flutter_localizations dropped — easy_localization selected.');
    }
    // The cache stands without Dio: with no API it is where an offline
    // app's features keep their records (`create feature` with only the
    // local datasource). Firestore features are still not cached, since
    // Firestore keeps its own offline copy.
    //
    // The queue lives in the cache's database, a write lands in the cache
    // before it is sent, and SyncService sends it over Dio.
    if (stack.contains(sync) && !stack.contains(offlineFirst)) {
      stack.remove(sync);
      notes.add('offline sync skipped — it needs the offline-first cache.');
    }
    if (stack.contains(sync) && !stack.contains(dio)) {
      stack.remove(sync);
      notes.add('offline sync skipped — it sends the queue over Dio.');
    }
    if (stack.contains(encryptedDb) && !stack.contains(offlineFirst)) {
      stack.remove(encryptedDb);
      notes.add(
        'database encryption skipped — there is no database without the '
        'offline-first cache.',
      );
    }
    // The flags are read from the backend the gates read: a document or an
    // endpoint. With neither there is nothing to read them from.
    if (stack.contains(featureFlags) &&
        !stack.contains(dio) &&
        !stack.contains(firestore)) {
      stack.remove(featureFlags);
      notes.add(
        'feature flags skipped — they are read over Dio or from Firestore.',
      );
    }
    // The same document or endpoint, for the addresses.
    if (stack.contains(appInfoBackend) &&
        !stack.contains(dio) &&
        !stack.contains(firestore)) {
      stack.remove(appInfoBackend);
      notes.add(
        'app info from the backend skipped — it is read over Dio or from '
        'Firestore. AppInfo keeps the built-in values.',
      );
    }
    // Both providers sit behind the AnalyticsService that Firebase brings.
    if (stack.contains(mixpanel) && !stack.contains(analytics)) {
      stack.remove(mixpanel);
      notes.add('Mixpanel skipped — it needs Firebase Analytics.');
    }
    // An app that works offline has no business covering itself when the
    // connection drops.
    if (stack.contains(offlineFirst) && stack.contains(offlineGate)) {
      stack.remove(offlineGate);
      notes.add(
        'offline screen skipped — the offline-first app keeps working '
        'without a connection.',
      );
    }
    // A link opens a route, so without the router there is nothing to open.
    if (stack.contains(deepLinks) && !stack.contains(router)) {
      stack.remove(deepLinks);
      notes.add('deep links skipped — they need the router.');
    }
    // The lock counts the time away, which the lifecycle service reports.
    if (stack.contains(sessionLock) && !stack.contains(appLifecycle)) {
      stack.add(appLifecycle);
      notes.add(
        'App lifecycle service added — the session lock listens to it.',
      );
    }
    // The backend checks the attestation, and pins apply to the Dio client.
    final hasDio = stack.contains(dio);
    if (stack.contains(integrity) && !hasDio) {
      stack.remove(integrity);
      notes.add('device integrity skipped — the backend checks it over Dio.');
    }
    if (stack.contains(pinning) && !hasDio) {
      stack.remove(pinning);
      notes.add('certificate pinning skipped — it pins the Dio client.');
    }
    // Reports go to the API, or to Firestore under the signed-in user.
    final firestoreModeration =
        stack.contains(firestore) && stack.contains(firebaseAuth);
    if (stack.contains(moderation) && !hasDio && !firestoreModeration) {
      stack.remove(moderation);
      notes.add(
        'report & block skipped — it needs Dio, or Firestore with Firebase '
        'Auth.',
      );
    }
    // Voice and search run on the on-device AI runtime.
    for (final label in [voice, knowledge]) {
      if (stack.contains(label) && !stack.contains(localAi)) {
        stack.remove(label);
        notes.add('"$label" skipped — it needs on-device AI.');
      }
    }
    return notes;
  }
}

/// The options every preset below starts from: the router, CI, proportional
/// scaling and the agent guide.
const _presetBase = {
  InitOptions.router,
  InitOptions.workflows,
  InitOptions.moAdapt,
  InitOptions.agents,
};

/// Every preset the "Project type" question offers after "Let me decide".
final initPresets = <InitPreset>[
  InitPreset(
    slug: 'fintech',
    name: 'FinTech / banking',
    description:
        'Biometrics on sensitive actions, a forced-update gate, no offline '
        'use: REST with tokens in secure storage.',
    selected: {
      ..._presetBase,
      InitOptions.dio,
      InitOptions.authFeature,
      InitOptions.zeroTapSignIn,
      InitOptions.biometricAuth,
      InitOptions.updateGate,
      InitOptions.maintenanceGate,
      InitOptions.featureFlags,
      InitOptions.offlineGate,
      InitOptions.appLifecycle,
      InitOptions.notificationsService,
      InitOptions.launchUrlService,
      InitOptions.debouncerService,
      InitOptions.darkTheme,
      InitOptions.localizations,
      InitOptions.integrity,
      InitOptions.screenSecurity,
      InitOptions.sessionLock,
      InitOptions.pinning,
      InitOptions.onboarding,
    },
    required: {
      InitOptions.authFeature,
      InitOptions.biometricAuth,
      InitOptions.updateGate,
      InitOptions.integrity,
      InitOptions.screenSecurity,
      InitOptions.sessionLock,
    },
  ),
  InitPreset(
    slug: 'ecommerce',
    name: 'E-commerce / marketplace',
    description:
        'Product links that open the app, push for orders, analytics, and '
        'switches for campaigns (Firebase parts need setup).',
    selected: {
      ..._presetBase,
      InitOptions.dio,
      InitOptions.authFeature,
      InitOptions.zeroTapSignIn,
      InitOptions.deepLinks,
      InitOptions.analytics,
      InitOptions.firebaseNotifications,
      InitOptions.featureFlags,
      InitOptions.maintenanceGate,
      InitOptions.updateGate,
      InitOptions.offlineGate,
      InitOptions.appLifecycle,
      InitOptions.launchUrlService,
      InitOptions.debouncerService,
      InitOptions.darkTheme,
      InitOptions.localizations,
      InitOptions.share,
      InitOptions.review,
      InitOptions.onboarding,
    },
    required: {InitOptions.router, InitOptions.deepLinks},
  ),
  InitPreset(
    slug: 'social',
    name: 'Social / community',
    description:
        'Firebase end to end: Auth, Firestore, push, Crashlytics and '
        'Analytics, with photo and file picking and shareable links.',
    selected: {
      ..._presetBase,
      InitOptions.firestore,
      InitOptions.firebaseAuth,
      InitOptions.authFeature,
      InitOptions.crashlytics,
      InitOptions.analytics,
      InitOptions.firebaseNotifications,
      InitOptions.mediaService,
      InitOptions.deepLinks,
      InitOptions.appLifecycle,
      InitOptions.launchUrlService,
      InitOptions.debouncerService,
      InitOptions.darkTheme,
      InitOptions.localizations,
      InitOptions.moderation,
      InitOptions.share,
      InitOptions.review,
      InitOptions.realtime,
      InitOptions.onboarding,
    },
    required: {
      InitOptions.authFeature,
      InitOptions.mediaService,
      InitOptions.moderation,
    },
  ),
  InitPreset(
    slug: 'health',
    name: 'Health / fitness',
    description:
        'Data kept on the device and encrypted at rest, synced when online, '
        'with reminders and biometric unlock.',
    selected: {
      ..._presetBase,
      InitOptions.dio,
      InitOptions.authFeature,
      InitOptions.zeroTapSignIn,
      InitOptions.offlineFirst,
      InitOptions.sync,
      InitOptions.encryptedDb,
      InitOptions.biometricAuth,
      InitOptions.notificationsService,
      InitOptions.appLifecycle,
      InitOptions.updateGate,
      InitOptions.darkTheme,
      InitOptions.localizations,
      InitOptions.health,
      InitOptions.screenSecurity,
      InitOptions.sessionLock,
      InitOptions.onboarding,
    },
    required: {
      InitOptions.offlineFirst,
      InitOptions.encryptedDb,
      InitOptions.notificationsService,
      InitOptions.health,
    },
  ),
  InitPreset(
    slug: 'field',
    name: 'Field service / delivery',
    description:
        'Works without signal: an offline cache with a write queue, photos '
        'for proof, links out to maps and phone.',
    selected: {
      ..._presetBase,
      InitOptions.dio,
      InitOptions.authFeature,
      InitOptions.zeroTapSignIn,
      InitOptions.offlineFirst,
      InitOptions.sync,
      InitOptions.mediaService,
      InitOptions.launchUrlService,
      InitOptions.notificationsService,
      InitOptions.appLifecycle,
      InitOptions.updateGate,
      InitOptions.location,
      InitOptions.scanner,
      InitOptions.signaturePad,
    },
    required: {
      InitOptions.dio,
      InitOptions.offlineFirst,
      InitOptions.sync,
      InitOptions.location,
    },
  ),
  InitPreset(
    slug: 'content',
    name: 'News / media / content',
    description:
        'Articles that open from links and stay readable offline, push for '
        'new stories, analytics (Firebase parts need setup).',
    selected: {
      ..._presetBase,
      InitOptions.dio,
      InitOptions.authFeature,
      InitOptions.zeroTapSignIn,
      InitOptions.offlineFirst,
      InitOptions.deepLinks,
      InitOptions.analytics,
      InitOptions.firebaseNotifications,
      InitOptions.featureFlags,
      InitOptions.updateGate,
      InitOptions.appLifecycle,
      InitOptions.launchUrlService,
      InitOptions.darkTheme,
      InitOptions.localizations,
      InitOptions.share,
      InitOptions.review,
      InitOptions.purchases,
      InitOptions.onboarding,
    },
    required: {InitOptions.router, InitOptions.deepLinks},
  ),
  InitPreset(
    slug: 'local',
    name: 'Personal utility (no backend)',
    description:
        'Everything lives in a local database: no API, no accounts. '
        'Reminders, a dark theme and translations.',
    selected: {
      ..._presetBase,
      InitOptions.offlineFirst,
      InitOptions.notificationsService,
      InitOptions.debouncerService,
      InitOptions.darkTheme,
      InitOptions.localizations,
      InitOptions.review,
      InitOptions.onboarding,
    },
    required: {InitOptions.offlineFirst},
  ),
  InitPreset(
    slug: 'ai',
    name: 'AI assistant (on-device)',
    description:
        'A local Gemma model: private, works offline once downloaded, no API '
        'bill. Conversations kept in a local database; no backend.',
    selected: {
      ..._presetBase,
      InitOptions.localAi,
      // Where features keep their records (a chat history) with no API, so
      // `create feature` starts with the local datasource alone.
      InitOptions.offlineFirst,
      InitOptions.debouncerService,
      InitOptions.darkTheme,
      InitOptions.localizations,
      InitOptions.voice,
      InitOptions.knowledge,
      InitOptions.review,
      InitOptions.onboarding,
    },
    required: {InitOptions.localAi},
  ),
  InitPreset(
    slug: 'mvp',
    name: 'MVP on Firebase',
    description:
        'The least to get a prototype in front of users: Firebase Auth, '
        'Firestore, Crashlytics and Analytics. No CI yet.',
    selected: {
      InitOptions.router,
      InitOptions.moAdapt,
      InitOptions.agents,
      InitOptions.firestore,
      InitOptions.firebaseAuth,
      InitOptions.authFeature,
      InitOptions.crashlytics,
      InitOptions.analytics,
      InitOptions.share,
      InitOptions.review,
    },
    required: {InitOptions.firestore, InitOptions.firebaseAuth},
  ),
];
