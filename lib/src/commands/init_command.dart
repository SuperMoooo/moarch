import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:moarch/src/templates/core/error_templates.dart';
import 'package:moarch/src/templates/core/security_templates.dart';
import 'package:moarch/src/templates/core/services_templates.dart';
import 'package:moarch/src/templates/misc/deep_links_templates.dart';
import 'package:moarch/src/templates/misc/agents_templates.dart';
import 'package:moarch/src/templates/misc/skills_templates.dart';
import 'package:moarch/src/templates/misc/android_templates.dart';
import 'package:moarch/src/templates/misc/dev_templates.dart';
import 'package:moarch/src/templates/misc/docs_templates.dart';
import 'package:moarch/src/templates/misc/offline_docs_templates.dart';
import 'package:moarch/src/templates/misc/project_docs_templates.dart';
import 'package:moarch/src/templates/misc/ios_templates.dart';
import 'package:moarch/src/templates/misc/readme_templates.dart';
import 'package:moarch/src/templates/misc/screenshot_templates.dart';
import 'package:moarch/src/templates/misc/site_templates.dart';
import 'package:moarch/src/templates/misc/workflow_templates.dart';
import 'package:moarch/src/utils/checklist.dart';
import 'package:path/path.dart' as p;

import '../templates/misc/assets_templates.dart';
import '../templates/assets/bundled_fonts.dart';
import '../templates/config/config_templates.dart';
import '../templates/core/analytics_templates.dart';
import '../templates/core/app_info_templates.dart';
import '../templates/core/cache_templates.dart';
import '../templates/core/core_templates.dart';
import '../templates/core/feature_flags_templates.dart';
import '../templates/core/product_templates.dart';
import '../templates/core/sync_templates.dart';
import '../templates/core/zero_tap_templates.dart';
import '../templates/stack_templates.dart';
import '../utils/app_id_utils.dart';
import '../utils/file_utils.dart';
import '../utils/gitignore_utils.dart';
import '../utils/init_presets.dart';
import '../utils/gradle_utils.dart';
import '../utils/kotlin_utils.dart';
import '../utils/manifest_utils.dart';
import '../utils/package_versions.dart';
import '../utils/platform_requirements.dart';
import '../utils/plist_utils.dart';
import '../utils/project_file.dart';
import '../utils/project_manifest.dart';
import '../utils/podfile_utils.dart';
import '../utils/pubspec_utils.dart';
import '../utils/scaffold_catalog.dart';
import '../utils/service_options.dart';
import '../utils/state_management.dart';
import '../utils/swift_utils.dart';
import '../utils/widget_catalog.dart';
import '../version.dart';

// ── State management ──────────────────────────────────────────────────────────
// The first choice, because every state-bearing file below follows it.

const _kRiverpod = 'Riverpod (AsyncNotifier + runAction)';
const _kBloc = 'flutter_bloc (events + Bloc)';

// ── Stack options ─────────────────────────────────────────────────────────────
// Add a new const + ChecklistItem + if block to support a new option.

const _kDio = 'Dio (REST API)';
const _kFirestore = 'Firebase Firestore';
const _kFirebaseAuth = 'Firebase Auth';
const _kCrashlytics = 'Firebase Crashlytics';
const _kAnalytics = 'Firebase Analytics';
const _kMixpanel = 'Mixpanel (beside Firebase Analytics)';
const _kSentry = 'Error reporting (Sentry)';
const _kOfflineFirst = 'Offline-first cache (drift)';
const _kSync = 'Offline sync (outbox + background)';
const _kEncryptedDb = 'Encrypted local database (SQLite3MultipleCiphers)';
const _kLocalAi = 'On-device AI (Gemma 4 via LiteRT-LM)';

// ── Feature options ───────────────────────────────────────────────────────────
// What gets generated into lib/ beyond the bare minimum.

const _kAuthFeature = 'Auth feature (login/register/refresh/logout/delete)';
const _kAppleSignIn = 'Sign in with Apple (REST auth)';
const _kGoogleSignIn = 'Sign in with Google (REST auth)';
const _kZeroTapSignIn = 'Zero-tap sign-in on a new Android phone (REST auth)';
const _kRouter = 'Router (GoRouter)';
const _kWorkflows = 'Workflows (security, tests, build)';
const _kLandingSite = 'Landing page, privacy policy and terms (GitHub Pages)';
const _kStoreScreenshots = 'Store screenshots (Maestro + Fastlane)';
const _kCodePush = 'Code push (Shorebird)';
const _kMediaService = 'Media Service (Image Picker and File Picker)';
const _kLaunchUrlService = 'Url launcher for links';
const _kDebouncerService = 'Debouncer for actions';
const _kAppLifecycle = 'App lifecycle service (revalidate on resume)';
const _kNotificationsService = 'Notifications service';
const _kFirebaseNotifications = 'Firebase push notifications (FCM)';
const _kBiometricAuth = 'Biometric authentication';
const _kMaintenanceGate = 'Maintenance gate (backend kill switch)';
const _kUpdateGate = 'Update gate (backend minimum version)';
const _kFeatureFlags = 'Feature flags (backend switches)';
const _kOfflineGate = 'Offline screen + reconnect hook';
const _kDeepLinks = 'Deep links (App Links + Universal Links)';
const _kDarkTheme = 'Dark theme + theme mode switch';
const _kMoAdapt = 'MoAdapt (proportional UI scaling)';
const _kLocalizations = 'Localization (l10n)';
const _kEasyLocalization = 'Localization (easy_localization)';
const _kAgents = 'AI agent guide (AGENTS.md, CLAUDE.md, skills)';

// ── Security and product features ─────────────────────────────────────────────
// The services among them are `ServiceOptions.all`; these three are not a
// service under lib/core/.

const _kPinning = 'Certificate pinning (Dio)';
const _kOnboarding = 'Onboarding pages (first launch)';
const _kSignaturePad = 'Signature pad';

final _kIntegrity = ServiceOptions.integrity.label;
final _kScreenSecurity = ServiceOptions.screenSecurity.label;
final _kSessionLock = ServiceOptions.sessionLock.label;
final _kModeration = ServiceOptions.moderation.label;
final _kShare = ServiceOptions.share.label;
final _kReview = ServiceOptions.review.label;
final _kAppInfoBackend = ServiceOptions.appInfo.label;
final _kLocation = ServiceOptions.location.label;
final _kScanner = ServiceOptions.scanner.label;
final _kHealth = ServiceOptions.health.label;
final _kPurchases = ServiceOptions.purchases.label;
final _kRealtime = ServiceOptions.realtime.label;
final _kVoice = ServiceOptions.voice.label;
final _kKnowledge = ServiceOptions.knowledge.label;

// ── Presets ───────────────────────────────────────────────────────────────────
// The first question `init` asks: a kind of app, which ticks the checklists
// below for it and locks what that kind of app cannot do without. Every
// option stays visible, so a preset is a starting point, never a hidden
// stack. A preset must survive `reconcileSelection` unchanged
// (test/init_presets_test.dart), so it never relies on a dependency rule to
// fix it up.

/// The options every preset below starts from: the router, CI, proportional
/// scaling and the agent guide.
const _presetBase = {_kRouter, _kWorkflows, _kMoAdapt, _kAgents};

