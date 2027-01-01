import '../../utils/dart_source.dart';
import '../../utils/router_utils.dart';
import '../../utils/state_management.dart';
import '../auth/auth_screen_templates.dart';

/// The router in three kinds of file: `AppRoutes` holds every path,
/// `app_router.dart` puts the app together, and each feature lists its own
/// screens in `presentation/<feature>_routes.dart`.
abstract final class RouterTemplates {
  /// `lib/config/router/app_routes.dart`.
  static String appRoutes({bool withAuth = false}) =>
      '''
/// Every path of the app. Navigate with these, never with a string.
abstract final class AppRoutes {
  static const home = '/';
${withAuth ? _authPaths : ''}
  // `moarch create feature` and `create screen` add paths above the next line — keep it.
  ${RouterUtils.anchor}
}
''';

  /// `lib/config/router/app_router.dart`.
  static String appRouter({
    required StateManagement stateManagement,
    bool withAuth = false,
    bool withAnalytics = false,
    bool withSentry = false,
  }) {
    final isBloc = stateManagement.isBloc;
    final packages = [
      'package:flutter/foundation.dart',
      if (!isBloc) 'package:flutter_riverpod/flutter_riverpod.dart',
      'package:go_router/go_router.dart',
      'package:material_ui/material_ui.dart',
      if (withSentry) 'package:sentry_flutter/sentry_flutter.dart',
    ];
    final files = [
      if (withAnalytics) '../../core/services/analytics_service.dart',
      if (withAuth) ...[
        '../../features/auth/presentation/auth_routes.dart',
        if (isBloc) '../../features/auth/presentation/shared/auth_bloc.dart',
        '../../shared/widgets/loadings/app_loading_data.dart',
      ],
      if (withAnalytics || (isBloc && withAuth)) '../di/injector.dart',
      'app_routes.dart',
      if (withAuth) 'auth_redirect.dart',
    ];
    final observers = [
      if (withAnalytics) 'AnalyticsRouteObserver(getIt<AnalyticsService>())',
      if (withSentry) 'SentryNavigatorObserver()',
    ];

    final router =
        '''
GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: AppRoutes.${withAuth ? 'splash' : 'home'},
${withAuth ? '''
  refreshListenable: session,
  redirect: (context, state) => authRedirect(session.status, state.uri),
''' : ''}${observers.isEmpty ? '' : '  observers: [${observers.join(', ')}],\n'}  debugLogDiagnostics: kDebugMode,
  routes: [
${withAuth ? '''
    GoRoute(
      path: AppRoutes.splash,
      builder: (context, state) => const AppLoadingData(),
    ),
''' : ''}    GoRoute(
      path: AppRoutes.home,
      builder: (context, state) =>
          ${withAuth ? _homeWithAccount : "const Scaffold(body: Center(child: Text('Home — replace me!')))"},
    ),
${withAuth ? '    ...authRoutes,\n' : ''}
    // `moarch create feature` adds each feature's routes above the next line — keep it.
    ${RouterUtils.anchor}
  ],
)''';

    return DartSource.format('''
${[for (final uri in packages) "import '$uri';"].join('\n')}

${[for (final uri in files) "import '$uri';"].join('\n')}

/// Navigate without a BuildContext: `${isBloc ? 'appRouter' : 'ref.read(routerProvider)'}.go(...)`.
final rootNavigatorKey = GlobalKey<NavigatorState>();

${isBloc ? _blocRouter(router, withAuth: withAuth) : _riverpodRouter(router, withAuth: withAuth)}
''');
  }

  /// `lib/config/router/auth_redirect.dart`: who may see which route.
  static String authRedirect(StateManagement stateManagement) =>
      '''
${stateManagement.isBloc ? _blocSessionImports : _riverpodSessionImports}
import 'app_routes.dart';

/// What the router needs to know about the session.
enum SessionStatus {
  /// Still being read at app start.
  restoring,
  signedOut,

  /// Signed in, with an address that is not verified yet.
  unverified,
  signedIn,
}

${stateManagement.isBloc ? _blocSession : _riverpodSession}
/// Where a user with [session] who asks for [location] goes instead, or null
/// when they may stay. A guarded location survives sign-in as `?from=`.
String? authRedirect(SessionStatus session, Uri location) {
  final path = location.path;
  final isPublic = AppRoutes.publicRoutes.contains(path);
  final isGate =
      isPublic || path == AppRoutes.splash || path == AppRoutes.verifyEmail;

  return switch (session) {
    SessionStatus.restoring when path == AppRoutes.splash => null,
    SessionStatus.restoring => _withReturnTo(AppRoutes.splash, '\$location'),
    SessionStatus.signedOut when isPublic => null,
    SessionStatus.signedOut when path == AppRoutes.splash => _withReturnTo(
      AppRoutes.login,
      _returnToOf(location),
    ),
    SessionStatus.signedOut => _withReturnTo(AppRoutes.login, '\$location'),
    SessionStatus.unverified when path == AppRoutes.verifyEmail => null,
    SessionStatus.unverified => AppRoutes.verifyEmail,
    SessionStatus.signedIn when isGate =>
      _returnToOf(location) ?? AppRoutes.home,
    SessionStatus.signedIn => null,
  };
}

String _withReturnTo(String path, String? returnTo) =>
    returnTo == null || returnTo == AppRoutes.home
    ? path
    : Uri(path: path, queryParameters: {'from': returnTo}).toString();

/// Only a path inside the app: a link could carry `?from=//evil.example`.
String? _returnToOf(Uri location) {
  final from = location.queryParameters['from'];
  if (from == null || !from.startsWith('/') || from.startsWith('//')) {
    return null;
  }
  return from;
}
''';

