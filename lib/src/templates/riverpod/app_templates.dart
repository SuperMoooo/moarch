import '../../utils/dart_source.dart';
import '../core/analytics_templates.dart';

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
    bool withMoAdapt = false,
    bool withDarkTheme = false,
    bool withThemeMode = false,
    bool withOfflineGate = false,
    bool withSync = false,
    bool? withSyncStatus,
  }) {
    if (withEasyLocalization) withLocalization = false;
    // A project from before sync_status.dart existed has sync but no
    // listener to mount, until `moarch doctor --fix` writes it.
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
    const rootScope = 'const ProviderScope(child: App())';

    // MoAdapt is the outermost widget so the entire app — EasyLocalization,
    // provider scopes, MaterialApp — renders in design-space coordinates.
    final String runAppCall;
    if (withEasyLocalization && withMoAdapt) {
      runAppCall =
          '''runApp(
    MoAdapt(
      // The design frame every dimension scales from. Tune with scaleMode /
      // minScale / maxScale.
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
      // The design frame every dimension scales from. Tune with scaleMode /
      // minScale / maxScale.
      designSize: Size(412, 924),
      child: ProviderScope(child: App()),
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
/// Failures are logged and the app carries on without notifications.
/// Permission is asked later, via `requestPermissions()` after onboarding.${withFirebaseNotifications ? '\n/// On iOS FCM has no token until that is accepted.' : ''}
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

  // Run `flutterfire configure`, then pass the generated options:
  // Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)
  await Firebase.initializeApp();${withCrashlytics ? '''

  // Only report crashes from release builds.
  await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(!kDebugMode);''' : ''}
'''
        : '';

    final crashlyticsUncaught = withCrashlytics
        ? '\n    FirebaseCrashlytics.instance.recordError(error, st, fatal: true);'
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

  // Errors go to Sentry from release builds, when the DSN is given at build
  // time: --dart-define=SENTRY_DSN=https://… An empty DSN turns Sentry off.
  await SentryFlutter.init((options) {
    options
      ..dsn = kReleaseMode ? const String.fromEnvironment('SENTRY_DSN') : ''
      // A share of the calls traced; their trace headers reach the backend.
      ..tracesSampleRate = 0.1
      // AppException reports every failed call once, with its request ID.
      ..captureFailedRequests = false;
  });
'''
        : '';
    final sentryUncaught = withSentry
        ? '\n    Sentry.captureException(error, stackTrace: st);'
        : '';
    final sentryFlutterError = withSentry
        ? '\n    Sentry.captureException(details.exception, stackTrace: details.stack);'
        : '';

    final localizationConfig = withEasyLocalization
        ? '''
      locale: context.locale,
      supportedLocales: context.supportedLocales,
      // The Material, Cupertino and Widgets delegates come from material_ui
      // now; easy_localization still bundles the framework's, which the
      // material_ui widgets cannot read.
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
        // Material, Cupertino and Widgets, from material_ui.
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
//final l10n = AppLocalizations.of(context);
'''
        : '';

    final maintenanceImport = [
      if (withMaintenanceGate)
        "\nimport 'shared/widgets/maintenance_gate.dart';",
      if (withUpdateGate) "\nimport 'shared/widgets/update_gate.dart';",
      if (withOnboarding) "\nimport 'shared/widgets/onboarding_gate.dart';",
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
      // One brand theme. `moarch create theme --dark` adds the dark half.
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
      // Toasts the writes the server refused, wherever the user is.
      if (syncStatus) 'SyncStatusListener(child: ',
    ].join();
    final maintenanceClose =
        ')' *
        ((withMaintenanceGate ? 1 : 0) +
            (withUpdateGate ? 1 : 0) +
            (withOnboarding ? 1 : 0) +
            (withOfflineGate ? 1 : 0) +
            (syncStatus ? 1 : 0));

    // Offline sync: the queue is sent now, on every reconnect and resume, and
    // from the background task.
    final syncStart = withSync
        ? '''

  // Sends what was saved offline: now, on reconnect, on resume, and from the
  // background task (docs/SYNC_SETUP.md).
  getIt<SyncService>().start();
  await registerBackgroundSync();
'''
        : '';

    // The app-wide "back online" hook. The locator is up by now.
    final reconnectHook = withOfflineGate
        ? '''

  // Runs each time the device comes back online (not on start): sync what was
  // saved offline, retry what failed.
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
import 'core/utils/app_logger.dart';
import 'shared/widgets/error_view.dart';$maintenanceImport$moAdaptImport
import 'config/theme/app_theme.dart';
import 'config/router/app_router.dart';

Future<void> main() async {
  // Preserve the splash before anything else runs.
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
$easyLocalizationInit$firebaseInit$sentryInit
  // Installed first, so nothing on the way to runApp() dies unreported.
  PlatformDispatcher.instance.onError = (error, st) {
    appLogger.e('[Uncaught error]', error: error, stackTrace: st);$crashlyticsUncaught$sentryUncaught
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

  // Registers every repository, datasource and service. Firebase is up by
  // this point, so the locator can hand out its instances.
  await setupInjector();
$notificationInit$reconnectHook$syncStart
  $runAppCall

  // After runApp, so the splash gives way to a painted first frame.
  FlutterNativeSplash.remove();
}

${notificationsBootstrap}class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    $localizationWatch

    // To reset ALL app state on logout, key a ProviderScope by your session:
    // final sessionKey = ref.watch(
    //   authNotifierProvider.select((s) => s.value?.authenticated ?? ''),
    // );

    return MaterialApp.router(
      title: 'App',
$themeConfig
$localizationConfig      routerConfig: router,
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        final systemScaler = MediaQuery.textScalerOf(context);
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            // Follows the system font size up to 2x, the bar WCAG sets for
            // resizable text; the kit's controls grow with their labels.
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
import 'core/utils/app_logger.dart';
import 'shared/widgets/error_view.dart';$maintenanceImport$moAdaptImport
import 'config/theme/app_theme.dart';

Future<void> main() async {
  // Preserve the splash before anything else runs.
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
$easyLocalizationInit$firebaseInit$sentryInit
  // Installed first, so nothing on the way to runApp() dies unreported.
  PlatformDispatcher.instance.onError = (error, st) {
    appLogger.e('[Uncaught error]', error: error, stackTrace: st);$crashlyticsUncaught$sentryUncaught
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

  // Registers every repository, datasource and service. Firebase is up by
  // this point, so the locator can hand out its instances.
  await setupInjector();
$notificationInit$reconnectHook$syncStart
  $runAppCall

  // After runApp, so the splash gives way to a painted first frame.
  FlutterNativeSplash.remove();
}

${notificationsBootstrap}class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    $localizationWatch

    // To reset ALL app state on logout, key a ProviderScope by your session:
    // final sessionKey = ref.watch(
    //   authNotifierProvider.select((s) => s.value?.authenticated ?? ''),
    // );

    return MaterialApp(
      title: 'App',
$themeConfig
$localizationConfig      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        final systemScaler = MediaQuery.textScalerOf(context);
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            // Follows the system font size up to 2x, the bar WCAG sets for
            // resizable text; the kit's controls grow with their labels.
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
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../errors/app_exception.dart';

/// Contract for states usable with [ActionNotifierMixin.runAction].
abstract interface class ActionState<T> {
  T copyWithLoading();
  T copyWithError(String message);
}

/// Shared loading/error handling for AsyncNotifier actions.
///
/// ```dart
/// class MyNotifier extends AsyncNotifier<MyState>
///     with ActionNotifierMixin<MyState> {
///   Future<void> doSomething() => runAction((current) async {
///     await getIt<MyRepository>().doSomething();
///     return current.copyWith(success: 'Done!');
///   });
/// }
/// ```
mixin ActionNotifierMixin<S extends ActionState<S>> on AsyncNotifier<S> {
  /// Runs [action] with shared loading/error handling.
  ///
  /// [action] receives the pre-action state — build the next state from that,
  /// not from `state.value`, which carries the loading flag while it runs.
  Future<void> runAction(Future<S> Function(S current) action) async {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.copyWithLoading());
    try {
      state = AsyncData(await action(current));
    } on AppException catch (e) {
      state = AsyncData(current.copyWithError(e.message));
    } catch (_) {
      state = AsyncData(current.copyWithError('Unknown error'));
    }
  }
}
''';

  /// Returns the generated appRouter template.
  ///
  /// [withAuth] wires the redirect to `authNotifierProvider` and parks the
  /// router on a splash route until the session is restored, so neither login
  /// nor home flashes on startup.
  static String appRouter({
    bool withAuth = false,
    bool withAccountScreens = false,
    bool withAnalytics = false,
  }) {
    final accountScreens = withAuth && withAccountScreens;
    final relativeImports = withAuth
        ? "import '../../features/auth/presentation/notifiers/auth_notifier.dart';\n"
              "${accountScreens ? "import '../../features/auth/presentation/views/forgot_password_view.dart';\n" : ''}"
              "import '../../features/auth/presentation/views/login_view.dart';\n"
              "import '../../features/auth/presentation/views/register_view.dart';\n"
              "${accountScreens ? "import '../../features/auth/presentation/views/verify_email_view.dart';\n" : ''}"
              "import '../../shared/widgets/loadings/app_loading_data.dart';\n"
              "import './app_routes.dart';"
        : "import './app_routes.dart';";

    final options = withAuth
        ? '''    initialLocation: AppRoutes.splash,
    refreshListenable: _AuthRefresh(ref),
    redirect: (context, state) => _redirect(ref, state),'''
        : '    initialLocation: AppRoutes.home,';
    final observer = withAnalytics
        ? '\n${AnalyticsTemplates.routerObserver('    ')}'
        : '';

    final authRoutes = withAuth
        ? '''
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const AppLoadingData(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginView(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterView(),
      ),${accountScreens ? '''

      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordView(),
      ),
      GoRoute(
        path: AppRoutes.verifyEmail,
        builder: (context, state) => const VerifyEmailView(),
      ),''' : ''}
'''
        : '';

    final authGuard = !withAuth
        ? ''
        : accountScreens
        ? _authGuard
              .replaceFirst('{{verify}}', _riverpodVerify)
              .replaceFirst('{{home}}', 'signedInHome')
              .replaceFirst('{{home}}', 'signedInHome')
              .replaceFirst('{{verify_rules}}', _verifyRules)
        : _authGuard
              .replaceFirst('{{verify}}', '')
              .replaceFirst('{{home}}', 'from ?? AppRoutes.home')
              .replaceFirst('{{home}}', 'from ?? AppRoutes.home')
              .replaceFirst('{{verify_rules}}', '');

    return DartSource.format(
      _appRouter(
        withAnalytics
            ? AnalyticsTemplates.withRouterImports(relativeImports)
            : relativeImports,
        '$options$observer',
        authRoutes,
        authGuard,
      ),
    );
  }

  static const String _riverpodVerify = r'''

  // Signed in, but the address is not verified yet: held on the verify
  // screen, which moves on by itself once it is.
  final verified = auth.value?.emailVerified ?? true;
  final onVerify = state.matchedLocation == AppRoutes.verifyEmail;
  final signedInHome = verified
      ? from ?? AppRoutes.home
      : AppRoutes.verifyEmail;
''';

  static const String _verifyRules = r'''

  if (isAuthenticated && !verified && !onVerify) return AppRoutes.verifyEmail;
  if (verified && onVerify) return AppRoutes.home;''';

  static const String _authGuard = r'''


/// Re-runs [_redirect] whenever the auth state changes.
class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(Ref ref) {
    ref.listen(authNotifierProvider, (_, _) => notifyListeners());
  }
}

String? _redirect(Ref ref, GoRouterState state) {
  final auth = ref.read(authNotifierProvider);
  final onSplash = state.matchedLocation == AppRoutes.splash;
  // Where the user was headed (a deep link), carried through login as `?from=`.
  final from = _fromOf(state);

  // Session restore still running: hold on splash.
  if (auth.isLoading) {
    return onSplash ? null : _withFrom(AppRoutes.splash, state.uri.toString());
  }

  final isAuthenticated = auth.value?.authenticated ?? false;{{verify}}
  if (onSplash) {
    return isAuthenticated
        ? {{home}}
        : _withFrom(AppRoutes.login, from);
  }

  final onPublicRoute = AppRoutes.publicRoutes.contains(state.matchedLocation);
  if (!isAuthenticated && !onPublicRoute) {
    return _withFrom(AppRoutes.login, state.uri.toString());
  }
  if (isAuthenticated && onPublicRoute) return {{home}};{{verify_rules}}
  return null;
}

/// [path], carrying [from] as the place to continue to once it is left.
String _withFrom(String path, String? from) =>
    from == null || from == AppRoutes.home
    ? path
    : Uri(path: path, queryParameters: {'from': from}).toString();

/// The `from` query, if it is a path inside the app.
String? _fromOf(GoRouterState state) {
  final from = state.uri.queryParameters['from'];
  if (from == null || !from.startsWith('/') || from.startsWith('//')) {
    return null;
  }
  return from;
}''';

  static String _appRouter(
    String relativeImports,
    String options,
    String authRoutes,
    String authGuard,
  ) {
    return '''
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

$relativeImports

/// Navigate without a BuildContext: `ref.read(routerProvider).go(...)`.
final rootNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
$options
    // Debug builds only: the route log is noise in release, and the
    // locations it prints can carry path parameters worth not logging.
    debugLogDiagnostics: kDebugMode,
    routes: [
$authRoutes      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('Home — replace me!'))),
      ),

      // `moarch create feature` adds each feature's route above the next
      // line — keep it.
      // moarch:routes

      // Path parameter — build the location with AppRoutes.featureDetailOf(id).
      // GoRoute(
      //   path: AppRoutes.featureDetail,
      //   builder: (context, state) =>
      //       FeatureDetailView(id: state.pathParameters['id']!),
      // ),

      // Whole object, passed as `extra` instead of through the URL.
      // GoRoute(
      //   path: '/recipe/detail',
      //   builder: (context, state) =>
      //       RecipeDetailView(recipe: state.extra! as RecipeModel),
      // ),
    ],
  );
});$authGuard
''';
  }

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
