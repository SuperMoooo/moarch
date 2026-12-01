import '../../utils/dart_source.dart';
import '../core/analytics_templates.dart';

/// The flutter_bloc flavor of the app-level templates — the mirror of
/// `templates/riverpod/app_templates.dart`.
///
/// Everything Riverpod got from providers is split in two here: `get_it`
/// resolves dependencies (`lib/config/di/injector.dart`), and `BlocProvider`
/// puts a bloc in the widget tree. The file names, class names and layer
/// boundaries are the same in both stacks, so a project can be read the same
/// way whichever one it took.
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
    bool withAuthFeature = false,
    bool withBlocObserver = false,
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
    // Firebase Auth need the same call, or the first `getIt` read of a
    // Firebase instance throws "No Firebase App '[DEFAULT]' has been created".
    final needsFirebaseInit = withFirebase || withCrashlytics;

    final localizationImports = withEasyLocalization
        ? "\nimport 'package:easy_localization/easy_localization.dart';\n"
        : withLocalization
        ? "\nimport 'l10n/app_localizations.dart';\nimport 'l10n/l10n.dart';\nimport 'core/services/language_service.dart';\n"
        : '';

    final easyLocalizationInit = withEasyLocalization
        ? '\n  await EasyLocalization.ensureInitialized();\n'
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

    final notificationImport = withNotificationsService
        ? "\nimport 'core/services/notifications_service.dart';"
        : '';

    final firebaseNotificationImport = withFirebaseNotifications
        ? "\nimport 'core/services/firebase_notifications_service.dart';"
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
      if (withThemeMode) ...[
        "\nimport 'core/services/preferences_service.dart';",
        "\nimport 'core/services/theme_mode_service.dart';",
      ],
    ].join();

    // Both halves: the bloc to create, and the event to open it with.
    final authImport = withAuthFeature
        ? "\nimport 'features/auth/presentation/blocs/auth_bloc.dart';"
              "\nimport 'features/auth/presentation/blocs/auth_event.dart';"
        : '';

    // With one palette there is no second ThemeData to hand MaterialApp, and
    // no themeMode worth setting: every mode would resolve to the same theme.
    final themeConfig = withDarkTheme
        ? '''
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ${withThemeMode ? 'context.watch<ThemeModeCubit>().state' : 'ThemeMode.system'},'''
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

    // The blocs that outlive any one screen. The auth bloc is the reason this
    // exists: the router's redirect reads it, so it has to be above the
    // router, not inside a route. Feature blocs stay in their own routes.
    final appBlocs = <String>[
      if (withAuthFeature)
        '''        BlocProvider<AuthBloc>(
          create: (_) => getIt<AuthBloc>()..add(const AuthStarted()),
          // Eager, so session restore starts on launch.
          lazy: false,
        ),''',
      if (withLocalization)
        '        BlocProvider<LanguageCubit>(create: (_) => getIt<LanguageCubit>()),',
      if (withThemeMode)
        '        BlocProvider<ThemeModeCubit>(\n'
            '          create: (_) => ThemeModeCubit(getIt<PreferencesService>()),\n'
            '        ),',
    ];

    final languageWatch = withLocalization
        ? '''
    final locale = context.watch<LanguageCubit>().state.locale;
    //final l10n = AppLocalizations.of(context);
'''
        : withEasyLocalization
        ? '''
    // Translate with 'welcome'.tr()
    // Switch language with context.setLocale(const Locale('pt'));
'''
        : '';

    // MoAdapt is the outermost widget so the entire app — EasyLocalization,
    // the bloc providers, MaterialApp — renders in design-space coordinates.
    const rootWidget = 'const App()';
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
        child: $rootWidget,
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
      child: $rootWidget,
    ),
  );''';
    } else if (withMoAdapt) {
      runAppCall = '''runApp(
    const MoAdapt(
      // The design frame every dimension scales from. Tune with scaleMode /
      // minScale / maxScale.
      designSize: Size(412, 924),
      child: App(),
    ),
  );''';
    } else {
      runAppCall = 'runApp($rootWidget);';
    }

    // With nothing app-wide to provide, MultiBlocProvider is a wrapper around
    // nothing — the app widget is the MaterialApp itself.
    final String appBody;
    if (appBlocs.isEmpty) {
      appBody =
          '''
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
${_materialApp(withRouter: withRouter, themeConfig: themeConfig, localizationConfig: localizationConfig, languageWatch: languageWatch, maintenanceOpen: maintenanceOpen, maintenanceClose: maintenanceClose, indent: '    ')}  }
}
''';
    } else {
      appBody =
          '''
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    // Above the router, so the redirect can read them. Feature blocs belong in
    // their own route.
    return MultiBlocProvider(
      providers: [
${appBlocs.join('\n')}
      ],
      child: const _AppView(),
    );
  }
}

class _AppView extends StatelessWidget {
  const _AppView();