final _presets = <InitPreset>[
  InitPreset(
    slug: 'fintech',
    name: 'FinTech / banking',
    description:
        'Biometrics on sensitive actions, a forced-update gate, no offline '
        'use: REST with tokens in secure storage.',
    selected: {
      ..._presetBase,
      _kDio,
      _kAuthFeature,
      _kZeroTapSignIn,
      _kBiometricAuth,
      _kUpdateGate,
      _kMaintenanceGate,
      _kFeatureFlags,
      _kOfflineGate,
      _kAppLifecycle,
      _kNotificationsService,
      _kLaunchUrlService,
      _kDebouncerService,
      _kDarkTheme,
      _kLocalizations,
      _kIntegrity,
      _kScreenSecurity,
      _kSessionLock,
      _kPinning,
      _kOnboarding,
    },
    required: {
      _kAuthFeature,
      _kBiometricAuth,
      _kUpdateGate,
      _kIntegrity,
      _kScreenSecurity,
      _kSessionLock,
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
      _kDio,
      _kAuthFeature,
      _kZeroTapSignIn,
      _kDeepLinks,
      _kAnalytics,
      _kFirebaseNotifications,
      _kFeatureFlags,
      _kMaintenanceGate,
      _kUpdateGate,
      _kOfflineGate,
      _kAppLifecycle,
      _kLaunchUrlService,
      _kDebouncerService,
      _kDarkTheme,
      _kLocalizations,
      _kShare,
      _kReview,
      _kOnboarding,
    },
    required: {_kRouter, _kDeepLinks},
  ),
  InitPreset(
    slug: 'social',
    name: 'Social / community',
    description:
        'Firebase end to end: Auth, Firestore, push, Crashlytics and '
        'Analytics, with photo and file picking and shareable links.',
    selected: {
      ..._presetBase,
      _kFirestore,
      _kFirebaseAuth,
      _kAuthFeature,
      _kCrashlytics,
      _kAnalytics,
      _kFirebaseNotifications,
      _kMediaService,
      _kDeepLinks,
      _kAppLifecycle,
      _kLaunchUrlService,
      _kDebouncerService,
      _kDarkTheme,
      _kLocalizations,
      _kModeration,
      _kShare,
      _kReview,
      _kRealtime,
      _kOnboarding,
    },
    required: {_kAuthFeature, _kMediaService, _kModeration},
  ),
  InitPreset(
    slug: 'health',
    name: 'Health / fitness',
    description:
        'Data kept on the device and encrypted at rest, synced when online, '
        'with reminders and biometric unlock.',
    selected: {
      ..._presetBase,
      _kDio,
      _kAuthFeature,
      _kZeroTapSignIn,
      _kOfflineFirst,
      _kSync,
      _kEncryptedDb,
      _kBiometricAuth,
      _kNotificationsService,
      _kAppLifecycle,
      _kUpdateGate,
      _kDarkTheme,
      _kLocalizations,
      _kHealth,
      _kScreenSecurity,
      _kSessionLock,
      _kOnboarding,
    },
    required: {_kOfflineFirst, _kEncryptedDb, _kNotificationsService, _kHealth},
  ),
  InitPreset(
    slug: 'field',
    name: 'Field service / delivery',
    description:
        'Works without signal: an offline cache with a write queue, photos '
        'for proof, links out to maps and phone.',
    selected: {
      ..._presetBase,
      _kDio,
      _kAuthFeature,
      _kZeroTapSignIn,
      _kOfflineFirst,
      _kSync,
      _kMediaService,
      _kLaunchUrlService,
      _kNotificationsService,
      _kAppLifecycle,
      _kUpdateGate,
      _kLocation,
      _kScanner,
      _kSignaturePad,
    },
    required: {_kDio, _kOfflineFirst, _kSync, _kLocation},
  ),
  InitPreset(
    slug: 'content',
    name: 'News / media / content',
    description:
        'Articles that open from links and stay readable offline, push for '
        'new stories, analytics (Firebase parts need setup).',
    selected: {
      ..._presetBase,
      _kDio,
      _kAuthFeature,
      _kZeroTapSignIn,
      _kOfflineFirst,
      _kDeepLinks,
      _kAnalytics,
      _kFirebaseNotifications,
      _kFeatureFlags,
      _kUpdateGate,
      _kAppLifecycle,
      _kLaunchUrlService,
      _kDarkTheme,
      _kLocalizations,
      _kShare,
      _kReview,
      _kPurchases,
      _kOnboarding,
    },
    required: {_kRouter, _kDeepLinks},
  ),
  InitPreset(
    slug: 'local',
    name: 'Personal utility (no backend)',
    description:
        'Everything lives in a local database: no API, no accounts. '
        'Reminders, a dark theme and translations.',
    selected: {
      ..._presetBase,
      _kOfflineFirst,
      _kNotificationsService,
      _kDebouncerService,
      _kDarkTheme,
      _kLocalizations,
      _kReview,
      _kOnboarding,
    },
    required: {_kOfflineFirst},
  ),
  InitPreset(
    slug: 'ai',
    name: 'AI assistant (on-device)',
    description:
        'A local Gemma model: private, works offline once downloaded, no API '
        'bill. Conversations kept in a local database; no backend.',
    selected: {
      ..._presetBase,
      _kLocalAi,
      // Where features keep their records (a chat history) with no API, so
      // `create feature` starts with the local datasource alone.
      _kOfflineFirst,
      _kDebouncerService,
      _kDarkTheme,
      _kLocalizations,
      _kVoice,
      _kKnowledge,
      _kReview,
      _kOnboarding,
    },
    required: {_kLocalAi},
  ),
  InitPreset(
    slug: 'mvp',
    name: 'MVP on Firebase',
    description:
        'The least to get a prototype in front of users: Firebase Auth, '
        'Firestore, Crashlytics and Analytics. No CI yet.',
    selected: {
      _kRouter,
      _kMoAdapt,
      _kAgents,
      _kFirestore,
      _kFirebaseAuth,
      _kAuthFeature,
      _kCrashlytics,
      _kAnalytics,
      _kShare,
      _kReview,
    },
    required: {_kFirestore, _kFirebaseAuth},
  ),
];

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
        allowed: [for (final preset in _presets) preset.slug],
        allowedHelp: {for (final preset in _presets) preset.slug: preset.name},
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

  /// Every preset the "Project type" question offers after "Let me decide".
  static List<InitPreset> get presets => _presets;

  /// Applies the rules between checklist options to [stack] in place: what an
  /// option needs is added or the option is dropped, and of two options that
  /// exclude each other one wins. Returns one note per change, for the user.
  static List<String> reconcileSelection(Set<String> stack) {
    final notes = <String>[];
    final firebaseAuthFeature =
        stack.contains(_kAuthFeature) && stack.contains(_kFirebaseAuth);

    // The REST auth feature calls the API through the Dio client and its
    // refresh interceptor, so generating it without Dio would produce broken
    // imports. Firebase Auth needs none of that.
    if (stack.contains(_kAuthFeature) &&
        !stack.contains(_kDio) &&
        !firebaseAuthFeature) {
      stack.add(_kDio);
      notes.add('Dio added — the auth feature depends on it.');
    }

    // The two localization options are mutually exclusive (the checklist
    // enforces this interactively); if both end up selected anyway,
    // easy_localization wins — matching the mainDart template.
    if (stack.contains(_kEasyLocalization) && stack.contains(_kLocalizations)) {
      stack.remove(_kLocalizations);
      notes.add('flutter_localizations dropped — easy_localization selected.');
    }
    // The cache stands without Dio: with no API it is where an offline
    // app's features keep their records (`create feature` with only the
    // local datasource). Firestore features are still not cached, since
    // Firestore keeps its own offline copy.
    //
    // The queue lives in the cache's database, a write lands in the cache
    // before it is sent, and SyncService sends it over Dio.
    if (stack.contains(_kSync) && !stack.contains(_kOfflineFirst)) {
      stack.remove(_kSync);
      notes.add('offline sync skipped — it needs the offline-first cache.');
    }
    if (stack.contains(_kSync) && !stack.contains(_kDio)) {
      stack.remove(_kSync);
      notes.add('offline sync skipped — it sends the queue over Dio.');
    }
    if (stack.contains(_kEncryptedDb) && !stack.contains(_kOfflineFirst)) {
      stack.remove(_kEncryptedDb);
      notes.add(
        'database encryption skipped — there is no database without the '
        'offline-first cache.',
      );
    }
    // The flags are read from the backend the gates read: a document or an
    // endpoint. With neither there is nothing to read them from.
    if (stack.contains(_kFeatureFlags) &&
        !stack.contains(_kDio) &&
        !stack.contains(_kFirestore)) {
      stack.remove(_kFeatureFlags);
      notes.add(
        'feature flags skipped — they are read over Dio or from Firestore.',
      );
    }
    // The same document or endpoint, for the addresses.
    if (stack.contains(_kAppInfoBackend) &&
        !stack.contains(_kDio) &&
        !stack.contains(_kFirestore)) {
      stack.remove(_kAppInfoBackend);
      notes.add(
        'app info from the backend skipped — it is read over Dio or from '
        'Firestore. AppInfo keeps the built-in values.',
      );
    }
    // Both providers sit behind the AnalyticsService that Firebase brings.
    if (stack.contains(_kMixpanel) && !stack.contains(_kAnalytics)) {
      stack.remove(_kMixpanel);
      notes.add('Mixpanel skipped — it needs Firebase Analytics.');
    }
    // An app that works offline has no business covering itself when the
    // connection drops.
    if (stack.contains(_kOfflineFirst) && stack.contains(_kOfflineGate)) {
      stack.remove(_kOfflineGate);
      notes.add(
        'offline screen skipped — the offline-first app keeps working '
        'without a connection.',
      );
    }
    // A link opens a route, so without the router there is nothing to open.
    if (stack.contains(_kDeepLinks) && !stack.contains(_kRouter)) {
      stack.remove(_kDeepLinks);
      notes.add('deep links skipped — they need the router.');
    }
    // The lock counts the time away, which the lifecycle service reports.
    if (stack.contains(_kSessionLock) && !stack.contains(_kAppLifecycle)) {
      stack.add(_kAppLifecycle);
      notes.add(
        'App lifecycle service added — the session lock listens to it.',
      );
    }
    // The backend checks the attestation, and pins apply to the Dio client.
    final dio = stack.contains(_kDio);
    if (stack.contains(_kIntegrity) && !dio) {
      stack.remove(_kIntegrity);
      notes.add('device integrity skipped — the backend checks it over Dio.');
    }
    if (stack.contains(_kPinning) && !dio) {
      stack.remove(_kPinning);
      notes.add('certificate pinning skipped — it pins the Dio client.');
    }
    // Reports go to the API, or to Firestore under the signed-in user.
    final firestoreModeration =
        stack.contains(_kFirestore) && stack.contains(_kFirebaseAuth);
    if (stack.contains(_kModeration) && !dio && !firestoreModeration) {
      stack.remove(_kModeration);
      notes.add(
        'report & block skipped — it needs Dio, or Firestore with Firebase '
        'Auth.',
      );
    }
    // Voice and search run on the on-device AI runtime.
    for (final label in [_kVoice, _kKnowledge]) {
      if (stack.contains(label) && !stack.contains(_kLocalAi)) {
        stack.remove(label);
        notes.add('"$label" skipped — it needs on-device AI.');
      }
    }
    return notes;
  }

  @override
  String get name => 'init';

  @override
  String get description => 'Scaffold a full Flutter project structure.';

  @override
  Future<int> run() async {
    final targetPath = argResults?['path'] as String? ?? '.';
    final libPath = p.join(p.absolute(targetPath), 'lib');
    final skipChecklist = argResults?['all'] as bool? ?? false;
    final dryRun = argResults?['dry-run'] as bool? ?? false;
    final presetFlag = argResults?['preset'] as String?;
    if (skipChecklist && presetFlag != null) {
      throw UsageException(
        '--all and --preset both choose the options; pass one of them.',
        usage,
      );
    }

    _logger.info('');
    _logger.info('🧱 moarch — Initializing project...');
    _logger.info('');

    // ── Stack checklist ───────────────────────────────────────────────────────
    // What backend/networking does this project use?

    late Set<String> stack;
    // Riverpod unless told otherwise — the stack every project scaffolded
    // before this option existed uses.
    final stateFlag = argResults?['state'] as String?;
    var stateManagement = stateFlag == 'bloc'
        ? StateManagement.bloc
        : StateManagement.riverpod;

    if (skipChecklist) {
      stack = {
        _kDio,
        _kAuthFeature,
        _kZeroTapSignIn,
        _kRouter,
        _kWorkflows,
        _kMediaService,
        _kLaunchUrlService,
        _kDebouncerService,
        _kNotificationsService,
        _kBiometricAuth,
        _kMaintenanceGate,
        _kUpdateGate,
        _kOfflineGate,
        _kDeepLinks,
        _kAppLifecycle,
        _kMoAdapt,
        _kDarkTheme,
        _kLocalizations,
        _kAgents,
      };
    } else {
      try {
        // Asked before anything else: it only pre-ticks and locks what the
        // checklists below offer, so it is answered once, up front.
        InitPreset? preset;
        if (presetFlag != null) {
          preset = _presets.firstWhere((each) => each.slug == presetFlag);
        } else {
          final choice = Checklist.chooseOne(
            title: '  Project type:',
            items: [
              const ChecklistItem(
                'Let me decide',
                description:
                    'The usual defaults; tick everything yourself below.',
              ),
              for (final each in _presets)
                ChecklistItem(each.name, description: each.description),
            ],
          );
          preset = choice == 0 ? null : _presets[choice - 1];
        }
        final preselected = preset?.selected;
        final locked = preset?.required ?? const <String>{};
        final lockedReason = preset == null
            ? 'required'
            : 'required by ${preset.name}';

        // Asked first, and on its own: it decides the shape of every
        // state-bearing file the two checklists below select. Skipped when
        // --state already answered it.
        if (stateFlag == null) {
          final stateChoice = Checklist.prompt(
            title: '  State management:',
            items: [
              const ChecklistItem(
                _kRiverpod,
                defaultOn: true,
                description:
                    'An AsyncNotifier + runAction per feature, over a '
                    'get_it service locator.',
                excludes: {_kBloc},
              ),
              const ChecklistItem(
                _kBloc,
                defaultOn: false,
                description:
                    'A sealed event family and a Bloc per feature, '
                    'over the same get_it locator. Adds bloc_lint.',
                excludes: {_kRiverpod},
              ),
            ],
          );
          // Neither ticked is not a third stack — it is the default.
          stateManagement = stateChoice.contains(_kBloc)
              ? StateManagement.bloc
              : StateManagement.riverpod;
        }

        stack = Checklist.prompt(
          title: '  Backend / networking:',
          preselected: preselected,
          locked: locked,
          lockedReason: lockedReason,
          items: [
            const ChecklistItem(
              _kDio,
              defaultOn: true,
              description:
                  'REST client with retry + secure-storage auth interceptor.',
            ),
            const ChecklistItem(
              _kFirestore,
              defaultOn: false,
              description:
                  'Cloud Firestore provider (requires Firebase setup).',
            ),
            const ChecklistItem(
              _kFirebaseAuth,
              defaultOn: false,
              description: 'FirebaseAuth provider (requires Firebase setup).',
            ),
            const ChecklistItem(
              _kCrashlytics,
              defaultOn: false,
              description:
                  'Crash reporting wired into the error handlers (requires Firebase setup).',
            ),
            const ChecklistItem(
              _kSentry,
              defaultOn: false,
              description:
                  'Errors to Sentry from release builds, each tagged with the '
                  'request ID the backend logged it under (SENTRY_DSN at build '
                  'time; no Firebase needed).',
            ),
            const ChecklistItem(
              _kAnalytics,
              defaultOn: false,
              description:
                  'Events and screen views through an AnalyticsService, '
                  'collected once the user agrees (requires Firebase setup).',
            ),
            const ChecklistItem(
              _kMixpanel,
              defaultOn: false,
              description:
                  'The same events to Mixpanel as well (needs Firebase '
                  'Analytics; MIXPANEL_TOKEN at build time).',
            ),
            const ChecklistItem(
              _kOfflineFirst,
              defaultOn: false,
              description:
                  'A drift database: REST features cache into it and read '
                  'it offline; without an API, features keep their records '
                  'in it.',
            ),
            const ChecklistItem(
              _kSync,
              defaultOn: false,
              description:
                  'Writes land in the cache at once and are queued; sent on '
                  'reconnect, resume and every ~15 min in the background '
                  '(needs Dio and the cache above).',
            ),
            const ChecklistItem(
              _kEncryptedDb,
              defaultOn: false,
              description:
                  'The cache (and the queue) encrypted at rest, with a key '
                  'kept in the Keychain / Keystore (needs the cache above).',
            ),
            const ChecklistItem(
              _kLocalAi,
              defaultOn: false,
              description:
                  'An LlmService running Gemma 4 E2B on the device through '
                  'flutter_edge_ai, downloaded on first run (~2.6 GB). '
                  'Raises Android minSdk to 30.',
            ),
          ],
        );

        // ── Feature checklist ─────────────────────────────────────────────────
        // What extra files do you want generated?
        final features = Checklist.prompt(
          title: '  What to generate:',
          preselected: preselected,
          locked: locked,
          lockedReason: lockedReason,
          items: [
            const ChecklistItem(
              _kAuthFeature,
              defaultOn: true,
              description:
                  'Follows the backend above: Firebase Auth (email/password + Google) '
                  'when selected, otherwise REST with tokens in secure storage.',
            ),
            const ChecklistItem(
              _kAppleSignIn,
              defaultOn: false,
              description:
                  'For the REST auth feature: the Apple sheet, then its '
                  'identity token POSTed to /auth/apple. Your backend verifies '
                  'it. (Firebase auth always has Apple sign-in.)',
            ),
            const ChecklistItem(
              _kGoogleSignIn,
              defaultOn: false,
              description:
                  'For the REST auth feature: the Google sheet, then its '
                  'ID token POSTed to /auth/google. Your backend verifies '
                  'it. (Firebase auth always has Google sign-in.)',
            ),
            const ChecklistItem(
              _kZeroTapSignIn,
              defaultOn: true,
              description:
                  'For the REST auth feature: a new Android phone opens signed '
                  'in. Google Play requires it from April 2027 of every app '
                  'with sign-in, except permanently private ones. Your backend '
                  'needs four endpoints (docs/AUTH.md).',
            ),
            const ChecklistItem(
              _kRouter,
              defaultOn: true,
              description: 'GoRouter with an auth-aware redirect.',
            ),
            const ChecklistItem(
              _kWorkflows,
              defaultOn: true,
              description:
                  'GitHub Actions: CI, a supply-chain report, and signed '
                  'iOS and Android builds uploaded to TestFlight and Google '
                  "Play's internal track.",
            ),
            const ChecklistItem(
              _kLandingSite,
              defaultOn: false,
              description:
                  'Drafts of the pages both stores ask for, in site/, and a '
                  'workflow that publishes them. Leave it off when a web '
                  'team makes them.',
            ),
            const ChecklistItem(
              _kStoreScreenshots,
              defaultOn: false,
              description:
                  'A flow that takes the store screenshots on your '
                  'emulator or simulator, and lanes that upload them.',
            ),
            const ChecklistItem(
              _kCodePush,
              defaultOn: false,
              description:
                  'Dart fixes sent without a store review: a workflow for '
                  'Android and a guide (needs a Shorebird account).',
            ),
            const ChecklistItem(
              _kMediaService,
              defaultOn: false,
              description: 'Image/file picker with permission handling.',
            ),
            const ChecklistItem(
              _kLaunchUrlService,
              defaultOn: false,
              description: 'Open external links/URLs.',
            ),
            ChecklistItem(
              _kDebouncerService,
              defaultOn: false,
              // A bloc debounces what reaches it with an EventTransformer, so
              // this service is only the widget-level timer there — worth
              // saying, or it reads as the way to debounce a search.
              description: stateManagement.isBloc
                  ? 'Debounce rapid callbacks in widgets (e.g. filtering a '
                        'local list). Events reaching a bloc debounce in an '
                        'EventTransformer instead.'
                  : 'Debounce rapid user actions (e.g. search input).',
            ),
            const ChecklistItem(
              _kNotificationsService,
              defaultOn: false,
              description: 'Local push notifications.',
            ),
            const ChecklistItem(
              _kAppLifecycle,
              defaultOn: false,
              description:
                  'Foreground/background as streams, so blocs and '
                  'notifiers can re-read what went stale while the app was '
                  'away (e.g. after a push).',
            ),
            const ChecklistItem(
              _kFirebaseNotifications,
              defaultOn: false,
              description:
                  'Remote push notifications via Firebase Cloud Messaging (requires Firebase setup).',
            ),
            const ChecklistItem(
              _kBiometricAuth,
              defaultOn: false,
              description:
                  'Face ID / fingerprint via local_auth, wired into AppButton through beforePressed.',
            ),
            const ChecklistItem(
              _kMaintenanceGate,
              defaultOn: false,
              description:
                  'Empties the app while a backend flag says maintenance; '
                  'fails open if the flag cannot be read.',
            ),
            const ChecklistItem(
              _kUpdateGate,
              defaultOn: false,
              description:
                  'Replaces the app with an "update required" screen '
                  'while the installed version is below a backend minimum; '
                  'fails open if it cannot be read.',
            ),
            const ChecklistItem(
              _kFeatureFlags,
              defaultOn: false,
              description:
                  'Typed switches read from the backend (the gates\' '
                  'source: Firestore or a REST endpoint), with defaults '
                  'while it cannot be read.',
            ),
            const ChecklistItem(
              _kOfflineGate,
              defaultOn: false,
              description:
                  'Covers the app with an offline screen while there is no '
                  'connection (the app stays mounted underneath), and a hook '
                  'in main.dart that runs when it comes back — for a sync.',
            ),
            const ChecklistItem(
              _kDeepLinks,
              defaultOn: false,
              description:
                  'https links open the app on the matching route (needs the '
                  'router): the Android intent filter, and docs/DEEP_LINKS.md '
                  'for the iOS capability and the files your domain hosts.',
            ),
            const ChecklistItem(
              _kMoAdapt,
              defaultOn: true,
              description:
                  'Wraps the app so every fixed dimension scales '
                  'proportionally to the screen from a 390×844 design frame.',
            ),
            const ChecklistItem(
              _kDarkTheme,
              defaultOn: false,
              description:
                  'A dark half for AppDesign and AppTheme, and the user\'s '
                  'light / dark / system choice saved across launches '
                  '(PreferencesService). Off leaves one brand theme and no '
                  'switch; add both later with `moarch create theme --dark`.',
            ),
            const ChecklistItem(
              _kLocalizations,
              defaultOn: false,
              description:
                  'l10n scaffolding with English + Portuguese .arb files.',
              excludes: {_kEasyLocalization},
            ),
            const ChecklistItem(
              _kEasyLocalization,
              defaultOn: false,
              description:
                  'easy_localization with English + Portuguese JSON files in assets/translations.',
              excludes: {_kLocalizations},
            ),
            const ChecklistItem(
              _kAgents,
              defaultOn: true,
              description:
                  "The project's rules and step-by-step skills for coding "
                  'agents — Codex, Cursor, Copilot, Gemini and Claude Code.',
            ),
          ],
        );

        final security = Checklist.prompt(
          title: '  Security:',
          preselected: preselected,
          locked: locked,
          lockedReason: lockedReason,
          items: [
            for (final option in ServiceOptions.all)
              if (option.list == ServiceList.security)
                ChecklistItem(
                  option.label,
                  defaultOn: false,
                  description: option.description,
                ),
            const ChecklistItem(
              _kPinning,
              defaultOn: false,
              description:
                  'The Dio client accepts only the server certificates you '
                  'list in core/network/certificate_pins.dart (needs Dio).',
            ),
          ],
        );

        final product = Checklist.prompt(
          title: '  Product features:',
          preselected: preselected,
          locked: locked,
          lockedReason: lockedReason,
          items: [
            const ChecklistItem(
              _kOnboarding,
              defaultOn: false,
              description:
                  'First-launch pages over the app until they are finished '
                  'once (OnboardingGate, saved in PreferencesService).',
            ),
            for (final option in ServiceOptions.all)
              if (option.list == ServiceList.features)
                ChecklistItem(
                  option.label,
                  defaultOn: false,
                  description: option.description,
                ),
            const ChecklistItem(
              _kSignaturePad,
              defaultOn: false,
              description:
                  'AppSignaturePad in the UI kit: sign with a finger, export '
                  'a PNG.',
            ),
          ],
        );

        stack = {...stack, ...features, ...security, ...product};
      } on ChecklistCancelled {
        _logger.info('Cancelled — nothing was generated.');
        return 0;
      }
    }

    // Which backend the auth feature is generated against. Firebase Auth wins
    // when both are selected: it is the more specific choice — a project can
    // still use Dio for everything else.
    final firebaseAuthFeature =
        stack.contains(_kAuthFeature) && stack.contains(_kFirebaseAuth);

    if (firebaseAuthFeature && stack.contains(_kDio)) {
      _logger.info(
        '  Note: the auth feature is generated against Firebase Auth.',
      );
    }

    for (final note in reconcileSelection(stack)) {
      _logger.info('  Note: $note');
    }

    // Every state-bearing template goes through this rather than through the
    // riverpod/ or bloc/ folder directly.
    final templates = StackTemplates(stateManagement);

    final unreadable = _unreadableFilesIn(
      p.absolute(targetPath),
      readsGoogleServices: _googleSignIn(stack),
      readsIosId:
          stack.contains(_kDeepLinks) || stack.contains(_kStoreScreenshots),
    );
    if (unreadable.isNotEmpty) {
      _logger.err('Nothing was written: moarch cannot read these files.');
      for (final file in unreadable.all) {
        _logger.err('    ${file.describeIn(p.absolute(targetPath))}');
      }
      return 1;
    }

    final progress = _logger.progress(
      dryRun ? 'Previewing structure' : 'Creating structure',
    );

    // Records the stack and a hash of every file written, so `moarch update`
    // can later tell an untouched generated file from one the user edited.
    // The state management goes in as a checklist entry so the record reads
    // as what was chosen, though every command re-detects it from pubspec.
    //
    // A project that already has one keeps its records and the version it was
    // generated with: init only writes what is missing, so replacing the
    // manifest would make `update` forget every file it vouched for.
    final earlier = ProjectManifest.load(p.absolute(targetPath));
    final manifest = ProjectManifest(
      version: packageVersion,
      generatedAt: DateTime.now(),
      generatedWith: earlier?.generatedWith,
      files: earlier?.files,
      stack: [...stack, stateManagement.isBloc ? _kBloc : _kRiverpod]..sort(),
    );

    FileUtils.beginSession(
      dryRun: dryRun,
      manifest: manifest,
      projectRoot: p.absolute(targetPath),
    );

    final pubspecFile = File(p.join(p.absolute(targetPath), 'pubspec.yaml'));
    final pubspecExisted = pubspecFile.existsSync();
    final pubspecBackup = pubspecExisted
        ? await pubspecFile.readAsString()
        : null;

    // analysis_options.yaml is the one file FileUtils overwrites rather than
    // skips, so it needs a backup like the platform files below.
    final analysisOptionsFile = File(
      p.join(p.absolute(targetPath), 'analysis_options.yaml'),
    );
    final analysisOptionsBackup = analysisOptionsFile.existsSync()
        ? await analysisOptionsFile.readAsString()
        : null;

    final infoPlistFile = File(
      p.join(p.absolute(targetPath), 'ios', 'Runner', 'Info.plist'),
    );
    final infoPlistBackup = infoPlistFile.existsSync()
        ? await infoPlistFile.readAsString()
        : null;

    final appDelegateFile = File(
      p.join(p.absolute(targetPath), 'ios', 'Runner', 'AppDelegate.swift'),
    );
    final appDelegateBackup = appDelegateFile.existsSync()
        ? await appDelegateFile.readAsString()
        : null;

    final podfileFile = File(p.join(p.absolute(targetPath), 'ios', 'Podfile'));
    final podfileBackup = podfileFile.existsSync()
        ? await podfileFile.readAsString()
        : null;

    final buildGradleFile = File(
      p.join(p.absolute(targetPath), 'android', 'app', 'build.gradle.kts'),
    );
    final buildGradleBackup = buildGradleFile.existsSync()
        ? await buildGradleFile.readAsString()
        : null;

    final androidManifestFile = File(
      p.join(
        p.absolute(targetPath),
        'android',
        'app',
        'src',
        'main',
        'AndroidManifest.xml',
      ),
    );
    final androidManifestBackup = androidManifestFile.existsSync()
        ? await androidManifestFile.readAsString()
        : null;

    // MainActivity.kt sits under a package-name folder that varies per
    // project, so it can't be addressed by a fixed path like the files above.
    final mainActivityFile = AppIdUtils.findMainActivity(
      p.absolute(targetPath),
    );
    final mainActivityBackup =
        mainActivityFile != null && mainActivityFile.existsSync()
        ? await mainActivityFile.readAsString()
        : null;

    // Every constraint comes from `PackageVersions`, one table bumped per
    // moarch release. Not `any`: the templates are written against a specific
    // API, and an unconstrained entry lets the next `pub get` walk a project
    // onto a major release nobody asked for.
    final defaultDependencies = <String>[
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
      if (stack.contains(_kRouter)) PackageVersions.entry('go_router'),
      if (stack.contains(_kDio)) PackageVersions.entry('dio'),
      if (stack.contains(_kDio)) PackageVersions.entry('dio_smart_retry'),
      if (stack.contains(_kOfflineFirst)) PackageVersions.entry('drift'),
      if (stack.contains(_kOfflineFirst))
        PackageVersions.entry('drift_flutter'),
      if (stack.contains(_kSync)) PackageVersions.entry('workmanager'),
      if (stack.contains(_kEncryptedDb)) PackageVersions.entry('path_provider'),
      PackageVersions.entry('flutter_secure_storage'),
      if (_wantsPreferences(stack)) PackageVersions.entry('shared_preferences'),
      if (stack.contains(_kPinning)) PackageVersions.entry('crypto'),
      for (final option in _services(stack))
        for (final package in option.packages) PackageVersions.entry(package),
      if (_usesFirebase(stack)) PackageVersions.entry('firebase_core'),
      if (stack.contains(_kFirebaseNotifications))
        PackageVersions.entry('firebase_messaging'),
      if (stack.contains(_kCrashlytics))
        PackageVersions.entry('firebase_crashlytics'),
      if (stack.contains(_kAnalytics))
        PackageVersions.entry('firebase_analytics'),
      if (stack.contains(_kMixpanel)) PackageVersions.entry('mixpanel_flutter'),
      if (stack.contains(_kSentry)) PackageVersions.entry('sentry_flutter'),
      if (stack.contains(_kSentry) && stack.contains(_kDio))
        PackageVersions.entry('sentry_dio'),
      if (stack.contains(_kFirebaseAuth))
        PackageVersions.entry('firebase_auth'),
      if (stack.contains(_kFirestore)) PackageVersions.entry('cloud_firestore'),
      if (firebaseAuthFeature || _restGoogleSignIn(stack))
        PackageVersions.entry('google_sign_in'),
      if (_restAppleSignIn(stack)) PackageVersions.entry('sign_in_with_apple'),
      if (stack.contains(_kMediaService)) PackageVersions.entry('file_picker'),
      if (stack.contains(_kMediaService)) PackageVersions.entry('image_picker'),
      PackageVersions.entry('permission_handler'),
      // The update gate opens the store and the consent question the privacy
      // policy, whether or not the links service was picked.
      if (stack.contains(_kLaunchUrlService) ||
          stack.contains(_kUpdateGate) ||
          stack.contains(_kAnalytics))
        PackageVersions.entry('url_launcher'),
      if (stack.contains(_kUpdateGate))
        PackageVersions.entry('package_info_plus'),
      if (stack.contains(_kNotificationsService))
        PackageVersions.entry('flutter_local_notifications'),
      if (stack.contains(_kNotificationsService))
        PackageVersions.entry('timezone'),
      if (stack.contains(_kBiometricAuth)) PackageVersions.entry('local_auth'),
      if (stack.contains(_kBiometricAuth))
        PackageVersions.entry('local_auth_android'),
      if (stack.contains(_kBiometricAuth))
        PackageVersions.entry('local_auth_darwin'),
      if (stack.contains(_kLocalAi)) PackageVersions.entry('flutter_edge_ai'),
      if (stack.contains(_kLocalAi))
        PackageVersions.entry('flutter_edge_ai_litertlm'),
      if (stack.contains(_kLocalizations))
        'flutter_localizations:\n    sdk: flutter',
      if (stack.contains(_kEasyLocalization))
        PackageVersions.entry('easy_localization'),
    ];

    // Two options can need one package (path_provider): declare it once.
    final dependencies = {...defaultDependencies}.toList();

    final devDependencies = <String>[
      PackageVersions.entry('build_runner'),
      PackageVersions.entry('envied_generator'),
      // What writes the model classes' other half. Nothing in
      // `lib/` analyzes until these have run once — see the README's
      // getting-started steps and the CI workflow, which both run
      // `build_runner build` before `analyze`.
      PackageVersions.entry('freezed'),
      PackageVersions.entry('json_serializable'),
      // The database's generator; `build_runner` runs it with the others.
      if (stack.contains(_kOfflineFirst)) PackageVersions.entry('drift_dev'),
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

    // False when a main.dart the developer wrote was left in place, which is
    // the one case they have to wire ProviderScope up themselves.
    var wroteMainDart = false;

    try {
      await _buildCore(libPath, stack, templates);
      await _buildConfig(libPath, stack, templates);
      await _buildShared(libPath, stack, stateManagement);
      await FileUtils.createDir(p.join(libPath, 'features'));
      if (stack.contains(_kAuthFeature)) {
        if (firebaseAuthFeature) {
          await _buildFirebaseAuthFeature(
            libPath,
            templates,
            withFirestore: stack.contains(_kFirestore),
            withPushNotifications: stack.contains(_kFirebaseNotifications),
            withLocalCache: stack.contains(_kOfflineFirst),
          );
        } else {
          await _buildAuthFeature(
            libPath,
            templates,
            withPushNotifications: stack.contains(_kFirebaseNotifications),
            withLocalCache: stack.contains(_kOfflineFirst),
            withAppleSignIn: _restAppleSignIn(stack),
            withGoogleSignIn: _restGoogleSignIn(stack),
            withZeroTapSignIn: _zeroTapSignIn(stack),
          );
        }
      }
      final testPath = p.join(p.absolute(targetPath), 'test');
      await FileUtils.createDir(testPath);
      await FileUtils.createDir(p.join(testPath, 'unit'));
      await FileUtils.createDir(p.join(testPath, 'integration'));

      // The counter test pumps the demo main.dart replaced just below, so it
      // would fail to compile the moment the scaffold lands. Only that test is
      // replaced — a test the developer wrote is left alone.
      await FileUtils.writeFile(
        p.join(testPath, 'widget_test.dart'),
        DevTemplates.widgetTest(),
        overwriteWhen: _isFlutterCounterTest,
      );

      // `flutter create` always leaves a main.dart behind and existing files
      // are never clobbered, so the counter demo is replaced explicitly.
      // Anything the developer wrote is left alone.
      wroteMainDart = await FileUtils.writeFile(
        p.join(libPath, 'main.dart'),
        templates.mainDart(
          withRouter: stack.contains(_kRouter),
          withLocalization: stack.contains(_kLocalizations),
          withEasyLocalization: stack.contains(_kEasyLocalization),
          withNotificationsService: stack.contains(_kNotificationsService),
          withFirebaseNotifications: stack.contains(_kFirebaseNotifications),
          withCrashlytics: stack.contains(_kCrashlytics),
          withSentry: stack.contains(_kSentry),
          // Firestore and Firebase Auth are read through providers the app
          // touches on its first frame, so Firebase has to be up by then.
          withFirebase:
              stack.contains(_kFirestore) ||
              stack.contains(_kFirebaseAuth) ||
              stack.contains(_kCrashlytics) ||
              stack.contains(_kAnalytics),
          withMaintenanceGate: stack.contains(_kMaintenanceGate),
          withUpdateGate: stack.contains(_kUpdateGate),
          withOnboarding: stack.contains(_kOnboarding),
          withAnalyticsConsent: stack.contains(_kAnalytics),
          withMoAdapt: stack.contains(_kMoAdapt),
          withDarkTheme: stack.contains(_kDarkTheme),
          withThemeMode: stack.contains(_kDarkTheme),
          withOfflineGate: stack.contains(_kOfflineGate),
          withAuthFeature: stack.contains(_kAuthFeature),
          withBlocObserver: templates.hasBlocObserver,
          withSync: stack.contains(_kSync),
        ),
        overwriteWhen: _isFlutterCounterDemo,
      );

      await FileUtils.writeFile(
        p.join(p.absolute(targetPath), '.fvmrc'),
        DevTemplates.fvmrc(),
      );
      await FileUtils.writeFile(
        p.join(p.absolute(targetPath), '.env'),
        'BASE_URL=\n',
      );

      // The committed half of the pair. `.env` itself is gitignored, so
      // without this a fresh clone has no `.env` at all and `build_runner`
      // fails on `app_env.dart` before the new developer can run anything.
      // This one is tracked, holds no values, and says what to fill in.
      await FileUtils.writeFile(
        p.join(p.absolute(targetPath), '.env.example'),
        '# Copy to `.env` and fill in. `.env` is gitignored; this file is not,\n'
        '# so keep it free of real values and add a line here whenever you add\n'
        '# an @EnviedField to lib/config/env/app_env.dart.\n'
        'BASE_URL=\n',
      );

      // The editor side of the .fvmrc above: without dart.flutterSdkPath the
      // extension runs whatever Flutter is on PATH, which is the version the
      // pin exists to stop using. An existing .vscode/ is left alone.
      await FileUtils.writeFile(
        p.join(p.absolute(targetPath), '.vscode', 'settings.json'),
        DevTemplates.vscodeSettings(),
      );
      await FileUtils.writeFile(
        p.join(p.absolute(targetPath), '.vscode', 'launch.json'),
        DevTemplates.vscodeLaunch(),
      );

      await FileUtils.writeFile(
        p.join(p.absolute(targetPath), 'flutter_native_splash.yaml'),
        DevTemplates.nativeSplash(),
      );
      await FileUtils.writeFile(
        p.join(p.absolute(targetPath), 'flutter_launcher_icons.yaml'),
        DevTemplates.launcherIcons(),
      );

      // How the model generators are configured — see
      // [DevTemplates.buildYaml] for why the one option in it is load-bearing.
      await FileUtils.writeFile(
        p.join(p.absolute(targetPath), 'build.yaml'),
        DevTemplates.buildYaml(withDrift: stack.contains(_kOfflineFirst)),
      );

      await FileUtils.writeFile(
        p.join(p.absolute(targetPath), 'analysis_options.yaml'),
        DevTemplates.analysisOptions(stateManagement: stateManagement),
      );

      // The one generated document aimed at a person rather than a task: what
      // the project is, how to run it, how the layers fit together, where the
      // rest of docs/ picks up. `flutter create` always leaves its own README
      // behind and existing files are never clobbered, so — as with main.dart
      // above — the stock one is replaced explicitly and anything the team
      // wrote is left alone.
      //
      // Flavors are set up later, by `moarch create flavors`, so the flavor
      // list is empty here and the section generates as the setup walkthrough.
      // `moarch update readme` re-reads flavorizr.yaml and rewrites it with
      // the real flavors once they exist.
      final docsOptions = DocsOptions(
        projectName: ScaffoldContext.detect(p.absolute(targetPath)).projectName,
        stateManagement: stateManagement,
        withDio: stack.contains(_kDio),
        withRouter: stack.contains(_kRouter),
        withAuthFeature: stack.contains(_kAuthFeature),
        withFirebaseAuthFeature: firebaseAuthFeature,
        withFirebase: _usesFirebase(stack),
        withFirestore: stack.contains(_kFirestore),
        withCrashlytics: stack.contains(_kCrashlytics),
        withSentry: stack.contains(_kSentry),
        withRequestId: stack.contains(_kDio),
        withAnalytics: stack.contains(_kAnalytics),
        withFirebaseNotifications: stack.contains(_kFirebaseNotifications),
        withNotifications: stack.contains(_kNotificationsService),
        withLocalization: stack.contains(_kLocalizations),
        withEasyLocalization: stack.contains(_kEasyLocalization),
        withBiometric: stack.contains(_kBiometricAuth),
        withLlm: stack.contains(_kLocalAi),
        withDarkTheme: stack.contains(_kDarkTheme),
        withThemeMode: stack.contains(_kDarkTheme),
        withMoAdapt: stack.contains(_kMoAdapt),
        withWorkflows: stack.contains(_kWorkflows),
        withLocalCache: stack.contains(_kOfflineFirst),
        withSync: stack.contains(_kSync),
        withOfflineGate: stack.contains(_kOfflineGate),
        withDeepLinks: stack.contains(_kDeepLinks),
        withMaintenanceGate: stack.contains(_kMaintenanceGate),
        withUpdateGate: stack.contains(_kUpdateGate),
        withMediaService: stack.contains(_kMediaService),
        withUrlService: stack.contains(_kLaunchUrlService),
        withDebouncer: stack.contains(_kDebouncerService),
        withAppLifecycle: stack.contains(_kAppLifecycle),
        withPreferences: _wantsPreferences(stack),
        withAppleSignIn: _appleSignIn(stack),
        withZeroTapSignIn: _zeroTapSignIn(stack),
        withMixpanel: stack.contains(_kMixpanel),
        withAppInfo: true,
        withAndroidWorkflow: stack.contains(_kWorkflows),
        withLandingSite: stack.contains(_kLandingSite),
        withStoreScreenshots: stack.contains(_kStoreScreenshots),
        withCodePush: stack.contains(_kCodePush),
        services: {for (final option in _services(stack)) option.name},
      );
      await FileUtils.writeFile(
        p.join(p.absolute(targetPath), 'README.md'),
        ReadmeTemplates.projectReadme(docsOptions),
        overwriteWhen: _isFlutterStockReadme,
      );

      // One guide per topic the project has, from the same table the README
      // links them from.
      for (final doc in ProjectDocsTemplates.written) {
        if (!doc.applies(docsOptions)) continue;
        await FileUtils.writeFile(
          p.joinAll([p.absolute(targetPath), ...p.posix.split(doc.path)]),
          doc.render!(docsOptions),
        );
      }

      // The same project described for coding agents: rules rather than
      // reasons, and the commands that prove a change is done. CLAUDE.md is
      // only an import of it, so the two cannot disagree.
      if (stack.contains(_kAgents)) {
        await FileUtils.writeFile(
          p.join(p.absolute(targetPath), 'AGENTS.md'),
          AgentsTemplates.agentsMd(
            projectName: ScaffoldContext.detect(
              p.absolute(targetPath),
            ).projectName,
            stateManagement: stateManagement,
            withDio: stack.contains(_kDio),
            withFirebase:
                stack.contains(_kFirestore) || stack.contains(_kFirebaseAuth),
            withRouter: stack.contains(_kRouter),
            withAuthFeature: stack.contains(_kAuthFeature),
            withDarkTheme: stack.contains(_kDarkTheme),
            withThemeMode: stack.contains(_kDarkTheme),
            withDeepLinks: stack.contains(_kDeepLinks),
            withOfflineGate: stack.contains(_kOfflineGate),
            withLocalCache: stack.contains(_kOfflineFirst),
            withSync: stack.contains(_kSync),
            withLocalization: stack.contains(_kLocalizations),
            withEasyLocalization: stack.contains(_kEasyLocalization),
            withFeatureModule: true,
            withSkills: true,
            withAppInfo: true,
            withDartMcp: true,
            withEncryptedDatabase: stack.contains(_kEncryptedDb),
            withAnalytics: stack.contains(_kAnalytics),
            withFeatureFlags: stack.contains(_kFeatureFlags),
            withZeroTapSignIn: _zeroTapSignIn(stack),
          ),
        );
        await FileUtils.writeFile(
          p.join(p.absolute(targetPath), 'CLAUDE.md'),
          AgentsTemplates.claudeMd(),
        );

        // The procedures behind the rules: one body per skill in
        // .agents/skills/, which every agent but Claude Code reads, and a
        // pointer to it in .claude/skills/, which is all Claude Code reads.
        final skillOptions = SkillOptions(
          stateManagement: stateManagement,
          withDio: stack.contains(_kDio),
          withFirestore: stack.contains(_kFirestore),
          withRouter: stack.contains(_kRouter),
          withLocalization: stack.contains(_kLocalizations),
          withEasyLocalization: stack.contains(_kEasyLocalization),
          withDarkTheme: stack.contains(_kDarkTheme),
          withWorkflows: stack.contains(_kWorkflows),
          blocConcurrency: stateManagement.isBloc,
          withLocalCache: stack.contains(_kOfflineFirst),
          withSync: stack.contains(_kSync),
          withDartMcp: true,
        );
        String at(String path) =>
            p.joinAll([p.absolute(targetPath), ...p.posix.split(path)]);
        for (final skill in SkillsTemplates.forProject(withApiClient: false)) {
          await FileUtils.writeFile(
            at(skill.agentsPath),
            SkillsTemplates.skill(skill, skillOptions),
          );
          await FileUtils.writeFile(
            at(skill.claudePath),
            SkillsTemplates.claudeSkill(skill),
          );
        }
        await FileUtils.writeFile(
          at('.claude/settings.json'),
          SkillsTemplates.claudeSettings(bloc: stateManagement.isBloc),
        );
        await FileUtils.writeFile(
          at('.gemini/settings.json'),
          SkillsTemplates.geminiSettings(),
        );
        await FileUtils.writeFile(at('.mcp.json'), SkillsTemplates.mcpJson());
      }

      await FileUtils.writeFile(
        p.join(
          p.absolute(targetPath),
          'docs',
          'CHECKLIST_BEFORE_DEPLOYMENT.md',
        ),
        DocsTemplates.prodChecklist(),
      );

      await FileUtils.writeFile(
        p.join(p.absolute(targetPath), 'docs', 'SECURITY_BEFORE_DEPLOYMENT.md'),
        DocsTemplates.securityChecklist(),
      );

      await FileUtils.writeFile(
        p.join(p.absolute(targetPath), 'docs', 'GENERATE_JKS_FILE.md'),
        DocsTemplates.generateJKS(),
      );
      await FileUtils.writeFile(
        p.join(p.absolute(targetPath), 'docs', 'STEPS_FOR_WORKFLOW.md'),
        DocsTemplates.stepsForWorkflow(
          withSentry: stack.contains(_kSentry),
          withMixpanel: stack.contains(_kMixpanel),
        ),
      );

      if (stack.contains(_kOfflineFirst)) {
        await FileUtils.writeFile(
          p.join(p.absolute(targetPath), 'docs', 'OFFLINE_FIRST.md'),
          OfflineDocsTemplates.doc(
            withSync: stack.contains(_kSync),
            bloc: stateManagement.isBloc,
            withAuthFeature: stack.contains(_kAuthFeature),
            withApiProbe: stack.contains(_kDio),
            withEncryption: stack.contains(_kEncryptedDb),
          ),
        );
      }

      if (stack.contains(_kSync)) {
        await FileUtils.writeFile(
          p.join(p.absolute(targetPath), 'docs', 'SYNC_SETUP.md'),
          SyncTemplates.setupDoc(
            androidApplicationId: ScaffoldContext.detect(
              p.absolute(targetPath),
            ).androidApplicationId,
          ),
        );
      }

      if (stack.contains(_kDeepLinks)) {
        final context = ScaffoldContext.detect(p.absolute(targetPath));
        await FileUtils.writeFile(
          p.join(p.absolute(targetPath), 'docs', 'DEEP_LINKS.md'),
          DeepLinksTemplates.doc(
            androidApplicationId: context.androidApplicationId,
            iosBundleId: context.iosBundleId,
            withAuthFeature: stack.contains(_kAuthFeature),
          ),
        );
      }

      // The platform-side work the generated Firebase code depends on —
      // config files, sign-in providers, SHA fingerprints, the iOS URL
      // scheme. None of it is visible from the Dart, and all of it fails at
      // runtime rather than at build time.
      if (_usesFirebase(stack)) {
        await FileUtils.writeFile(
          p.join(p.absolute(targetPath), 'docs', 'FIREBASE_SETUP.md'),
          DocsTemplates.firebaseSetup(
            withAuth: stack.contains(_kFirebaseAuth),
            withGoogleSignIn: firebaseAuthFeature,
            withFirestore: stack.contains(_kFirestore),
            withCrashlytics: stack.contains(_kCrashlytics),
            withMessaging: stack.contains(_kFirebaseNotifications),
          ),
        );
      }

      if (stack.contains(_kWorkflows)) {
        await FileUtils.writeFile(
          p.join(
            p.absolute(targetPath),
            '.github',
            'workflows',
            'unified_workflow.yml',
          ),
          WorkflowTemplates.unifiedWorkflow(stateManagement: stateManagement),
        );
        await FileUtils.writeFile(
          p.join(p.absolute(targetPath), '.github', 'workflows', 'csa.yml'),
          WorkflowTemplates.csaWorkflow(),
        );
        await FileUtils.writeFile(
          p.join(
            p.absolute(targetPath),
            '.github',
            'workflows',
            'build_ipa.yml',
          ),
          WorkflowTemplates.buildIOS(
            withFirebase: _usesFirebase(stack),
            withPushEntitlements:
                stack.contains(_kFirebaseNotifications) || _appleSignIn(stack),
            withSentry: stack.contains(_kSentry),
            withMixpanel: stack.contains(_kMixpanel),
          ),
        );
        await FileUtils.writeFile(
          p.join(
            p.absolute(targetPath),
            '.github',
            'workflows',
            'build_aab.yml',
          ),
          WorkflowTemplates.buildAndroid(
            packageNames: ScaffoldContext.detect(
              p.absolute(targetPath),
            ).androidPackageNames,
            withSentry: stack.contains(_kSentry),
            withMixpanel: stack.contains(_kMixpanel),
          ),
        );
      }
      await _buildStoreFiles(p.absolute(targetPath), stack);

      // Secrets and generated files that must never be committed.
      const ignoreRules = [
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

      // `flutter create` projects already have a .gitignore, and writeFile
      // never overwrites existing files — so append the missing rules instead.
      final gitignoreFile = GitignoreUtils.fileIn(p.absolute(targetPath));
      if (!gitignoreFile.existsSync() || dryRun) {
        await FileUtils.writeFile(
          gitignoreFile.path,
          GitignoreUtils.render(ignoreRules),
        );
      } else {
        await GitignoreUtils.ensureRules(p.absolute(targetPath), ignoreRules);
      }

      if (dryRun) {
        _logger.info('  Would update pubspec.yaml with:');
        for (final dep in [...dependencies, ...devDependencies]) {
          _logger.info('    + $dep');
        }
      } else {
        await PubspecUtils.ensureDependencies(
          p.absolute(targetPath),
          dependencies: dependencies,
          devDependencies: devDependencies,
          // `flutter create` writes its own `material_ui` (3.50 on), at a
          // floor below the API the templates use.
          raiseFloors: true,
        );
        // sqlite3's build hook downloads the SQLite3MultipleCiphers build
        // instead of plain SQLite — what makes `PRAGMA key` mean anything.
        if (stack.contains(_kEncryptedDb)) {
          await PubspecUtils.ensureHookUserDefine(
            p.absolute(targetPath),
            package: 'sqlite3',
            key: 'source',
            value: 'sqlite3mc',
          );
        }
      }

      if (stack.contains(_kLocalizations)) {
        // ARB files (flutter_localizations uses .arb, not .json)
        await FileUtils.createDir(
          p.join(p.absolute(targetPath), 'lib', 'l10n'),
        );
        await FileUtils.writeFile(
          p.join(p.absolute(targetPath), 'lib', 'l10n', 'app_en.arb'),
          '{\n  "@@locale": "en",\n  "appTitle": "Moarch App",\n  "welcome": "Welcome"\n}\n',
        );
        await FileUtils.writeFile(
          p.join(p.absolute(targetPath), 'lib', 'l10n', 'app_pt.arb'),
          '{\n  "@@locale": "pt",\n  "appTitle": "App Moarch",\n  "welcome": "Bem-vindo"\n}\n',
        );
        await FileUtils.writeFile(
          p.join(p.absolute(targetPath), 'lib', 'l10n', 'l10n.dart'),
          "import 'dart:ui';\n"
          '\n'
          'class L10n {\n'
          "  static const all = [Locale('en'), Locale('pt')];\n"
          '}\n',
        );

        // l10n.yaml config file at project root
        await FileUtils.writeFile(
          p.join(p.absolute(targetPath), 'l10n.yaml'),
          DevTemplates.l10nYaml(),
        );

        // generate: true under flutter: section
        if (dryRun) {
          _logger.info(
            '  Would set generate: true and uses-material-design: true in pubspec.yaml',
          );
        } else {
          await PubspecUtils.ensureFlutterFlags(
            p.absolute(targetPath),
            flags: ['generate: true', 'uses-material-design: true'],
          );
        }

        await FileUtils.writeFile(
          p.join(
            p.absolute(targetPath),
            'lib',
            'core',
            'services',
            'language_service.dart',
          ),
          templates.languageService(),
        );
      }

      // The sync's reconnect trigger reads the connection too.
      if (stack.contains(_kOfflineGate) || stack.contains(_kSync)) {
        final lib = p.join(p.absolute(targetPath), 'lib');
        await FileUtils.writeFile(
          p.join(lib, 'core', 'services', 'connectivity_service.dart'),
          ServicesTemplates.connectivityService(
            stateManagement: stateManagement,
            withApiProbe: stack.contains(_kDio),
          ),
        );
        if (stack.contains(_kOfflineGate)) {
          await FileUtils.writeFile(
            p.join(lib, 'shared', 'widgets', 'offline_gate.dart'),
            templates.offlineGate(),
          );
        }
        // What the user sees of the sync: refused writes, and how many are
        // waiting. main.dart mounts the listener.
        if (stack.contains(_kSync)) {
          await FileUtils.writeFile(
            p.join(lib, 'shared', 'widgets', 'sync_status.dart'),
            templates.syncStatus(),
          );
        }
      }

      // Two themes are worth choosing between, so the dark theme brings the
      // saved choice with it — and the preferences it is saved in, which the
      // onboarding gate also reads.
      final services = p.join(
        p.absolute(targetPath),
        'lib',
        'core',
        'services',
      );
      if (_wantsPreferences(stack)) {
        await FileUtils.writeFile(
          p.join(services, 'preferences_service.dart'),
          ServicesTemplates.preferencesService(),
        );
      }
      if (stack.contains(_kDarkTheme)) {
        await FileUtils.writeFile(
          p.join(services, 'theme_mode_service.dart'),
          templates.themeModeService(),
        );
      }

      if (stack.contains(_kEasyLocalization)) {
        // easy_localization loads JSON translation files from assets.
        await FileUtils.writeFile(
          p.join(p.absolute(targetPath), 'assets', 'translations', 'en.json'),
          '{\n  "appTitle": "Moarch App",\n  "welcome": "Welcome"\n}\n',
        );
        await FileUtils.writeFile(
          p.join(p.absolute(targetPath), 'assets', 'translations', 'pt.json'),
          '{\n  "appTitle": "App Moarch",\n  "welcome": "Bem-vindo"\n}\n',
        );

        if (dryRun) {
          _logger.info(
            '  Would add assets/translations/ under flutter: assets in pubspec.yaml',
          );
        } else {
          await PubspecUtils.ensureAssets(
            p.absolute(targetPath),
            assets: ['assets/translations/'],
          );
        }
      }
      for (final folder in [
        ...AssetsTemplates.bundledFolders,
        AssetsTemplates.launcherFolder,
      ]) {
        // Git keeps no empty folder, and a bundled one that is missing breaks
        // the build.
        await FileUtils.writeFile(
          p.joinAll([p.absolute(targetPath), ...folder.split('/'), '.gitkeep']),
          '',
        );
      }
      await FileUtils.writeFile(
        p.join(p.absolute(targetPath), 'assets', 'README.md'),
        AssetsTemplates.readme(
          withTranslations: stack.contains(_kEasyLocalization),
        ),
      );
      for (final font in BundledFont.all) {
        await FileUtils.writeBytes(
          p.joinAll([p.absolute(targetPath), ...font.assetPath.split('/')]),
          font.bytes,
        );
        await FileUtils.writeFile(
          p.joinAll([p.absolute(targetPath), ...font.licensePath.split('/')]),
          font.license,
        );
      }
      if (dryRun) {
        _logger.info(
          '  Would declare ${BundledFont.all.map((f) => f.family).join(' and ')} '
          'under flutter: fonts and '
          '${AssetsTemplates.bundledFolders.join(', ')} under flutter: assets '
          'in pubspec.yaml',
        );
      } else {
        await PubspecUtils.ensureAssets(
          p.absolute(targetPath),
          assets: AssetsTemplates.bundledFolders,
        );
        await PubspecUtils.ensureFonts(
          p.absolute(targetPath),
          assetsByFamily: {
            for (final font in BundledFont.all) font.family: font.assetPath,
          },
        );
        await PubspecUtils.ensureFlutterFlags(
          p.absolute(targetPath),
          flags: ['uses-material-design: true'],
        );
      }

      final hasFirebase = _usesFirebase(stack);

      // APNs for remote push, and Sign in with Apple. Local-only
      // notifications get neither: an entitlement the provisioning profile
      // lacks makes codesigning fail.
      final withPush = stack.contains(_kFirebaseNotifications);
      final withApple = _appleSignIn(stack);
      final withHealthKit = stack.contains(_kHealth);
      final withMemory = stack.contains(_kLocalAi);
      if (withPush || withApple || withHealthKit || withMemory) {
        await FileUtils.writeFile(
          p.join(
            p.absolute(targetPath),
            'ios',
            'Runner',
            'Runner.entitlements',
          ),
          IosTemplates.runnerEntitlements(
            withPush: withPush,
            withAppleSignIn: withApple,
            withHealthKit: withHealthKit,
            withIncreasedMemory: withMemory,
          ),
        );
        await FileUtils.writeFile(
          p.join(
            p.absolute(targetPath),
            'ios',
            'Runner',
            'RunnerProfile.entitlements',
          ),
          IosTemplates.runnerProfileEntitlements(
            withPush: withPush,
            withAppleSignIn: withApple,
            withHealthKit: withHealthKit,
            withIncreasedMemory: withMemory,
          ),
        );
      }

      if (hasFirebase) {
        // Used by the build_ipa workflow to (re)link GoogleService-Info.plist
        // into the Xcode project after it's recreated from a CI secret.
        await FileUtils.writeFile(
          p.join(p.absolute(targetPath), 'add_files_to_xcode.rb'),
          IosTemplates.addFilesToXcodeScript(),
        );
      }

      await _patchInfoPlist(infoPlistFile, stack, dryRun: dryRun);
      await _patchAppDelegate(appDelegateFile, stack, dryRun: dryRun);
      await _patchPodfile(podfileFile, stack, dryRun: dryRun);
      await _patchBuildGradle(buildGradleFile, stack, dryRun: dryRun);
      await _patchAndroidManifest(androidManifestFile, stack, dryRun: dryRun);
      await _patchMainActivity(mainActivityFile, stack, dryRun: dryRun);
      await _writeProguardRules(p.absolute(targetPath));
      if (_zeroTapSignIn(stack)) {
        await _writeRestoreKeyChannel(p.absolute(targetPath));
      }

      progress.complete('Done');
    } catch (e) {
      progress.fail('Failed: $e');
      if (!dryRun) {
        FileUtils.rollback();
        if (pubspecExisted && pubspecBackup != null) {
          await pubspecFile.writeAsString(pubspecBackup);
        } else if (!pubspecExisted && pubspecFile.existsSync()) {
          await pubspecFile.delete();
        }
        if (analysisOptionsBackup != null) {
          await analysisOptionsFile.writeAsString(analysisOptionsBackup);
        }
        if (infoPlistBackup != null) {
          await infoPlistFile.writeAsString(infoPlistBackup);
        }
        if (appDelegateBackup != null) {
          await appDelegateFile.writeAsString(appDelegateBackup);
        }
        if (podfileBackup != null) {
          await podfileFile.writeAsString(podfileBackup);
        }
        if (buildGradleBackup != null) {
          await buildGradleFile.writeAsString(buildGradleBackup);
        }
        if (androidManifestBackup != null) {
          await androidManifestFile.writeAsString(androidManifestBackup);
        }
        if (mainActivityFile != null && mainActivityBackup != null) {
          await mainActivityFile.writeAsString(mainActivityBackup);
        }
        _logger.info('  Rolled back partially generated files.');
      }
      return 1;
    }

    if (dryRun) {
      _logger.info('');
      _logger.info('Dry run — the following files would be created:');
      for (final path in FileUtils.plannedWrites) {
        _logger.info('  ${p.relative(path, from: p.absolute(targetPath))}');
      }
      _logger.info('');
      _logger.info('Run without --dry-run to actually scaffold.');
      return 0;
    }

    // Written last, so it only ever describes a scaffold that completed.
    if (!await manifest.save(p.absolute(targetPath))) {
      _logger.warn(ProjectManifest.unrecordedWarning(p.absolute(targetPath)));
    }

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
    _logger.info(
      '  Then:  fvm dart run build_runner build --delete-conflicting-outputs',
    );
    _logger.info(
      '         (generates config/env/app_env.g.dart from .env — required)',
    );
    _logger.info('');
    // Nothing in the scaffold is reachable without its root wiring, and a
    // main.dart moarch was not allowed to touch has none.
    if (!wroteMainDart) {
      _logger.warn('  lib/main.dart is yours, so it was left alone.');
      _logger.info('    Call `await setupInjector()` before runApp and');
      if (stateManagement.isBloc) {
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
    if (!stateManagement.isBloc) {
      _logger.info('  Notifiers stay Riverpod providers and read the locator.');
    }
    _logger.info('');
    if (stateManagement.isBloc) {
      _logger.info('  For the bloc lint rules in analysis_options.yaml,');
      _logger.info('  install the CLI once:');
      _logger.info('    dart pub global activate bloc_tools');
      _logger.info('    bloc lint .');
      _logger.info('');
    }
    if (stack.contains(_kAuthFeature) && !firebaseAuthFeature) {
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
      if (_zeroTapSignIn(stack)) {
        _logger.info(
          '  Zero-tap sign-in needs four endpoints on your backend: '
          'docs/AUTH.md.',
        );
      }
      _logger.info('');
    }
    if (firebaseAuthFeature) {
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
    } else if (_usesFirebase(stack)) {
      _logger.info(
        '  Firebase selected — run `flutterfire configure` before the first',
      );
      _logger.info('  launch. See docs/FIREBASE_SETUP.md.');
      _logger.info('');
    }
    if (stack.contains(_kDeepLinks)) {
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
    if (!stack.contains(_kDarkTheme)) {
      _logger.info('  One brand palette in core/constants/app_design.dart —');
      _logger.info(
        '  add the dark half later with `moarch create theme --dark`.',
      );
      _logger.info('');
    }
    _logger.info('  moarch create feature <name>   → generate a feature');
    _logger.info('');
    return 0;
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

  /// iOS refuses to activate non-default locales and rejects permission
  /// prompts whose usage description is missing, so the selected options
  /// need matching Info.plist entries. Existing keys are never overwritten.
  Future<void> _patchInfoPlist(
    File plistFile,
    Set<String> stack, {
    required bool dryRun,
  }) async {
    final wantsLocales =
        stack.contains(_kLocalizations) || stack.contains(_kEasyLocalization);
    final wantsMedia = stack.contains(_kMediaService);
    final wantsUrlLauncher = stack.contains(_kLaunchUrlService);
    final wantsFcm = stack.contains(_kFirebaseNotifications);
    final wantsBiometrics = stack.contains(_kBiometricAuth);
    final wantsSync = stack.contains(_kSync);
    final wantsGoogleSignIn = _googleSignIn(stack);
    final serviceRequirements = [
      for (final option in _services(stack))
        if (option.requirement case final requirement?
            when requirement.usageDescriptions.isNotEmpty)
          requirement,
    ];
    final wantsAnalytics = stack.contains(_kAnalytics);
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

    if (dryRun) {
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

  /// The files already in [root] that `init` reads and cannot, all of them
  /// found before the first write.
  static UnreadableFiles _unreadableFilesIn(
    String root, {
    required bool readsGoogleServices,
    required bool readsIosId,
  }) {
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
        if (readsGoogleServices && patchesInfoPlist)
          'ios/Runner/GoogleService-Info.plist',
      ])
        File(p.joinAll([root, ...p.posix.split(relative)])),
      ?mainActivity,
    ]) {
      if (file.existsSync()) unreadable.read(file);
    }
    final context = ScaffoldContext.detect(root, read: unreadable.read);
    context.androidApplicationId;
    if (readsIosId) context.iosBundleId;
    return unreadable;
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
  Future<void> _patchAppDelegate(
    File appDelegateFile,
    Set<String> stack, {
    required bool dryRun,
  }) async {
    if (!stack.contains(_kNotificationsService)) return;

    const addition = 'UNUserNotificationCenter delegate wiring';

    if (dryRun) {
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
  Future<void> _patchPodfile(
    File podfileFile,
    Set<String> stack, {
    required bool dryRun,
  }) async {
    final wantsMedia = stack.contains(_kMediaService);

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
    if (dryRun) {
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
  /// default, so `compileSdk` gets a floor; and flutter_local_notifications
  /// needs Java 8+ core library desugaring enabled on Android, or
  /// `flutter build apk`/`appbundle` fails the first time it runs with the
  /// notifications service enabled.
  Future<void> _patchBuildGradle(
    File buildGradleFile,
    Set<String> stack, {
    required bool dryRun,
  }) async {
    final wantsDesugaring = stack.contains(_kNotificationsService);
    final wantsLocalAi = stack.contains(_kLocalAi);
    final wantsCredentials = _zeroTapSignIn(stack);
    final addition = [
      'compileSdk ${GradleUtils.requiredCompileSdk}',
      if (wantsLocalAi) 'minSdk ${GradleUtils.localAiMinSdk}',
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

    if (dryRun) {
      _logger.info('  Would add $addition to android/app/build.gradle.kts');
      return;
    }

    final content = await buildGradleFile.readAsString();
    var patched = GradleUtils.ensureCompileSdk(content);
    if (wantsLocalAi) patched = GradleUtils.ensureMinSdk(patched);
    if (wantsDesugaring) {
      patched = GradleUtils.ensureCoreLibraryDesugaring(patched);
    }
    if (wantsCredentials) patched = GradleUtils.ensureCredentials(patched);
    if (patched == content) return;
    await buildGradleFile.writeAsString(patched);
    _logger.info('  Updated android/app/build.gradle.kts with $addition.');
  }

  /// What the selected services need declared on Android — without it their
  /// calls fail at runtime, not at build time (see [PlatformRequirement]) —
  /// and the App Links intent filter.
  Future<void> _patchAndroidManifest(
    File manifestFile,
    Set<String> stack, {
    required bool dryRun,
  }) async {
    final requirements = [
      if (stack.contains(_kDio)) PlatformRequirement.internet,
      if (stack.contains(_kMediaService)) PlatformRequirement.media,
      if (stack.contains(_kNotificationsService))
        PlatformRequirement.localNotifications,
      if (stack.contains(_kFirebaseNotifications))
        PlatformRequirement.pushNotifications,
      if (stack.contains(_kAnalytics)) PlatformRequirement.analyticsConsent,
      if (stack.contains(_kLaunchUrlService)) PlatformRequirement.urlLauncher,
      if (stack.contains(_kBiometricAuth)) PlatformRequirement.biometric,
      if (stack.contains(_kSync)) PlatformRequirement.backgroundSync,
      if (stack.contains(_kLocalAi)) PlatformRequirement.localAi,
      for (final option in _services(stack)) ?option.requirement,
    ];
    final deepLinks = stack.contains(_kDeepLinks);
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

    if (dryRun) {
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
  Future<void> _patchMainActivity(
    File? mainActivityFile,
    Set<String> stack, {
    required bool dryRun,
  }) async {
    final wantsFragment =
        stack.contains(_kBiometricAuth) || stack.contains(_kHealth);
    final wantsRestoreKey = _zeroTapSignIn(stack);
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

    if (dryRun) {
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

  /// `api_constants.dart` for [stack]: the paths of everything it calls over
  /// Dio. The gates poll their config over Dio only when Firestore is not
  /// there to serve it instead.
  String _apiConstants(Set<String> stack) {
    final restAuthFeature =
        stack.contains(_kAuthFeature) && !stack.contains(_kFirebaseAuth);
    final dioConfig = stack.contains(_kDio) && !stack.contains(_kFirestore);
    return CoreTemplates.apiConstants(
      withAuthFeature: restAuthFeature,
      withAppleSignIn: _restAppleSignIn(stack),
      withGoogleSignIn: _restGoogleSignIn(stack),
      withZeroTapSignIn: _zeroTapSignIn(stack),
      withDeviceToken:
          restAuthFeature && stack.contains(_kFirebaseNotifications),
      withMaintenanceGate: dioConfig && stack.contains(_kMaintenanceGate),
      withUpdateGate: dioConfig && stack.contains(_kUpdateGate),
      withFeatureFlags: dioConfig && stack.contains(_kFeatureFlags),
      serviceEndpoints: {
        for (final option in _services(stack))
          ...option.endpoints(_serviceVariant(stack)),
      },
    );
  }

  /// The services among the checklist's options, in table order.
  static List<ServiceOption> _services(Set<String> stack) => [
    for (final option in ServiceOptions.all)
      if (stack.contains(option.label)) option,
  ];

  /// What the services' templates vary with.
  static ServiceVariant _serviceVariant(Set<String> stack) => ServiceVariant(
    withDio: stack.contains(_kDio),
    withFirestore: stack.contains(_kFirestore),
    withFirebaseAuth: stack.contains(_kFirebaseAuth),
    withBiometric: stack.contains(_kBiometricAuth),
    withPreferences: _wantsPreferences(stack),
  );

  /// PreferencesService: the theme-mode choice, the onboarding flag, the
  /// analytics consent, the refused update and the rating's timing.
  static bool _wantsPreferences(Set<String> stack) => {
    _kDarkTheme,
    _kOnboarding,
    _kAnalytics,
    _kUpdateGate,
    _kReview,
  }.any(stack.contains);

  /// What a release needs outside the app: the public pages, the store
  /// screenshots and the code push workflow.
  static Future<void> _buildStoreFiles(String root, Set<String> stack) async {
    Future<void> write(String path, String source) =>
        FileUtils.writeFile(p.joinAll([root, ...p.posix.split(path)]), source);

    final context = ScaffoldContext.detect(root);
    if (stack.contains(_kLandingSite)) {
      final options = SiteOptions(
        projectName: context.projectName,
        withAccounts: stack.contains(_kAuthFeature),
        withAnalytics: stack.contains(_kAnalytics),
        withMixpanel: stack.contains(_kMixpanel),
        withCrashlytics: stack.contains(_kCrashlytics),
        withSentry: stack.contains(_kSentry),
        withPush: stack.contains(_kFirebaseNotifications),
        withLocation: stack.contains(_kLocation),
        withHealth: stack.contains(_kHealth),
      );
      await write('site/index.html', SiteTemplates.landing(options));
      await write('site/privacy.html', SiteTemplates.privacy(options));
      await write('site/terms.html', SiteTemplates.terms(options));
      await write('site/style.css', SiteTemplates.css());
      await write('.github/workflows/site.yml', SiteTemplates.workflow());
    }
    if (stack.contains(_kStoreScreenshots)) {
      final ids = context.storeIds;
      await write(
        '.maestro/screenshots.yaml',
        ScreenshotTemplates.maestroFlow(
          withAuth: stack.contains(_kAuthFeature),
        ),
      );
      await write(
        'fastlane/Fastfile',
        ScreenshotTemplates.fastfile(
          androidApplicationId: ids.android,
          iosBundleId: ids.ios,
        ),
      );
      await write('Gemfile', ScreenshotTemplates.gemfile());
    }
    if (stack.contains(_kCodePush)) {
      await write(
        '.github/workflows/shorebird.yml',
        WorkflowTemplates.shorebird(
          withSentry: stack.contains(_kSentry),
          withMixpanel: stack.contains(_kMixpanel),
        ),
      );
    }
  }

  Future<void> _buildCore(
    String libPath,
    Set<String> stack,
    StackTemplates templates,
  ) async {
    final c = p.join(libPath, 'core');

    // The auth feature against the REST client — the variant that owns a
    // refresh token, and so the only one whose `/auth/*` paths ApiConstants
    // declares and whose refresh the Dio interceptor calls back into.
    // Firebase Auth wins when both are selected, matching `run()`.
    final restAuthFeature =
        stack.contains(_kAuthFeature) && !stack.contains(_kFirebaseAuth);

    await FileUtils.writeFile(
      p.join(c, 'errors', 'app_exception.dart'),
      ErrorTemplates.appException(
        hasDio: stack.contains(_kDio),
        hasFirebase:
            stack.contains(_kFirestore) || stack.contains(_kFirebaseAuth),
        hasFirebaseAuth: stack.contains(_kFirebaseAuth),
        hasCrashlytics: stack.contains(_kCrashlytics),
        hasSentry: stack.contains(_kSentry),
        hasRequestId: stack.contains(_kDio),
      ),
    );

    await FileUtils.writeFile(
      p.join(c, 'utils', 'extensions.dart'),
      CoreTemplates.extensions(),
    );

    // The offline-first cache. `create feature` finds local_cache.dart and
    // writes each feature's local datasource and repository against it.
    if (stack.contains(_kOfflineFirst)) {
      await FileUtils.writeFile(
        p.join(c, 'database', 'app_database.dart'),
        CacheTemplates.appDatabase(
          withSync: stack.contains(_kSync),
          encrypted: stack.contains(_kEncryptedDb),
          // No backend: the records an app like this keeps are the only
          // copy (ScaffoldContext.keepsLocalRecords reads the same back).
          keepRecords: !stack.contains(_kDio) && !stack.contains(_kFirestore),
        ),
      );
      if (stack.contains(_kEncryptedDb)) {
        await FileUtils.writeFile(
          p.join(c, 'database', 'database_key.dart'),
          CacheTemplates.databaseKey(),
        );
      }
      await FileUtils.writeFile(
        p.join(c, 'database', 'local_cache.dart'),
        CacheTemplates.localCache(withSync: stack.contains(_kSync)),
      );
    }
    if (stack.contains(_kSync)) {
      await FileUtils.writeFile(
        p.join(c, 'sync', 'sync_queue.dart'),
        SyncTemplates.syncQueue(),
      );
      await FileUtils.writeFile(
        p.join(c, 'sync', 'sync_service.dart'),
        SyncTemplates.syncService(stateManagement: templates.stateManagement),
      );
      await FileUtils.writeFile(
        p.join(c, 'sync', 'background_sync.dart'),
        SyncTemplates.backgroundSync(withRestAuth: restAuthFeature),
      );
    }
    if (stack.contains(_kAnalytics)) {
      await FileUtils.writeFile(
        p.join(c, 'services', 'analytics_service.dart'),
        AnalyticsTemplates.analyticsService(
          withMixpanel: stack.contains(_kMixpanel),
          withConsent: true,
        ),
      );
      await FileUtils.writeFile(
        p.join(c, 'services', 'analytics_consent.dart'),
        AnalyticsTemplates.consent(),
      );
      await FileUtils.writeFile(
        p.join(libPath, 'shared', 'widgets', 'analytics_consent_gate.dart'),
        AnalyticsTemplates.consentGate(),
      );
    }
    if (stack.contains(_kFeatureFlags)) {
      await FileUtils.writeFile(
        p.join(c, 'services', 'feature_flags.dart'),
        FeatureFlagsTemplates.featureFlags(
          stateManagement: templates.stateManagement,
          withFirestore: stack.contains(_kFirestore),
        ),
      );
    }
    await FileUtils.writeFile(
      p.join(c, 'utils', 'app_logger.dart'),
      CoreTemplates.appLogger(
        withCrashlytics: stack.contains(_kCrashlytics),
        withSentry: stack.contains(_kSentry),
      ),
    );
    // Both stacks' state holders share a runAction mixin — Riverpod's in
    // action_notifier.dart, bloc's beside AppStatus in app_status.dart.
    if (templates.hasActionBase) {
      await FileUtils.writeFile(
        p.join(c, 'utils', templates.actionBaseFile),
        templates.actionBase(),
      );
    }
    // Bloc's runAction hands unexpected errors to addError; this is what
    // logs them. main.dart installs it.
    if (templates.hasBlocObserver) {
      await FileUtils.writeFile(
        p.join(c, 'utils', 'app_bloc_observer.dart'),
        templates.appBlocObserver(),
      );
    }
    await FileUtils.writeFile(
      p.join(c, 'constants', 'app_design.dart'),
      CoreTemplates.appDesign(withDark: stack.contains(_kDarkTheme)),
    );
    await FileUtils.writeFile(
      p.join(c, 'constants', 'app_assets.dart'),
      AssetsTemplates.appAssets(),
    );
    await FileUtils.writeFile(
      p.join(c, 'constants', 'api_constants.dart'),
      _apiConstants(stack),
    );
    await FileUtils.writeFile(
      p.join(c, 'constants', 'app_info.dart'),
      AppInfoTemplates.appInfo(
        androidApplicationId: ScaffoldContext.detect(
          p.dirname(libPath),
        ).androidApplicationId,
      ),
    );
    if (stack.contains(_kDio)) {
      await FileUtils.writeFile(
        p.join(c, 'network', 'dio_client.dart'),
        templates.dioClient(
          withAuthFeature: restAuthFeature,
          withAppleSignIn: _restAppleSignIn(stack),
          withGoogleSignIn: _restGoogleSignIn(stack),
          withZeroTapSignIn: _zeroTapSignIn(stack),
          withPinning: stack.contains(_kPinning),
          withRequestId: true,
          withSentry: stack.contains(_kSentry),
        ),
      );
      await FileUtils.writeFile(
        p.join(c, 'network', 'request_id.dart'),
        CoreTemplates.requestId(),
      );
      if (stack.contains(_kPinning)) {
        await FileUtils.writeFile(
          p.join(c, 'network', 'certificate_pins.dart'),
          ProductTemplates.certificatePins(),
        );
      }
      await FileUtils.writeFile(
        p.join(c, 'network', 'safe_api_call.dart'),
        CoreTemplates.safeApiCall(),
      );
      // A page and the key of the next one, and the state value plus mixin
      // that page a list through a notifier or bloc. No generated feature
      // pages yet — they are here so the first one that does has one shape
      // to share instead of one per repository, and both are safe to delete
      // in a project whose API never pages.
      await FileUtils.writeFile(
        p.join(c, 'network', 'paginated.dart'),
        CoreTemplates.paginated(),
      );
      await FileUtils.writeFile(
        p.join(c, 'utils', 'paged_list.dart'),
        templates.pagedList(),
      );
    }
    // The Firebase counterpart of safeApiCall — every generated Firestore and
    // Firebase Auth call goes through it, so the failures reach the UI as the
    // same AppException a REST call would raise.
    if (stack.contains(_kFirestore) || stack.contains(_kFirebaseAuth)) {
      await FileUtils.writeFile(
        p.join(c, 'network', 'safe_firebase_call.dart'),
        CoreTemplates.safeFirebaseCall(
          withAuth: stack.contains(_kFirebaseAuth),
        ),
      );
    }
    // Firestore only: the one translation a generated model cannot do for
    // itself, since json_serializable has never heard of `Timestamp`.
    if (stack.contains(_kFirestore)) {
      await FileUtils.writeFile(
        p.join(c, 'network', 'timestamp_converter.dart'),
        CoreTemplates.timestampConverter(),
      );
    }
    await FileUtils.writeFile(
      p.join(c, 'security', 'secure_storage.dart'),
      SecurityTemplates.secureStorage(),
    );
    await FileUtils.writeFile(
      p.join(c, 'security', 'validation_service.dart'),
      SecurityTemplates.validationService(),
    );
    if (stack.contains(_kBiometricAuth)) {
      await FileUtils.writeFile(
        p.join(c, 'security', 'biometric_service.dart'),
        SecurityTemplates.biometricService(),
      );
    }
    if (_zeroTapSignIn(stack)) {
      await FileUtils.writeFile(
        p.join(c, 'security', 'restore_key_store.dart'),
        ZeroTapTemplates.restoreKeyStore(),
      );
    }

    if (stack.contains(_kMediaService)) {
      await FileUtils.writeFile(
        p.join(c, 'services', 'media_service.dart'),
        ServicesTemplates.mediaService(),
      );
    }
    if (stack.contains(_kLocalAi)) {
      await FileUtils.writeFile(
        p.join(c, 'services', 'llm_service.dart'),
        ServicesTemplates.llmService(),
      );
      await FileUtils.writeFile(
        p.join(c, 'services', 'edge_ai.dart'),
        ProductTemplates.edgeAiRuntime(
          withSpeech: stack.contains(_kVoice),
          withSearch: stack.contains(_kKnowledge),
        ),
      );
    }
    for (final option in _services(stack)) {
      await FileUtils.writeFile(
        p.join(libPath, option.path.substring('lib/'.length)),
        option.template(_serviceVariant(stack)),
      );
    }
    if (stack.contains(_kLaunchUrlService)) {
      await FileUtils.writeFile(
        p.join(c, 'services', 'url_launcher_service.dart'),
        ServicesTemplates.launchUrlService(),
      );
    }
    if (stack.contains(_kNotificationsService)) {
      await FileUtils.writeFile(
        p.join(c, 'services', 'notifications_service.dart'),
        ServicesTemplates.notificationsService(),
      );
    }
    if (stack.contains(_kFirebaseNotifications)) {
      await FileUtils.writeFile(
        p.join(c, 'services', 'firebase_notifications_service.dart'),
        ServicesTemplates.firebaseNotificationsService(
          withLocalNotifications: stack.contains(_kNotificationsService),
        ),
      );
    }

    if (stack.contains(_kDebouncerService)) {
      await FileUtils.writeFile(
        p.join(c, 'services', 'debouncer_service.dart'),
        ServicesTemplates.debouncerService(),
      );
    }

    if (stack.contains(_kAppLifecycle)) {
      await FileUtils.writeFile(
        p.join(c, 'services', 'app_lifecycle_service.dart'),
        ServicesTemplates.appLifecycleService(),
      );
    }

    await FileUtils.writeFile(
      p.join(c, 'services', 'permission_service.dart'),
      ServicesTemplates.permissionService(),
    );
  }

  /// [withPushNotifications] registers the device's FCM registration with the backend
  /// on login, on register and on session restore.
  Future<void> _buildAuthFeature(
    String libPath,
    StackTemplates templates, {
    required bool withPushNotifications,
    required bool withLocalCache,
    bool withAppleSignIn = false,
    bool withGoogleSignIn = false,
    bool withZeroTapSignIn = false,
  }) async {
    final f = p.join(libPath, 'features', 'auth');

    await FileUtils.writeFile(
      p.join(f, 'data', 'models', 'auth_tokens_model.dart'),
      templates.authModel(),
    );
    await FileUtils.writeFile(
      p.join(f, 'data', 'models', 'user_model.dart'),
      templates.authUserModel(),
    );
    await FileUtils.writeFile(
      p.join(f, 'data', 'datasources', 'auth_remote_datasource.dart'),
      templates.authRemoteDatasource(
        withPushNotifications: withPushNotifications,
        withAppleSignIn: withAppleSignIn,
        withGoogleSignIn: withGoogleSignIn,
      ),
    );
    await FileUtils.writeFile(
      p.join(f, 'data', 'repositories', 'auth_repository.dart'),
      templates.authRepository(
        withPushNotifications: withPushNotifications,
        withLocalCache: withLocalCache,
        withAppleSignIn: withAppleSignIn,
        withGoogleSignIn: withGoogleSignIn,
        withZeroTapSignIn: withZeroTapSignIn,
      ),
    );
    if (withZeroTapSignIn) {
      await FileUtils.writeFile(
        p.join(f, 'data', 'datasources', 'restore_key_remote_datasource.dart'),
        ZeroTapTemplates.remoteDatasource(),
      );
      await FileUtils.writeFile(
        p.join(f, 'data', 'repositories', 'session_restorer.dart'),
        ZeroTapTemplates.sessionRestorer(),
      );
    }
    await FileUtils.writeFile(
      p.join(f, 'presentation', templates.stateDir, 'auth_state.dart'),
      templates.authState(withEmailVerification: true),
    );
    if (templates.isBloc) {
      await FileUtils.writeFile(
        p.join(f, 'presentation', 'blocs', 'auth_event.dart'),
        templates.authEvent(
          withAppleSignIn: withAppleSignIn,
          withGoogleSignIn: withGoogleSignIn,
        ),
      );
    }
    await FileUtils.writeFile(
      p.join(
        f,
        'presentation',
        templates.holderDir,
        templates.holderFile('auth'),
      ),
      templates.authHolder(
        withPushNotifications: withPushNotifications,
        withConcurrency: templates.isBloc,
        withAppleSignIn: withAppleSignIn,
        withGoogleSignIn: withGoogleSignIn,
      ),
    );
    await FileUtils.writeFile(
      p.join(f, 'presentation', 'views', 'login_view.dart'),
      templates.authLoginView(),
    );
    await FileUtils.writeFile(
      p.join(f, 'presentation', 'views', 'register_view.dart'),
      templates.authRegisterView(),
    );
    await FileUtils.writeFile(
      p.join(f, 'presentation', 'views', 'forgot_password_view.dart'),
      templates.authForgotPasswordView(),
    );
    await FileUtils.writeFile(
      p.join(f, 'presentation', 'views', 'verify_email_view.dart'),
      templates.authVerifyEmailView(),
    );
  }

  /// Whether anything selected needs Firebase: the config files, the
  /// `firebase_core` dependency, `Firebase.initializeApp()`, the setup guide.
  static bool _usesFirebase(Set<String> stack) =>
      stack.contains(_kFirestore) ||
      stack.contains(_kFirebaseAuth) ||
      stack.contains(_kCrashlytics) ||
      stack.contains(_kAnalytics) ||
      stack.contains(_kFirebaseNotifications);

  /// The REST auth feature with Sign in with Apple: the checklist option,
  /// and only when the auth feature is not the Firebase one, which has it
  /// built in.
  bool _appleSignIn(Set<String> stack) =>
      _restAppleSignIn(stack) ||
      (stack.contains(_kAuthFeature) && stack.contains(_kFirebaseAuth));

  /// The REST variant alone — see [_appleSignIn].
  bool _restAppleSignIn(Set<String> stack) =>
      stack.contains(_kAppleSignIn) &&
      stack.contains(_kAuthFeature) &&
      !stack.contains(_kFirebaseAuth);

  /// The auth feature signs in with Google, on either backend.
  bool _googleSignIn(Set<String> stack) =>
      (stack.contains(_kFirebaseAuth) && stack.contains(_kAuthFeature)) ||
      _restGoogleSignIn(stack);

  /// The REST auth feature with Sign in with Google. The Firebase auth
  /// feature has Google built in, through FirebaseAuth, so this is REST only.
  bool _restGoogleSignIn(Set<String> stack) =>
      stack.contains(_kGoogleSignIn) &&
      stack.contains(_kAuthFeature) &&
      !stack.contains(_kFirebaseAuth);

  /// The REST auth feature with zero-tap sign-in. Firebase Auth gets it from
  /// Google's own SDK (docs/AUTH.md), so this is REST only.
  static bool _zeroTapSignIn(Set<String> stack) =>
      stack.contains(_kZeroTapSignIn) &&
      stack.contains(_kAuthFeature) &&
      !stack.contains(_kFirebaseAuth);

  /// The same feature against Firebase Auth: email/password and Google
  /// sign-in, with no token storage — Firebase persists the session itself.
  ///
  /// [withFirestore] additionally keeps a `users/{uid}` profile document in
  /// step with the account, and [withPushNotifications] registers the device's
  /// FCM registration against the user on sign-in and on session restore.
  Future<void> _buildFirebaseAuthFeature(
    String libPath,
    StackTemplates templates, {
    required bool withFirestore,
    required bool withPushNotifications,
    required bool withLocalCache,
  }) async {
    final f = p.join(libPath, 'features', 'auth');

    await FileUtils.writeFile(
      p.join(f, 'data', 'models', 'auth_user_model.dart'),
      templates.firebaseAuthModel(withFirestore: withFirestore),
    );
    await FileUtils.writeFile(
      p.join(f, 'data', 'datasources', 'auth_remote_datasource.dart'),
      templates.firebaseAuthRemoteDatasource(
        withFirestore: withFirestore,
        withPushNotifications: withPushNotifications,
      ),
    );
    await FileUtils.writeFile(
      p.join(f, 'data', 'repositories', 'auth_repository.dart'),
      templates.firebaseAuthRepository(
        withFirestore: withFirestore,
        withPushNotifications: withPushNotifications,
        withLocalCache: withLocalCache,
      ),
    );
    await FileUtils.writeFile(
      p.join(f, 'presentation', templates.stateDir, 'auth_state.dart'),
      templates.firebaseAuthState(),
    );
    if (templates.isBloc) {
      await FileUtils.writeFile(
        p.join(f, 'presentation', 'blocs', 'auth_event.dart'),
        templates.firebaseAuthEvent(),
      );
    }
    await FileUtils.writeFile(
      p.join(
        f,
        'presentation',
        templates.holderDir,
        templates.holderFile('auth'),
      ),
      templates.firebaseAuthHolder(
        withPushNotifications: withPushNotifications,
        withConcurrency: templates.isBloc,
      ),
    );
    await FileUtils.writeFile(
      p.join(f, 'presentation', 'views', 'login_view.dart'),
      templates.firebaseAuthLoginView(),
    );
    await FileUtils.writeFile(
      p.join(f, 'presentation', 'views', 'register_view.dart'),
      templates.firebaseAuthRegisterView(),
    );
    await FileUtils.writeFile(
      p.join(f, 'presentation', 'views', 'forgot_password_view.dart'),
      templates.firebaseAuthForgotPasswordView(),
    );
    await FileUtils.writeFile(
      p.join(f, 'presentation', 'views', 'verify_email_view.dart'),
      templates.firebaseAuthVerifyEmailView(),
    );
  }

  Future<void> _buildConfig(
    String libPath,
    Set<String> stack,
    StackTemplates templates,
  ) async {
    final c = p.join(libPath, 'config');
    await FileUtils.writeFile(
      p.join(c, 'env', 'app_env.dart'),
      ConfigTemplates.appEnv(),
    );
    await FileUtils.writeFile(
      p.join(c, 'theme', 'app_theme.dart'),
      ConfigTemplates.appTheme(withDark: stack.contains(_kDarkTheme)),
    );
    await FileUtils.writeFile(
      p.join(c, 'theme', 'app_shadows.dart'),
      ConfigTemplates.appShadows(withDark: stack.contains(_kDarkTheme)),
    );
    await FileUtils.writeFile(
      p.join(c, 'theme', 'app_status_colors.dart'),
      ConfigTemplates.appStatusColors(withDark: stack.contains(_kDarkTheme)),
    );
    if (stack.contains(_kRouter)) {
      await FileUtils.writeFile(
        p.join(c, 'router', 'app_router.dart'),
        templates.appRouter(
          withAuth: stack.contains(_kAuthFeature),
          withAccountScreens: stack.contains(_kAuthFeature),
          withAnalytics: stack.contains(_kAnalytics),
          withSentry: stack.contains(_kSentry),
        ),
      );
      await FileUtils.writeFile(
        p.join(c, 'router', 'app_routes.dart'),
        ConfigTemplates.appRoutes(),
      );
    }
    if (stack.contains(_kFirestore) || stack.contains(_kFirebaseAuth)) {
      await FileUtils.writeFile(
        p.join(c, 'firebase', 'firebase_providers.dart'),
        templates.firebaseProviders(
          hasAuth: stack.contains(_kFirebaseAuth),
          hasDb: stack.contains(_kFirestore),
        ),
      );
    }

    // The get_it wiring — everything the checklist selected, registered one
    // file per layer so no single file grows with the app. `injector.dart`
    // itself is only `getIt` and the four calls. Both stacks get the first
    // three; the presentation module is bloc's, since a Riverpod notifier
    // needs the `Ref` Riverpod owns and stays behind its provider.
    await FileUtils.writeFile(
      p.join(c, 'di', 'injector.dart'),
      templates.injector(withFeatureModule: true),
    );
    await FileUtils.writeFile(
      p.join(c, 'di', 'feature_module.dart'),
      templates.featureModule(),
    );
    await FileUtils.writeFile(
      p.join(c, 'di', 'external_module.dart'),
      templates.externalModule(
        withDio: stack.contains(_kDio),
        withFirestore: stack.contains(_kFirestore),
        withFirebaseAuth: stack.contains(_kFirebaseAuth),
        withAuthFeature: stack.contains(_kAuthFeature),
        withFirebaseAuthFeature:
            stack.contains(_kAuthFeature) && stack.contains(_kFirebaseAuth),
        withLocalCache: stack.contains(_kOfflineFirst),
      ),
    );
    await FileUtils.writeFile(
      p.join(c, 'di', 'core_module.dart'),
      templates.coreModule(
        withMedia: stack.contains(_kMediaService),
        withUrlLauncher: stack.contains(_kLaunchUrlService),
        withNotifications: stack.contains(_kNotificationsService),
        withFirebaseNotifications: stack.contains(_kFirebaseNotifications),
        withDebouncer: stack.contains(_kDebouncerService),
        withBiometric: stack.contains(_kBiometricAuth),
        withZeroTapSignIn: _zeroTapSignIn(stack),
        withLlm: stack.contains(_kLocalAi),
        withAppLifecycle: stack.contains(_kAppLifecycle),
        withConnectivity:
            stack.contains(_kOfflineGate) || stack.contains(_kSync),
        withPreferences: _wantsPreferences(stack),
        withLocalCache: stack.contains(_kOfflineFirst),
        withSync: stack.contains(_kSync),
        withAnalytics: stack.contains(_kAnalytics),
        withMixpanel: stack.contains(_kMixpanel),
        withAnalyticsConsent: stack.contains(_kAnalytics),
        withAppInfo: true,
        withFeatureFlags: stack.contains(_kFeatureFlags),
        flagsFromFirestore: stack.contains(_kFirestore),
        services: _services(stack),
        serviceVariant: _serviceVariant(stack),
      ),
    );
    await FileUtils.writeFile(
      p.join(c, 'di', 'data_module.dart'),
      templates.dataModule(
        withDio: stack.contains(_kDio),
        withFirestore: stack.contains(_kFirestore),
        withAuthFeature: stack.contains(_kAuthFeature),
        withFirebaseAuthFeature:
            stack.contains(_kAuthFeature) && stack.contains(_kFirebaseAuth),
        withFirebaseNotifications: stack.contains(_kFirebaseNotifications),
        withLocalCache: stack.contains(_kOfflineFirst),
        withZeroTapSignIn: _zeroTapSignIn(stack),
      ),
    );
    if (templates.hasPresentationModule) {
      await FileUtils.writeFile(
        p.join(c, 'di', 'presentation_module.dart'),
        templates.presentationModule(
          withAuthFeature: stack.contains(_kAuthFeature),
          withLocalization: stack.contains(_kLocalizations),
        ),
      );
    }
  }

  Future<void> _buildShared(
    String libPath,
    Set<String> stack,
    StateManagement stateManagement,
  ) async {
    final hasRouter = stack.contains(_kRouter);

    // Taken from the checklist rather than from disk: in a dry run nothing has
    // been written yet, so detection would report every option as absent.
    final variants = WidgetVariants(
      hasBiometric: stack.contains(_kBiometricAuth),
      hasFirestore: stack.contains(_kFirestore),
      hasDio: stack.contains(_kDio),
      hasDarkTheme: stack.contains(_kDarkTheme),
      hasPreferences: _wantsPreferences(stack),
      // Written by _buildConfig, which runs first.
      // AppDesign is written by _buildCore, with the curves.
      // And ApiConstants, with every path this checklist calls.
      apiEndpoints: CoreTemplates.declaredEndpoints(_apiConstants(stack)),
      stateManagement: stateManagement,
    );

    // Only the common set (see WidgetCatalog) is scaffolded here; the rest of
    // the kit is added on demand with `moarch create widget <name>`.
    final specs = [
      ...WidgetCatalog.commonFor(stateManagement),
      if (stack.contains(_kMaintenanceGate))
        ...WidgetCatalog.resolve([
          'maintenance-gate',
        ], stateManagement: stateManagement),
      if (stack.contains(_kUpdateGate))
        ...WidgetCatalog.resolve([
          'update-gate',
        ], stateManagement: stateManagement),
      if (stack.contains(_kMoAdapt))
        ...WidgetCatalog.resolve([
          'mo-adapt',
        ], stateManagement: stateManagement),
      if (stack.contains(_kOnboarding))
        ...WidgetCatalog.resolve([
          'onboarding-gate',
        ], stateManagement: stateManagement),
      if (stack.contains(_kSignaturePad))
        ...WidgetCatalog.resolve([
          'signature-pad',
        ], stateManagement: stateManagement),
      // SyncStatusBanner is an AppBanner.
      if (stack.contains(_kSync))
        ...WidgetCatalog.resolve(['banner'], stateManagement: stateManagement),
    ];

    for (final spec in {for (final spec in specs) spec.name: spec}.values) {
      if (spec.needsRouter && !hasRouter) {
        _logger.info(
          '  Skipped ${spec.title} (needs the GoRouter option) — add it later '
          'with: moarch create widget ${spec.name}',
        );
        continue;
      }
      await FileUtils.writeFile(
        spec.pathIn(libPath),
        WidgetCatalog.sourceFor(spec, variants),
      );
    }

    // A catalog of the whole UI kit and how to scaffold the rest on demand.
    await FileUtils.writeFile(
      p.join(p.dirname(libPath), 'docs', 'UI_KIT.md'),
      WidgetCatalog.markdown(),
    );
  }
}
