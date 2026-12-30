import '../../utils/dart_source.dart';

/// The Riverpod flavor of the app-level templates: the entry point, the
/// shared runAction notifier base, the GoRouter setup and the DI wiring that
/// Riverpod itself provides. `templates/bloc/app_templates.dart` mirrors this
/// class for flutter_bloc + get_it projects.
class AppTemplates {
  AppTemplates._();

  /// Returns the generated mainDart template.
  ///
  /// [withLocalization] (flutter_localizations) and [withEasyLocalization]
  /// are mutually exclusive; if both are set, easy_localization wins.
  static String mainDart({
    bool withRouter = true,
    bool withLocalization = false,
    bool withEasyLocalization = false,
    bool withNotificationsService = false,
    bool withFirebaseNotifications = false,
    bool withCrashlytics = false,
    bool withSentry = false,
    bool withFirebase = false,
    bool withMaintenanceGate = false,
    bool withUpdateGate = false,
    bool withOnboarding = false,
    bool withAnalyticsConsent = false,
    bool withMoAdapt = false,
    bool withDarkTheme = false,
    bool withThemeMode = false,
    bool withOfflineGate = false,
    bool withSync = false,
    bool? withSyncStatus,
  }) {
    if (withEasyLocalization) withLocalization = false;
    // A project may have deleted sync_status.dart and kept the sync.
    final syncStatus = withSyncStatus ?? withSync;
    // The saved choice only means something with two themes to choose from.
    withThemeMode = withThemeMode && withDarkTheme;

    // Crashlytics has always initialized Firebase on its own; Firestore and
    // Firebase Auth need the same call, or the first provider read throws
    // "No Firebase App '[DEFAULT]' has been created".
    final needsFirebaseInit = withFirebase || withCrashlytics;

    final localizationImports = withEasyLocalization
        ? "\nimport 'package:easy_localization/easy_localization.dart';\n"
        : withLocalization
        ? "\nimport 'l10n/app_localizations.dart';\nimport 'l10n/l10n.dart';\nimport 'core/services/language_service.dart';\n"
        : '';

    final easyLocalizationInit = withEasyLocalization
        ? '\n  await EasyLocalization.ensureInitialized();\n'
        : '';

    // The services come out of the locator now, so nothing in main() needs a
    // container of its own: one `ProviderScope` over the whole app is all
    // Riverpod is here for.
    const rootScope = 'const ProviderScope(retry: _noRetry, child: App())';

    // MoAdapt is the outermost widget so the entire app — EasyLocalization,
    // provider scopes, MaterialApp — renders in design-space coordinates.
    final String runAppCall;
    if (withEasyLocalization && withMoAdapt) {
      runAppCall =
          '''runApp(
    MoAdapt(
      designSize: const Size(412, 924),
      child: EasyLocalization(
        supportedLocales: const [Locale('en'), Locale('pt')],
        path: 'assets/translations',
        fallbackLocale: const Locale('en'),
        child: $rootScope,
      ),
    ),
  );''';
    } else if (withEasyLocalization) {
      runAppCall =
          '''runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('pt')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      child: $rootScope,
    ),
  );''';
    } else if (withMoAdapt) {
      // The whole tree is const, so the const keyword moves to MoAdapt.
      runAppCall = '''runApp(
    const MoAdapt(
      designSize: Size(412, 924),
      child: ProviderScope(retry: _noRetry, child: App()),
    ),
  );''';
    } else {
      runAppCall = 'runApp($rootScope);';
    }

    final notificationImport = withNotificationsService
        ? "\nimport 'core/services/notifications_service.dart';"
        : '';

    final firebaseNotificationImport = withFirebaseNotifications
        ? "\nimport 'core/services/firebase_notifications_service.dart';"
        : '';

    final withAnyNotifications =
        withNotificationsService || withFirebaseNotifications;

    // Called after the Firebase block so the FCM service finds an app already
    // there; it only initializes Firebase itself when no one else has.
    final notificationInit = withAnyNotifications
        ? '\n  await _initNotifications();\n'
        : '';

    final notificationsBootstrap = withAnyNotifications
        ? '''
Future<void> _initNotifications() async {
${[if (withNotificationsService) _guardedInit('NotificationService', 'Notifications'), if (withFirebaseNotifications) _guardedInit('FirebaseNotificationsService', 'FCM')].join('\n\n')}
}

'''
        : '';

    final firebaseImports = [
      if (needsFirebaseInit)
        "\nimport 'package:firebase_core/firebase_core.dart';",
      if (withCrashlytics)
        "\nimport 'package:firebase_crashlytics/firebase_crashlytics.dart';",
    ].join();

    // One initializeApp for every Firebase service the project selected. It
    // runs before setupInjector() so the locator can register the instances.
    final firebaseInit = needsFirebaseInit
        ? '''

  // Run `flutterfire configure`, then pass DefaultFirebaseOptions.currentPlatform.
  await Firebase.initializeApp();${withCrashlytics ? '''

  // Only report crashes from release builds.
  await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(!kDebugMode);''' : ''}
'''
        : '';

    final crashlyticsUncaught = withCrashlytics
        ? '\n    FirebaseCrashlytics.instance.recordError(error, stackTrace, fatal: true);'
        : '';

    final crashlyticsFlutterError = withCrashlytics
        ? '\n    FirebaseCrashlytics.instance.recordFlutterFatalError(details);'
        : '';

    // Sentry starts before the handlers below are installed, and those
    // handlers replace its own; so each of them reports to it explicitly.
    final sentryImport = withSentry
        ? "\nimport 'package:sentry_flutter/sentry_flutter.dart';"
        : '';
    final sentryInit = withSentry
        ? '''

  // Off unless the DSN is given at build time: --dart-define=SENTRY_DSN=https://…
  await SentryFlutter.init((options) {
    options
      ..dsn = kReleaseMode ? const String.fromEnvironment('SENTRY_DSN') : ''
      ..tracesSampleRate = 0.1
      // AppException reports every failed call once, with its request ID.
      ..captureFailedRequests = false;
  });
'''
        : '';
    final sentryUncaught = withSentry
        ? '\n    Sentry.captureException(error, stackTrace: stackTrace);'
        : '';
    final sentryFlutterError = withSentry
        ? '\n    Sentry.captureException(details.exception, stackTrace: details.stack);'
        : '';

    final appTextsImport = withLocalization || withEasyLocalization
        ? "import 'core/constants/app_texts.dart';\n"
        : '';
    final followTexts = withLocalization || withEasyLocalization
        ? '        AppTexts.follow(context);\n'
        : '';
    final localizationConfig = withEasyLocalization
        ? '''
      locale: context.locale,
      supportedLocales: context.supportedLocales,
      // easy_localization still bundles the framework's delegates, which material_ui cannot read.
      localizationsDelegates: [
        EasyLocalization.of(context)!.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
'''
        : withLocalization
        ? '''
      locale: locale,
      supportedLocales: L10n.all,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
'''
        : '';

    final localizationWatch = withEasyLocalization
        ? '''
// Translate with 'welcome'.tr()
// Switch language with context.setLocale(const Locale('pt'));
'''
        : withLocalization
        ? '''
final locale = ref.watch(languageProvider).locale;
'''
        : '';

    final maintenanceImport = [
      if (withMaintenanceGate)
        "\nimport 'shared/widgets/maintenance_gate.dart';",
      if (withUpdateGate) "\nimport 'shared/widgets/update_gate.dart';",
      if (withOnboarding) "\nimport 'shared/widgets/onboarding_gate.dart';",
      if (withAnalyticsConsent)
        "\nimport 'shared/widgets/analytics_consent_gate.dart';",
      if (withOfflineGate) ...[
        "\nimport 'core/services/connectivity_service.dart';",
        "\nimport 'shared/widgets/offline_gate.dart';",
      ],
      if (withSync) ...[
        "\nimport 'core/sync/background_sync.dart';",
        "\nimport 'core/sync/sync_service.dart';",
      ],
      if (syncStatus) "\nimport 'shared/widgets/sync_status.dart';",
    ].join();

    final moAdaptImport = [
      if (withMoAdapt) "\nimport 'shared/widgets/mo_adapt.dart';",
      if (withThemeMode) "\nimport 'core/services/theme_mode_service.dart';",
    ].join();

    // With one palette there is no second ThemeData to hand MaterialApp, and
    // no themeMode worth setting: every mode would resolve to the same theme.
    final themeConfig = withDarkTheme
        ? '''
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ${withThemeMode ? 'ref.watch(themeModeProvider)' : 'ThemeMode.system'},'''
        : '''
      theme: AppTheme.light,''';

    // Inside `builder`, so it wraps the Navigator rather than sitting in a
    // route: a gate below the Navigator could be pushed on top of.
    // Maintenance outermost: while the backend is down there is no point
    // telling anyone to update first. Offline innermost: it covers the app
    // rather than replacing it, and the other two cannot read their flags
    // offline anyway (they fail open).
    final maintenanceOpen = [
      if (withMaintenanceGate) 'MaintenanceGate(child: ',
      if (withUpdateGate) 'UpdateGate(child: ',
      // After the two that can block the app outright.
      if (withOnboarding) 'OnboardingGate(child: ',
      if (withOfflineGate) 'OfflineGate(child: ',
      // Once the app is there to answer about.
      if (withAnalyticsConsent) 'AnalyticsConsentGate(child: ',
      // Toasts the writes the server refused, wherever the user is.
      if (syncStatus) 'SyncStatusListener(child: ',
    ].join();
    final maintenanceClose =
        ')' *
        ((withMaintenanceGate ? 1 : 0) +
            (withUpdateGate ? 1 : 0) +
            (withOnboarding ? 1 : 0) +
            (withOfflineGate ? 1 : 0) +
            (withAnalyticsConsent ? 1 : 0) +
            (syncStatus ? 1 : 0));

    // Offline sync: the queue is sent now, on every reconnect and resume, and
    // from the background task.
    final syncStart = withSync
        ? '''

  getIt<SyncService>().start();
  await registerBackgroundSync();
'''
        : '';

    // The app-wide "back online" hook. The locator is up by now.
    final reconnectHook = withOfflineGate
        ? '''

  getIt<ConnectivityService>().onReconnect(() async {
    // TODO: sync what changed while offline.
  });
'''
        : '';

    if (withRouter) {
      return DartSource.format('''
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';$localizationImports$notificationImport$firebaseNotificationImport$firebaseImports$sentryImport
import 'config/di/injector.dart';
${appTextsImport}import 'core/utils/app_logger.dart';
import 'shared/widgets/error_view.dart';$maintenanceImport$moAdaptImport
import 'config/theme/app_theme.dart';
import 'config/router/app_router.dart';

Future<void> main() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
$easyLocalizationInit$firebaseInit$sentryInit
  // Installed first, so nothing on the way to runApp() dies unreported.
  _installErrorHandlers();

  await setupInjector();
$notificationInit$reconnectHook$syncStart
  $runAppCall

  // After runApp, so the splash gives way to a painted first frame.
  FlutterNativeSplash.remove();
}

// Riverpod would retry a failed load ten times, with the skeleton up all along.
Duration? _noRetry(int retryCount, Object error) => null;

void _installErrorHandlers() {
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    appLogger.e('[Uncaught error]', error: error, stackTrace: stackTrace);$crashlyticsUncaught$sentryUncaught
    if (kDebugMode) return false; // false = let Flutter crash normally in dev
    return true; // true = swallow in prod, app stays alive
  };

  FlutterError.onError = (details) {
    appLogger.e('[Flutter error]', error: details.exception, stackTrace: details.stack);$crashlyticsFlutterError$sentryFlutterError
    if (kDebugMode) {
      FlutterError.presentError(details);
    }
  };

  ErrorWidget.builder = (details) {
    if (kDebugMode) return ErrorWidget(details.exception);
    return const Scaffold(body: ErrorView());
  };
}

${notificationsBootstrap}class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    $localizationWatch

    // To reset ALL app state on logout, key a ProviderScope by your session:
    // final sessionKey = ref.watch(
    //   authNotifierProvider.select((auth) => auth.value?.authenticated ?? ''),
    // );

    return MaterialApp.router(
      title: 'App',
$themeConfig
$localizationConfig      routerConfig: router,
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
$followTexts        final systemScaler = MediaQuery.textScalerOf(context);
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            // WCAG's bar for resizable text: up to 2x.
            textScaler: systemScaler.clamp(maxScaleFactor: 2),
            alwaysUse24HourFormat: true,
          ),
          //   ProviderScope(key: ValueKey(sessionKey), child: child!)
          child: ${maintenanceOpen}child!$maintenanceClose,
        );
      },
    );
  }
}
''');
    }

    return DartSource.format('''
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';$localizationImports$notificationImport$firebaseNotificationImport$firebaseImports$sentryImport
import 'config/di/injector.dart';
${appTextsImport}import 'core/utils/app_logger.dart';
import 'shared/widgets/error_view.dart';$maintenanceImport$moAdaptImport
import 'config/theme/app_theme.dart';

Future<void> main() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
$easyLocalizationInit$firebaseInit$sentryInit
  // Installed first, so nothing on the way to runApp() dies unreported.
  _installErrorHandlers();

  await setupInjector();
$notificationInit$reconnectHook$syncStart
  $runAppCall

  // After runApp, so the splash gives way to a painted first frame.
  FlutterNativeSplash.remove();
}

// Riverpod would retry a failed load ten times, with the skeleton up all along.
Duration? _noRetry(int retryCount, Object error) => null;

void _installErrorHandlers() {
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    appLogger.e('[Uncaught error]', error: error, stackTrace: stackTrace);$crashlyticsUncaught$sentryUncaught
    if (kDebugMode) return false; // false = let Flutter crash normally in dev
    return true; // true = swallow in prod, app stays alive
  };

  FlutterError.onError = (details) {
    appLogger.e('[Flutter error]', error: details.exception, stackTrace: details.stack);$crashlyticsFlutterError$sentryFlutterError
    if (kDebugMode) {
      FlutterError.presentError(details);
    }
  };

  ErrorWidget.builder = (details) {
    if (kDebugMode) return ErrorWidget(details.exception);
    return const Scaffold(body: ErrorView());
  };
}

${notificationsBootstrap}class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    $localizationWatch

    // To reset ALL app state on logout, key a ProviderScope by your session:
    // final sessionKey = ref.watch(
    //   authNotifierProvider.select((auth) => auth.value?.authenticated ?? ''),
    // );

    return MaterialApp(
      title: 'App',
$themeConfig
$localizationConfig      debugShowCheckedModeBanner: false,
      builder: (context, child) {
$followTexts        final systemScaler = MediaQuery.textScalerOf(context);
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            // WCAG's bar for resizable text: up to 2x.
            textScaler: systemScaler.clamp(maxScaleFactor: 2),
            alwaysUse24HourFormat: true,
          ),
          //   ProviderScope(key: ValueKey(sessionKey), child: child!)
          child: ${maintenanceOpen}child!$maintenanceClose,
        );
      },
      // TODO: set your home widget
    );
  }
}
''');
  }