  /// `lib/features/auth/presentation/auth_routes.dart`.
  static String authRoutes(StateManagement stateManagement) {
    final kind = stateManagement.isBloc ? 'Page' : 'View';
    final fileKind = kind.toLowerCase();
    const screens = AuthScreen.values;
    final folders = [for (final screen in screens) screen.file]..sort();
    return DartSource.format('''
import 'package:go_router/go_router.dart';

import '../../../config/router/app_routes.dart';
${[for (final folder in folders) "import '$folder/${folder}_$fileKind.dart';"].join('\n')}

final List<RouteBase> authRoutes = [
${[for (final screen in screens) RouterUtils.goRoute(screen.varName, '${screen.className}$kind', '  ')].join('\n')}
  ${RouterUtils.anchor}
];
''');
  }

  static const String _homeWithAccount = '''
Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Home — replace me!'),
              TextButton(
                onPressed: () => context.push(AppRoutes.account),
                child: const Text('Account'),
              ),
            ],
          ),
        ),
      )''';

  static const String _authPaths = '''
  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const verifyEmail = '/verify-email';
  static const account = '/account';
  static const changePassword = '/change-password';
  static const changeEmail = '/change-email';

  /// Reachable without a session.
  static const publicRoutes = {login, register, forgotPassword};
''';

  static String _riverpodRouter(String router, {required bool withAuth}) =>
      withAuth
      ? '''
final routerProvider = Provider<GoRouter>((ref) {
  final session = RouterSession(ref);
  return $router;
});'''
      : 'final routerProvider = Provider<GoRouter>((ref) => $router);';

  static String _blocRouter(String router, {required bool withAuth}) => withAuth
      ? '''
/// The app's router.
final GoRouter appRouter = _buildRouter(RouterSession(getIt<AuthBloc>()));

GoRouter _buildRouter(RouterSession session) => $router;'''
      : '''
/// The app's router.
final GoRouter appRouter = $router;''';

  static const String _riverpodSessionImports = '''
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/shared/auth_notifier.dart';''';

  static const String _riverpodSession = '''
/// The session as the router follows it: every change runs the redirect again.
class RouterSession extends ChangeNotifier {
  RouterSession(this._ref) {
    _ref.listen(authNotifierProvider, (_, _) => notifyListeners());
  }

  final Ref _ref;

  SessionStatus get status {
    final auth = _ref.read(authNotifierProvider);
    if (auth.isLoading) return SessionStatus.restoring;
    final session = auth.value;
    if (session == null || !session.authenticated) {
      return SessionStatus.signedOut;
    }
    return session.emailVerified
        ? SessionStatus.signedIn
        : SessionStatus.unverified;
  }
}
''';

  static const String _blocSessionImports = '''
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../features/auth/presentation/shared/auth_bloc.dart';
import '../../features/auth/presentation/shared/auth_state.dart';''';

  static const String _blocSession = '''
/// The session as the router follows it: every change runs the redirect again.
class RouterSession extends ChangeNotifier {
  RouterSession(this._auth) {
    _changes = _auth.stream.listen((_) => notifyListeners());
  }

  final AuthBloc _auth;
  late final StreamSubscription<AuthState> _changes;

  SessionStatus get status => switch (_auth.state) {
    AuthInitial() => SessionStatus.restoring,
    AuthUnauthenticated() => SessionStatus.signedOut,
    AuthAuthenticated(emailVerified: false) => SessionStatus.unverified,
    AuthAuthenticated() => SessionStatus.signedIn,
  };

  @override
  void dispose() {
    unawaited(_changes.cancel());
    super.dispose();
  }
}
''';
}