  @override
  Widget build(BuildContext context) {
${_materialApp(withRouter: withRouter, themeConfig: themeConfig, localizationConfig: localizationConfig, languageWatch: languageWatch, maintenanceOpen: maintenanceOpen, maintenanceClose: maintenanceClose, indent: '    ')}  }
}
''';
    }

    final routerImport = withRouter
        ? "\nimport 'config/router/app_router.dart';"
        : '';

    final blocObserverImport = withBlocObserver
        ? "\nimport 'core/utils/app_bloc_observer.dart';"
        : '';

    // Before the locator, so a bloc built while it is set up already reports
    // to it.
    final blocObserverInit = withBlocObserver
        ? '''

  // Errors a bloc hands to addError reach the logger.
  Bloc.observer = const AppBlocObserver();
'''
        : '';

    return DartSource.format('''
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';$localizationImports$notificationImport$firebaseNotificationImport$firebaseImports$sentryImport
import 'config/di/injector.dart';
import 'core/utils/app_logger.dart';$blocObserverImport
import 'shared/widgets/error_view.dart';$maintenanceImport$moAdaptImport$authImport
import 'config/theme/app_theme.dart';$routerImport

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
$blocObserverInit
  // Registers every repository, datasource, service and bloc.
  await setupInjector();
$notificationInit$reconnectHook$syncStart
  $runAppCall

  // After runApp, so the splash gives way to a painted first frame.
  FlutterNativeSplash.remove();
}

$notificationsBootstrap$appBody''');
  }

  /// Returns the generated appBlocObserver template —
  /// `core/utils/app_bloc_observer.dart`.
  ///
  /// bloc's default observer does nothing with an error, so without this the
  /// `addError` in `runAction` reaches no one: the screen shows the generic
  /// message and the exception behind it is gone. `main.dart` installs it.
  static String appBlocObserver() => r'''
import 'package:bloc/bloc.dart';

import 'app_logger.dart';

final _log = appLogger.scoped('Bloc');

/// Logs what a bloc hands to `addError`, including errors thrown out of event
/// handlers. Installed in `main.dart`.
class AppBlocObserver extends BlocObserver {
  const AppBlocObserver();

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    _log.e('${bloc.runtimeType} failed', error: error, stackTrace: stackTrace);
    super.onError(bloc, error, stackTrace);
  }
}
''';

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

  /// The `MaterialApp` both shapes of `App` return — identical either way, so
  /// it is written once rather than kept in step by hand.
  static String _materialApp({
    required bool withRouter,
    required String themeConfig,
    required String localizationConfig,
    required String languageWatch,
    required String maintenanceOpen,
    required String maintenanceClose,
    required String indent,
  }) {
    final constructor = withRouter ? 'MaterialApp.router' : 'MaterialApp';
    final routerConfig = withRouter
        ? '      routerConfig: appRouter,\n'
        : '      // TODO: set your home widget\n';

    return '''$languageWatch    return $constructor(
      title: 'App',
$themeConfig
$localizationConfig$routerConfig      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        final systemScaler = MediaQuery.textScalerOf(context);
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            // Follows the system font size up to 2x, the bar WCAG sets for
            // resizable text; the kit's controls grow with their labels.
            textScaler: systemScaler.clamp(maxScaleFactor: 2),
            alwaysUse24HourFormat: true,
          ),
          child: ${maintenanceOpen}child!$maintenanceClose,
        );
      },
    );
''';
  }

  /// Returns the generated appRouter template.
  ///
  /// [withAuth] wires the redirect to the app-wide `AuthBloc` and parks the
  /// router on a splash route until the session is restored, so neither login
  /// nor home flashes on startup.
  static String appRouter({
    bool withAuth = false,
    bool withAccountScreens = false,
    bool withAnalytics = false,
  }) {
    final accountScreens = withAuth && withAccountScreens;
    final imports = withAuth
        ? "import 'package:flutter/foundation.dart';\n"
              "import 'package:material_ui/material_ui.dart';\n"
              "import 'package:go_router/go_router.dart';\n"
              '\n'
              "import '../../features/auth/presentation/blocs/auth_bloc.dart';\n"
              "import '../../features/auth/presentation/blocs/auth_state.dart';\n"
              "${accountScreens ? "import '../../features/auth/presentation/views/forgot_password_view.dart';\n" : ''}"
              "import '../../features/auth/presentation/views/login_view.dart';\n"
              "import '../../features/auth/presentation/views/register_view.dart';\n"
              "${accountScreens ? "import '../../features/auth/presentation/views/verify_email_view.dart';\n" : ''}"
              "import '../../shared/widgets/loadings/app_loading_data.dart';\n"
              "import '../di/injector.dart';\n"
              "import './app_routes.dart';"
        : "import 'package:flutter/foundation.dart';\n"
              "import 'package:material_ui/material_ui.dart';\n"
              "import 'package:go_router/go_router.dart';\n"
              '\n'
              "import './app_routes.dart';";

    final options = withAuth
        ? '''  initialLocation: AppRoutes.splash,
  // The same singleton main.dart provides to the tree.
  refreshListenable: GoRouterRefreshStream(getIt<AuthBloc>().stream),
  redirect: _redirect,'''
        : '  initialLocation: AppRoutes.home,';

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
              .replaceFirst('{{verify}}', _blocVerify)
              .replaceFirst('{{home}}', 'signedInHome')
              .replaceFirst('{{home}}', 'signedInHome')
              .replaceFirst('{{verify_rules}}', _verifyRules)
        : _authGuard
              .replaceFirst('{{verify}}', '')
              .replaceFirst('{{home}}', 'from ?? AppRoutes.home')
              .replaceFirst('{{home}}', 'from ?? AppRoutes.home')
              .replaceFirst('{{verify_rules}}', '');

    final observer = withAnalytics
        ? '\n${AnalyticsTemplates.routerObserver('  ')}'
        : '';
    return DartSource.format(
      _appRouter(
        withAnalytics ? AnalyticsTemplates.withRouterImports(imports) : imports,
        '$options$observer',
        authRoutes,
        authGuard,
        withAuth,
      ),
    );
  }

  static const String _blocVerify = r'''

  // Signed in, but the address is not verified yet: held on the verify
  // screen, which moves on by itself once it is.
  final verified = auth is AuthAuthenticated ? auth.emailVerified : true;
  final onVerify = state.matchedLocation == AppRoutes.verifyEmail;
  final signedInHome = verified
      ? from ?? AppRoutes.home
      : AppRoutes.verifyEmail;