  /// One `init()` call wrapped in its own guard, so a plugin that throws only
  /// costs its own service rather than every one after it.
  static String _guardedInit(String type, String scope) =>
      '''  try {
    await getIt<$type>().init();
  } catch (error, stackTrace) {
    appLogger.e(
      '[$scope] init failed',
      error: error,
      stackTrace: stackTrace,
    );
  }''';

  /// Returns the generated actionNotifier template — the shared runAction
  /// helper used by all feature notifiers.
  static String actionNotifier() => r'''
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/app_texts.dart';
import '../errors/app_exception.dart';

/// Contract for states usable with [ActionNotifierMixin.runAction].
abstract interface class ActionState<T> {
  T copyWithLoading({required bool isLoading});
  T copyWithError(String message);
}

/// Shared loading/error handling for AsyncNotifier actions.
mixin ActionNotifierMixin<S extends ActionState<S>> on AsyncNotifier<S> {
  /// Runs [action] with shared loading/error handling, then puts what it
  /// returned on the state with [onDone].
  ///
  /// `current` is the state once [action] is done, with whatever changed on it
  /// meanwhile. Cancelling is not a failure.
  Future<void> runAction<R>(
    Future<R> Function() action, {
    S Function(S current, R result)? onDone,
  }) async {
    final before = state.value;
    if (before == null) return;
    state = AsyncData(before.copyWithLoading(isLoading: true));
    final S Function(S current) finish = await _outcomeOf(action, onDone);
    if (!ref.mounted) return;
    final current = (state.value ?? before).copyWithLoading(isLoading: false);
    state = AsyncData(finish(current));
  }

  Future<S Function(S current)> _outcomeOf<R>(
    Future<R> Function() action,
    S Function(S current, R result)? onDone,
  ) async {
    try {
      final result = await action();
      return (S current) => onDone?.call(current, result) ?? current;
    } on CancelledException {
      return (S current) => current;
    } on AppException catch (e) {
      return (S current) => current.copyWithError(e.message);
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
      return (S current) =>
          current.copyWithError(AppTexts.current.unexpectedError);
    }
  }
}
''';

