import '../utils/checklist.dart';
import '../utils/init_presets.dart';
import '../utils/service_options.dart';
import '../utils/state_management.dart';
import 'init_options.dart';

/// The questions `moarch init` asks.
abstract final class InitChecklists {
  /// Asks for the project type, the state management and the options, leaving
  /// out what [presetFlag] and [stateFlag] already answered.
  ///
  /// Throws a [ChecklistCancelled] when the user backs out.
  static ({Set<String> options, StateManagement stateManagement}) ask({
    required String? presetFlag,
    required StateManagement? stateFlag,
  }) {
    var stateManagement = stateFlag ?? StateManagement.riverpod;
    // Asked before anything else: it only pre-ticks and locks what the
    // checklists below offer, so it is answered once, up front.
    InitPreset? preset;
    if (presetFlag != null) {
      preset = initPresets.firstWhere((each) => each.slug == presetFlag);
    } else {
      final choice = Checklist.chooseOne(
        title: '  Project type:',
        items: [
          const ChecklistItem(
            'Let me decide',
            description: 'The usual defaults; tick everything yourself below.',
          ),
          for (final each in initPresets)
            ChecklistItem(each.name, description: each.description),
        ],
      );
      preset = choice == 0 ? null : initPresets[choice - 1];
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
            InitOptions.riverpod,
            defaultOn: true,
            description:
                'An AsyncNotifier + runAction per feature, over a '
                'get_it service locator.',
            excludes: {InitOptions.bloc},
          ),
          const ChecklistItem(
            InitOptions.bloc,
            defaultOn: false,
            description:
                'A sealed event family and a Bloc per feature, '
                'over the same get_it locator. Adds bloc_lint.',
            excludes: {InitOptions.riverpod},
          ),
        ],
      );
      // Neither ticked is not a third stack — it is the default.
      stateManagement = stateChoice.contains(InitOptions.bloc)
          ? StateManagement.bloc
          : StateManagement.riverpod;
    }

    final backend = Checklist.prompt(
      title: '  Backend / networking:',
      preselected: preselected,
      locked: locked,
      lockedReason: lockedReason,
      items: [
        const ChecklistItem(
          InitOptions.dio,
          defaultOn: true,
          description:
              'REST client with retry + secure-storage auth interceptor.',
        ),
        const ChecklistItem(
          InitOptions.firestore,
          defaultOn: false,
          description: 'Cloud Firestore provider (requires Firebase setup).',
        ),
        const ChecklistItem(
          InitOptions.firebaseAuth,
          defaultOn: false,
          description: 'FirebaseAuth provider (requires Firebase setup).',
        ),
        const ChecklistItem(
          InitOptions.crashlytics,
          defaultOn: false,
          description:
              'Crash reporting wired into the error handlers (requires Firebase setup).',
        ),
        const ChecklistItem(
          InitOptions.sentry,
          defaultOn: false,
          description:
              'Errors to Sentry from release builds, each tagged with the '
              'request ID the backend logged it under (SENTRY_DSN at build '
              'time; no Firebase needed).',
        ),
        const ChecklistItem(
          InitOptions.analytics,
          defaultOn: false,
          description:
              'Events and screen views through an AnalyticsService, '
              'collected once the user agrees (requires Firebase setup).',
        ),
        const ChecklistItem(
          InitOptions.mixpanel,
          defaultOn: false,
          description:
              'The same events to Mixpanel as well (needs Firebase '
              'Analytics; MIXPANEL_TOKEN at build time).',
        ),
        const ChecklistItem(
          InitOptions.offlineFirst,
          defaultOn: false,
          description:
              'A drift database: REST features cache into it and read '
              'it offline; without an API, features keep their records '
              'in it.',
        ),
        const ChecklistItem(
          InitOptions.sync,
          defaultOn: false,
          description:
              'Writes land in the cache at once and are queued; sent on '
              'reconnect, resume and every ~15 min in the background '
              '(needs Dio and the cache above).',
        ),
        const ChecklistItem(
          InitOptions.encryptedDb,
          defaultOn: false,
          description:
              'The cache (and the queue) encrypted at rest, with a key '
              'kept in the Keychain / Keystore (needs the cache above).',
        ),
        const ChecklistItem(
          InitOptions.localAi,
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
          InitOptions.authFeature,
          defaultOn: true,
          description:
              'Follows the backend above: Firebase Auth (email/password + Google) '
              'when selected, otherwise REST with tokens in secure storage.',
        ),
        const ChecklistItem(
          InitOptions.appleSignIn,
          defaultOn: false,
          description:
              'For the REST auth feature: the Apple sheet, then its '
              'identity token POSTed to /auth/apple. Your backend verifies '
              'it. (Firebase auth always has Apple sign-in.)',
        ),
        const ChecklistItem(
          InitOptions.googleSignIn,
          defaultOn: false,
          description:
              'For the REST auth feature: the Google sheet, then its '
              'ID token POSTed to /auth/google. Your backend verifies '
              'it. (Firebase auth always has Google sign-in.)',
        ),
        const ChecklistItem(
          InitOptions.zeroTapSignIn,
          defaultOn: true,
          description:
              'For the REST auth feature: a new Android phone opens signed '
              'in. Google Play requires it from April 2027 of every app '
              'with sign-in, except permanently private ones. Your backend '
              'needs four endpoints (docs/AUTH.md).',
        ),
        const ChecklistItem(
          InitOptions.router,
          defaultOn: true,
          description: 'GoRouter with an auth-aware redirect.',
        ),
        const ChecklistItem(
          InitOptions.workflows,
          defaultOn: true,
          description:
              'GitHub Actions: CI, a supply-chain report, and signed '
              'iOS and Android builds uploaded to TestFlight and Google '
              "Play's internal track.",
        ),
        const ChecklistItem(
          InitOptions.landingSite,
          defaultOn: false,
          description:
              'Drafts of the pages both stores ask for, in site/, and a '
              'workflow that publishes them. Leave it off when a web '
              'team makes them.',
        ),
        const ChecklistItem(
          InitOptions.storeScreenshots,
          defaultOn: false,
          description:
              'A flow that takes the store screenshots on your '
              'emulator or simulator, and lanes that upload them.',
        ),
        const ChecklistItem(
          InitOptions.codePush,
          defaultOn: false,
          description:
              'Dart fixes sent without a store review: a workflow for '
              'Android and a guide (needs a Shorebird account).',
        ),
        const ChecklistItem(
          InitOptions.mediaService,
          defaultOn: false,
          description: 'Image/file picker with permission handling.',
        ),
        const ChecklistItem(
          InitOptions.launchUrlService,
          defaultOn: false,
          description: 'Open external links/URLs.',
        ),
        ChecklistItem(
          InitOptions.debouncerService,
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
          InitOptions.notificationsService,
          defaultOn: false,
          description: 'Local push notifications.',
        ),
        const ChecklistItem(
          InitOptions.appLifecycle,
          defaultOn: false,
          description:
              'Foreground/background as streams, so blocs and '
              'notifiers can re-read what went stale while the app was '
              'away (e.g. after a push).',
        ),
        const ChecklistItem(
          InitOptions.firebaseNotifications,
          defaultOn: false,
          description:
              'Remote push notifications via Firebase Cloud Messaging (requires Firebase setup).',
        ),
        const ChecklistItem(
          InitOptions.biometricAuth,
          defaultOn: false,
          description:
              'Face ID / fingerprint via local_auth, wired into AppButton through beforePressed.',
        ),
        const ChecklistItem(
          InitOptions.maintenanceGate,
          defaultOn: false,
          description:
              'Empties the app while a backend flag says maintenance; '
              'fails open if the flag cannot be read.',
        ),
        const ChecklistItem(
          InitOptions.updateGate,
          defaultOn: false,
          description:
              'Replaces the app with an "update required" screen '
              'while the installed version is below a backend minimum; '
              'fails open if it cannot be read.',
        ),
        const ChecklistItem(
          InitOptions.featureFlags,
          defaultOn: false,
          description:
              'Typed switches read from the backend (the gates\' '
              'source: Firestore or a REST endpoint), with defaults '
              'while it cannot be read.',
        ),
        const ChecklistItem(
          InitOptions.offlineGate,
          defaultOn: false,
          description:
              'Covers the app with an offline screen while there is no '
              'connection (the app stays mounted underneath), and a hook '
              'in main.dart that runs when it comes back — for a sync.',
        ),
        const ChecklistItem(
          InitOptions.deepLinks,
          defaultOn: false,
          description:
              'https links open the app on the matching route (needs the '
              'router): the Android intent filter, and docs/DEEP_LINKS.md '
              'for the iOS capability and the files your domain hosts.',
        ),
        const ChecklistItem(
          InitOptions.moAdapt,
          defaultOn: true,
          description:
              'Wraps the app so every fixed dimension scales '
              'proportionally to the screen from a 390×844 design frame.',
        ),
        const ChecklistItem(
          InitOptions.darkTheme,
          defaultOn: false,
          description:
              'A dark half for AppDesign and AppTheme, and the user\'s '
              'light / dark / system choice saved across launches '
              '(PreferencesService). Off leaves one brand theme and no '
              'switch; add both later with `moarch create theme --dark`.',
        ),
        const ChecklistItem(
          InitOptions.localizations,
          defaultOn: false,
          description: 'l10n scaffolding with English + Portuguese .arb files.',
          excludes: {InitOptions.easyLocalization},
        ),
        const ChecklistItem(
          InitOptions.easyLocalization,
          defaultOn: false,
          description:
              'easy_localization with English + Portuguese JSON files in assets/translations.',
          excludes: {InitOptions.localizations},
        ),
        const ChecklistItem(
          InitOptions.agents,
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
          InitOptions.pinning,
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
          InitOptions.onboarding,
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
          InitOptions.signaturePad,
          defaultOn: false,
          description:
              'AppSignaturePad in the UI kit: sign with a finger, export '
              'a PNG.',
        ),
      ],
    );

    return (
      options: {...backend, ...features, ...security, ...product},
      stateManagement: stateManagement,
    );
  }
}