''';

  static const String _verifyRules = r'''

  if (isAuthenticated && !verified && !onVerify) return AppRoutes.verifyEmail;
  if (verified && onVerify) return AppRoutes.home;''';

  static const String _authGuard = r'''

String? _redirect(BuildContext context, GoRouterState state) {
  final auth = getIt<AuthBloc>().state;
  final onSplash = state.matchedLocation == AppRoutes.splash;
  // Where the user was headed (a deep link), carried through login as `?from=`.
  final from = _fromOf(state);

  // Session restore still running: hold on splash.
  if (auth is AuthInitial) {
    return onSplash ? null : _withFrom(AppRoutes.splash, state.uri.toString());
  }

  // A failure that kept the session keeps the user signed in.
  final isAuthenticated =
      auth is AuthAuthenticated || (auth is AuthFailure && auth.authenticated);{{verify}}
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
}

/// Bridges a bloc's `Stream` to the `Listenable` GoRouter refreshes on.
/// Notifies once up front, since the stream only emits changes.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<Object?> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}''';

  static String _appRouter(
    String imports,
    String options,
    String authRoutes,
    String authGuard,
    bool withAuth,
  ) {
    final asyncImport = withAuth ? "import 'dart:async';\n\n" : '';

    return '''
$asyncImport$imports

/// Navigate without a BuildContext: `appRouter.go(...)`.
final rootNavigatorKey = GlobalKey<NavigatorState>();

/// The app's router. Top-level, so `MaterialApp.router` keeps one instance.
final GoRouter appRouter = GoRouter(
  navigatorKey: rootNavigatorKey,
$options
  // Debug only: locations can carry path parameters.
  debugLogDiagnostics: kDebugMode,
  routes: [
$authRoutes    GoRoute(
      path: AppRoutes.home,
      builder: (context, state) =>
          const Scaffold(body: Center(child: Text('Home — replace me!'))),
    ),

    // A bloc screen points at its page, which owns the bloc. `moarch create
    // feature` adds each feature's route above the next line — keep it.
    // moarch:routes

    // Path parameter — build the location with AppRoutes.featureDetailOf(id).
    // GoRoute(
    //   path: AppRoutes.featureDetail,
    //   builder: (context, state) =>
    //       FeatureDetailPage(id: state.pathParameters['id']!),
    // ),
  ],
);$authGuard
''';
  }

  /// `lib/core/services/theme_mode_service.dart` — the bloc counterpart of
  /// Riverpod's `themeModeProvider`. Only with the dark theme: with one
  /// palette every mode resolves to the same theme.
  static String themeModeService() => '''
import 'package:bloc/bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'preferences_service.dart';

/// The user's light / dark / system choice, saved across launches:
/// `context.read<ThemeModeCubit>().setMode(ThemeMode.dark)`.
class ThemeModeCubit extends Cubit<ThemeMode> {
  /// Starts from the saved choice, or the system's until the user makes one.
  ThemeModeCubit(this._prefs)
    : super(
        ThemeMode.values.asNameMap()[_prefs.getString(_key)] ??
            ThemeMode.system,
      );

  static const _key = 'theme_mode';

  final PreferencesService _prefs;

  Future<void> setMode(ThemeMode mode) async {
    emit(mode);
    await _prefs.setString(_key, mode.name);
  }
}
''';

  /// Returns the language cubit — the bloc counterpart of Riverpod's
  /// `languageProvider`.
  static String languageService() => '''
import 'dart:ui';

import 'package:bloc/bloc.dart';

class LanguageState {
  const LanguageState({required this.locale});

  final Locale locale;
}

/// The app's locale.
// ignore: prefer_file_naming_conventions
class LanguageCubit extends Cubit<LanguageState> {
  // TODO: load the saved locale (e.g. from secure storage) if you persist it.
  LanguageCubit() : super(const LanguageState(locale: Locale('en')));

  Future<void> changeLanguage(String languageCode) async {
    emit(LanguageState(locale: Locale(languageCode)));
  }
}
''';
}