  /// `lib/core/services/theme_mode_service.dart` — the user's light / dark /
  /// system choice, saved across launches. Only with the dark theme: with one
  /// palette every mode resolves to the same theme.
  static String themeModeService() => '''
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/di/injector.dart';
import 'preferences_service.dart';

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// The user's light / dark / system choice, saved across launches:
/// `ref.read(themeModeProvider.notifier).setMode(ThemeMode.dark)`.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const _key = 'theme_mode';

  PreferencesService get _prefs => getIt<PreferencesService>();

  /// The saved choice, or the system's until the user makes one.
  @override
  ThemeMode build() =>
      ThemeMode.values.asNameMap()[_prefs.getString(_key)] ?? ThemeMode.system;

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    await _prefs.setString(_key, mode.name);
  }
}
''';

  /// Returns a language service scaffold.
  static String languageService() => '''
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

final languageProvider = NotifierProvider<LanguageService, LanguageState>(
  LanguageService.new,
);

class LanguageState {
  const LanguageState({required this.locale});

  final Locale locale;
}

class LanguageService extends Notifier<LanguageState> {
  @override
  LanguageState build() {
    // TODO: load the saved locale (e.g. from secure storage) if you persist it.
    return const LanguageState(locale: Locale('en'));
  }

  Future<void> changeLanguage(String languageCode) async {
    state = LanguageState(locale: Locale(languageCode));
  }
}
''';
}
