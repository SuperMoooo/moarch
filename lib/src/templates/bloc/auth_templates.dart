import '../../utils/dart_source.dart';

/// Generates the auth feature scaffold (login / register / refresh /
/// logout / delete) wired to the Dio client and TokenStorage, for the
/// flutter_bloc stack.
///
/// The mirror of `templates/riverpod/auth_templates.dart`. The domain and
/// data layers are the same code with the providers taken off — get_it wires
/// them in `config/di/injector.dart` — and the notifier becomes an
/// event-driven `AuthBloc` registered as a singleton, since the router's
/// redirect and every screen have to read the same session.
class AuthTemplates {
  AuthTemplates._();

  /// Returns the generated auth tokens model template.
  static String model() => r'''
import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth_tokens_model.freezed.dart';
part 'auth_tokens_model.g.dart';

/// The token pair as the API sends it.
@freezed
abstract class AuthTokensModel with _$AuthTokensModel {
  const factory AuthTokensModel({
    required String accessToken,
    required String refreshToken,
  }) = _AuthTokensModel;

  factory AuthTokensModel.fromJson(Map<String, dynamic> json) =>
      _$AuthTokensModelFromJson(json);
}
''';

  /// Returns the generated signed-in user model template — what
  /// `GET /auth/me` answers with.
  static String userModel() => r'''
import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_model.freezed.dart';
part 'user_model.g.dart';

/// The signed-in user, as `GET /auth/me` returns it.
@freezed
abstract class UserModel with _$UserModel {
  const factory UserModel({
    required String id,
    required String email,
    String? name,

    /// The API's `email_verified`.
    @Default(true) bool emailVerified,
  }) = _UserModel;

  factory UserModel.fromJson(Map<String, dynamic> json) =>
      _$UserModelFromJson(json);

  /// A blank user, e.g. for test stubs.
  factory UserModel.empty() => const UserModel(id: '', email: '');
}
''';

  // ── Data — Remote datasource ────────────────────────────────────────────────

  /// Returns the generated auth remote datasource template.
  ///
  /// [withPushNotifications] adds the call that registers this device's FCM
  /// token against the signed-in user.
  ///
  /// [withAppleSignIn] adds Sign in with Apple: the Apple sheet, then its
  /// identity token traded for a session at `POST /auth/apple`.
  ///
  /// [withGoogleSignIn] adds Sign in with Google: the Google sheet, then its
  /// ID token traded for a session at `POST /auth/google`.
  static String remoteDatasource({
    bool withPushNotifications = false,
    bool withAppleSignIn = false,
    bool withGoogleSignIn = false,
  }) {
    final googleImports = withGoogleSignIn
        ? "import 'package:google_sign_in/google_sign_in.dart';\n"
        : '';
    final googleOptions = withGoogleSignIn ? _googleOptions : '';
    final google = withGoogleSignIn ? _googleSignIn : '';
    final appleImports = withAppleSignIn
        ? "import 'package:sign_in_with_apple/sign_in_with_apple.dart';\n"
        : '';
    final appleExceptionImport = withAppleSignIn || withGoogleSignIn
        ? "import '../../../../core/errors/app_exception.dart';\n"
        : '';
    final appleOptions = withAppleSignIn ? _appleWebOptions : '';
    final apple = withAppleSignIn ? _appleSignIn : '';
    final saveDeviceToken = withPushNotifications
        ? '''

  /// Registers this device's push token against the signed-in user — the access
  /// token on the request is what says who that is.
  Future<void> saveDeviceToken({required String token}) {
    return safeApiCall<void>(
      apiCall: () async {
        await _dio.post<dynamic>(
          ApiConstants.authDeviceToken,
          data: {'token': token},
        );
      },
    );
  }
'''
        : '';

    return '''
import 'package:dio/dio.dart';
$googleImports$appleImports
import '../../../../core/constants/api_constants.dart';
${appleExceptionImport}import '../../../../core/network/safe_api_call.dart';
import '../models/auth_tokens_model.dart';
import '../models/user_model.dart';
$googleOptions$appleOptions
class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._dio);

  final Dio _dio;

  // Payload keys are snake_case, like the models': adjust them to your API contract.

  Future<AuthTokensModel> login({
    required String email,
    required String password,
  }) {
    return safeApiCall<AuthTokensModel>(
      apiCall: () async {
        final response = await _dio.post<dynamic>(
          ApiConstants.authLogin,
          data: {'email': email, 'password': password},
        );
        return AuthTokensModel.fromJson(response.data as Map<String, dynamic>);
      },
    );
  }

  Future<AuthTokensModel> register({
    required String email,
    required String password,
  }) {
    return safeApiCall<AuthTokensModel>(
      apiCall: () async {
        final response = await _dio.post<dynamic>(
          ApiConstants.authRegister,
          data: {'email': email, 'password': password},
        );
        return AuthTokensModel.fromJson(response.data as Map<String, dynamic>);
      },
    );
  }

  Future<AuthTokensModel> refresh({required String refreshToken}) {
    return safeApiCall<AuthTokensModel>(
      apiCall: () async {
        final response = await _dio.post<dynamic>(
          ApiConstants.authRefresh,
          data: {'refresh_token': refreshToken},
        );
        final data = response.data as Map<String, dynamic>;
        return AuthTokensModel(
          accessToken: data['access_token'] as String,
          refreshToken: data['refresh_token'] as String? ?? refreshToken,
        );
      },
    );
  }

  /// The signed-in user, identified by the request's access token.
  Future<UserModel> me() {
    return safeApiCall<UserModel>(
      apiCall: () async {
        final response = await _dio.get<dynamic>(ApiConstants.authAccount);
        return UserModel.fromJson(response.data as Map<String, dynamic>);
      },
    );
  }

  Future<void> logout({required String refreshToken}) {
    return safeApiCall<void>(
      apiCall: () async {
        await _dio.post<dynamic>(
          ApiConstants.authLogout,
          data: {'refresh_token': refreshToken},
        );
      },
    );
  }

  Future<void> delete() {
    return safeApiCall<void>(
      apiCall: () async {
        await _dio.delete<dynamic>(ApiConstants.authAccount);
      },
    );
  }

  /// Asks the API to email [email] a reset code.
  Future<void> requestPasswordReset({required String email}) {
    return safeApiCall<void>(
      apiCall: () async {
        await _dio.post<dynamic>(
          ApiConstants.authPasswordForgot,
          data: {'email': email},
        );
      },
    );
  }

  /// Sets [newPassword] with the [code] the reset email carried.
  Future<void> resetPassword({
    required String code,
    required String newPassword,
  }) {
    return safeApiCall<void>(
      apiCall: () async {
        await _dio.post<dynamic>(
          ApiConstants.authPasswordReset,
          data: {'code': code, 'password': newPassword},
        );
      },
    );
  }

  /// Sends the signed-in user's verification email again.
  Future<void> resendVerificationEmail() {
    return safeApiCall<void>(
      apiCall: () async {
        await _dio.post<dynamic>(ApiConstants.authEmailResend);
      },
    );
  }
$google$apple$saveDeviceToken}
''';
  }

  static const String _appleWebOptions = r"""

/// Apple's web sign-in for Android and the web (docs/AUTH.md); null on iOS
/// and macOS.
const WebAuthenticationOptions? kAppleWebAuthentication = null;
""";

  static const String _googleOptions = r'''

/// The OAuth client ids Google sign-in uses, from Google Cloud console → APIs &
/// Services → Credentials.
const String? kGoogleServerClientId = null;

/// See [kGoogleServerClientId].
const String? kGoogleIosClientId = null;
''';

  static const String _googleSignIn = r"""

  // google_sign_in is initialized once per process, before its first call.
  static bool _googleReady = false;

  /// The Google sheet, then its ID token traded for a session.
  Future<AuthTokensModel> signInWithGoogle() async {
    final google = GoogleSignIn.instance;
    if (!_googleReady) {
      await google.initialize(
        clientId: kGoogleIosClientId,
        serverClientId: kGoogleServerClientId,
      );
      _googleReady = true;
    }

    // google_sign_in has no interactive call on the web: render its own button there.
    if (!google.supportsAuthenticate()) {
      throw AppException.fromError(
        'Google sign-in needs the platform button on this target',
        StackTrace.current,
      );
    }

    final GoogleSignInAccount account;
    try {
      account = await google.authenticate();
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        throw AppException.cancelled();
      }
      throw AppException.fromError(error, StackTrace.current);
    }

    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw AppException.fromError(
        'Google returned no ID token — set kGoogleServerClientId',
        StackTrace.current,
      );
    }

    return safeApiCall<AuthTokensModel>(
      apiCall: () async {
        final response = await _dio.post<dynamic>(
          ApiConstants.authGoogle,
          data: {'id_token': idToken},
        );
        return AuthTokensModel.fromJson(response.data as Map<String, dynamic>);
      },
    );
  }
""";

  static const String _appleSignIn = r"""

  /// The Apple sheet, then its identity token traded for a session.
  Future<AuthTokensModel> signInWithApple() async {
    final AuthorizationCredentialAppleID credential;
    try {
      credential = await SignInWithApple.getAppleIDCredential(
        scopes: const [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        webAuthenticationOptions: kAppleWebAuthentication,
      );
    } on SignInWithAppleAuthorizationException catch (error) {
      if (error.code == AuthorizationErrorCode.canceled) {
        throw AppException.cancelled();
      }
      throw AppException.fromError(error, StackTrace.current);
    }

    final identityToken = credential.identityToken;
    if (identityToken == null) {
      throw AppException.fromError(
        'Apple returned no identity token',
        StackTrace.current,
      );
    }

    return safeApiCall<AuthTokensModel>(
      apiCall: () async {
        final response = await _dio.post<dynamic>(
          ApiConstants.authApple,
          data: {
            'identity_token': identityToken,
            'authorization_code': credential.authorizationCode,
            if (credential.givenName != null)
              'given_name': credential.givenName,
            if (credential.familyName != null)
              'family_name': credential.familyName,
          },
        );
        return AuthTokensModel.fromJson(response.data as Map<String, dynamic>);
      },
    );
  }
""";

  // ── Data — Repository ───────────────────────────────────────────────────────

  /// Returns the generated auth repository template: the one class the
  /// state holder calls, over the datasource and secure storage.
  ///
  /// [withPushNotifications] hands the FCM service to the repository, so a
  /// signed-in session can register the device with the backend.
  ///
  /// [withZeroTapSignIn] keeps a restore key in step with the session, and
  /// restores the session of the user's last Android phone.
  static String repository({
    bool withPushNotifications = false,
    bool withLocalCache = false,
    bool withAppleSignIn = false,
    bool withGoogleSignIn = false,
    bool withZeroTapSignIn = false,
  }) {
    final google = withGoogleSignIn
        ? '''

  /// Sign in with Google: the Google sheet, then a session like a login.
  Future<UserModel> signInWithGoogle() async {
    final tokens = await _remote.signInWithGoogle();
    return _startSession(tokens);
  }
'''
        : '';
    final apple = withAppleSignIn
        ? '''

  /// Sign in with Apple: the Apple sheet, then a session like a login.
  Future<UserModel> signInWithApple() async {
    final tokens = await _remote.signInWithApple();
    return _startSession(tokens);
  }
'''
        : '';
    // The offline-first cache holds the signed-in account's data, so every
    // way a session ends or changes hands empties it.
    final cacheImport = withLocalCache
        ? '''import '../../../../core/database/local_cache.dart';
'''
        : '';
    final cacheField = withLocalCache
        ? '''

  final LocalCache _cache;'''
        : '';
    final clearCache = withLocalCache
        ? '''

      await _cache.clearAll();'''
        : '';
    final clearCacheOnDelete = withLocalCache
        ? '''

    await _cache.clearAll();'''
        : '';
    final clearCacheOnStart = withLocalCache
        ? '''

    await _cache.clearAll();'''
        : '';

    final pushImport = withPushNotifications
        ? "import '../../../../core/services/firebase_notifications_service.dart';\n"
        : '';

    final pushField = withPushNotifications
        ? '\n  final FirebaseNotificationsService _push;'
        : '';

    final syncDeviceToken = withPushNotifications
        ? '''

  /// Reads this device's push token and sends it to the backend, so it can
  /// target the signed-in user.
  Future<void> syncDeviceToken() async {
    final deviceToken = await _push.getDeviceToken();
    if (deviceToken == null) return;
    try {
      await _remote.saveDeviceToken(token: deviceToken);
    } on AppException catch (e) {
      appLogger.w('Device token not registered', error: e);
    }
  }
'''
        : '';

    final asyncImport = withZeroTapSignIn ? "import 'dart:async';\n\n" : '';
    final restorerImport = withZeroTapSignIn
        ? "import 'session_restorer.dart';\n"
        : '';
    final fields = [
      'this._remote',
      'this._tokens',
      if (withPushNotifications) 'this._push',
      if (withLocalCache) 'this._cache',
      if (withZeroTapSignIn) 'this._restorer',
    ];
    final constructorFields = fields.length == 5
        ? '\n${fields.map((field) => '    $field,\n').join()}  '
        : fields.join(', ');
    final restorerField = withZeroTapSignIn
        ? '\n  final SessionRestorer _restorer;'
        : '';
    final whenSignedOut = withZeroTapSignIn
        ? 'return _restoreSession();'
        : 'return false;';
    final ensureRestoreKey = withZeroTapSignIn
        ? '\n      unawaited(_restorer.ensureKey());'
        : '';
    final restoreSession = withZeroTapSignIn
        ? '''

  /// Signs in with the restore key of the user's last Android phone, if any.
  Future<bool> _restoreSession() async {
    final tokens = await _restorer.restore();
    if (tokens == null) return false;$clearCacheOnStart
    await _tokens.saveSession(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
    );
    unawaited(_restorer.createKey());
    return true;
  }
'''
        : '';
    final loadUser = withZeroTapSignIn
        ? '''
      final user = await _remote.me();
      unawaited(_restorer.createKey());
      return user;'''
        : '''
      return await _remote.me();''';
    final exchangeRefreshToken = withZeroTapSignIn
        ? '''
    final AuthTokensModel tokens;
    try {
      tokens = await _remote.refresh(refreshToken: refreshToken);
    } on NetworkException {
      rethrow;
    } on AppException {
      await _restorer.clearKey();
      rethrow;
    }'''
        : '''
    final tokens = await _remote.refresh(refreshToken: refreshToken);''';
    final clearRestoreKeyOnLogout = withZeroTapSignIn
        ? '\n      await _restorer.clearKey();'
        : '';
    final clearRestoreKeyOnDelete = withZeroTapSignIn
        ? '\n    await _restorer.clearKey();'
        : '';

    return '''
$asyncImport${cacheImport}import '../../../../core/errors/app_exception.dart';
import '../../../../core/security/secure_storage.dart';
${pushImport}import '../../../../core/utils/app_logger.dart';
import '../models/auth_tokens_model.dart';
import '../models/user_model.dart';
import '../datasources/auth_remote_datasource.dart';
$restorerImport
class AuthRepository {
  AuthRepository($constructorFields);

  final AuthRemoteDataSource _remote;
  final TokenStorage _tokens;$pushField$cacheField$restorerField

  /// True when a session can be restored: a refresh token is stored and a new
  /// access token could be obtained from it.
  Future<bool> isLoggedIn() async {
    final refreshToken = await _tokens.refreshToken;
    if (refreshToken == null) $whenSignedOut
    try {
      await refresh();$ensureRestoreKey
      return true;
    } on NetworkException {
      // Offline says nothing about the session: keep it.
      return true;
    } on AppException catch (e) {
      appLogger.w('Stored session is no longer valid', error: e);
      await _tokens.clearSession();
      return false;
    }
  }
$restoreSession
  /// Authenticates, saves the access and refresh tokens in secure storage, and
  /// returns the signed-in user from `GET /auth/me`.
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final tokens = await _remote.login(email: email, password: password);
    return _startSession(tokens);
  }

  /// Creates the account, saves the returned session in secure storage, and
  /// returns the new user from `GET /auth/me`.
  Future<UserModel> register({
    required String email,
    required String password,
  }) async {
    final tokens = await _remote.register(email: email, password: password);
    return _startSession(tokens);
  }

  /// The signed-in user, as `GET /auth/me` returns it.
  Future<UserModel> me() => _remote.me();

  Future<UserModel> _startSession(AuthTokensModel tokens) async {$clearCacheOnStart
    await _tokens.saveSession(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
    );
    try {
$loadUser
    } on AppException {
      await _tokens.clearSession();
      rethrow;
    }
  }

  Future<void>? _refreshing;

  /// Exchanges the stored refresh token for a new access token.
  Future<void> refresh() {
    return _refreshing ??= _refresh().whenComplete(() => _refreshing = null);
  }

  Future<void> _refresh() async {
    final refreshToken = await _tokens.refreshToken;
    if (refreshToken == null) throw AppException.sessionExpired();
$exchangeRefreshToken
    await _tokens.saveSession(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
    );
  }

  /// Revokes the session on the backend (best effort) and always clears the
  /// local session.
  Future<void> logout() async {
    final refreshToken = await _tokens.refreshToken;
    try {
      if (refreshToken != null) {
        await _remote.logout(refreshToken: refreshToken);
      }
    } on AppException catch (e) {
      appLogger.w('Remote logout failed', error: e);
    } finally {$clearRestoreKeyOnLogout
      await _tokens.clearSession();$clearCache
    }
  }

  /// Deletes the account on the backend and clears the local session.
  Future<void> deleteAccount() async {
    await _remote.delete();$clearRestoreKeyOnDelete
    await _tokens.clearSession();$clearCacheOnDelete
  }
$google$apple
  /// Emails [email] a reset code.
  Future<void> requestPasswordReset({required String email}) =>
      _remote.requestPasswordReset(email: email);

  /// Sets [newPassword] with the emailed [code].
  Future<void> resetPassword({
    required String code,
    required String newPassword,
  }) => _remote.resetPassword(code: code, newPassword: newPassword);

  /// Sends the verification email again.
  Future<void> resendVerificationEmail() => _remote.resendVerificationEmail();
$syncDeviceToken}
''';
  }

  // ── Presentation — State ────────────────────────────────────────────────────

  /// Returns the generated auth state template.
  ///
  /// [withEmailVerification] reads `emailVerified` off the user — only when
  /// the project's `UserModel` declares it, since that file is the team's.
  static String state({bool withEmailVerification = false}) =>
      _state.replaceFirst(
        '{{email_verified}}',
        withEmailVerification ? 'user?.emailVerified ?? true' : 'true',
      );

  static const String _state = r'''
import 'package:equatable/equatable.dart';

import '../../data/models/user_model.dart';

/// Whether the app has a session.
sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => const [];
}

/// Session restore is still running.
final class AuthInitial extends AuthState {
  const AuthInitial();
}

/// A sign-in or sign-up is in flight.
final class AuthLoading extends AuthState {
  const AuthLoading();
}

/// Signed in.
final class AuthAuthenticated extends AuthState {
  const AuthAuthenticated({this.user});

  /// The user from `GET /auth/me`.
  final UserModel? user;

  /// Whether the address is verified.
  bool get emailVerified => {{email_verified}};

  @override
  List<Object?> get props => [user];
}

/// Signed out, and nothing went wrong getting here.
final class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

/// An attempt failed.
final class AuthFailure extends AuthState {
  /// Each failure gets its own [id], so a repeated error is still emitted.
  AuthFailure(this.message, {this.session}) : id = ++_lastId;

  static int _lastId = 0;

  final int id;

  final String message;

  /// The session that survived the failure, or null when signed out.
  final AuthAuthenticated? session;

  /// The still-signed-in user, if there is one.
  UserModel? get user => session?.user;

  /// Whether the session outlived the failure.
  bool get authenticated => session != null;

  @override
  List<Object?> get props => [message, session, id];
}
''';

  // ── Presentation — Events ───────────────────────────────────────────────────

  /// Returns the generated auth event template. [withAppleSignIn] adds
  /// `AuthAppleSignInRequested`, [withGoogleSignIn] `AuthGoogleSignInRequested`.
  static String event({
    bool withAppleSignIn = false,
    bool withGoogleSignIn = false,
  }) =>
      _event +
      (withAppleSignIn ? _appleEvent : '') +
      (withGoogleSignIn ? _googleEvent : '');

  static const String _googleEvent = r'''

final class AuthGoogleSignInRequested extends AuthEvent {
  const AuthGoogleSignInRequested();
}
''';

  static const String _appleEvent = r'''

final class AuthAppleSignInRequested extends AuthEvent {
  const AuthAppleSignInRequested();
}
''';

  static const String _event = r'''
import 'package:equatable/equatable.dart';

/// Everything that can happen to the session, as values.
sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => const [];
}

/// App start: restore the session.
final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

final class AuthLoginRequested extends AuthEvent {
  const AuthLoginRequested({required this.email, required this.password});

  final String email;
  final String password;

  @override
  List<Object?> get props => [email, password];
}

final class AuthRegisterRequested extends AuthEvent {
  const AuthRegisterRequested({required this.email, required this.password});

  final String email;
  final String password;

  @override
  List<Object?> get props => [email, password];
}

/// Fetch the signed-in user again (after a profile change, or an offline
/// start).
final class AuthUserReloadRequested extends AuthEvent {
  const AuthUserReloadRequested();
}

final class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

final class AuthAccountDeleted extends AuthEvent {
  const AuthAccountDeleted();
}

/// Email [email] a reset code.
final class AuthPasswordResetRequested extends AuthEvent {
  const AuthPasswordResetRequested({required this.email});

  final String email;

  @override
  List<Object?> get props => [email];
}

/// Set [newPassword] with the emailed [code].
final class AuthPasswordResetConfirmed extends AuthEvent {
  const AuthPasswordResetConfirmed({
    required this.code,
    required this.newPassword,
  });

  final String code;
  final String newPassword;

  @override
  List<Object?> get props => [code, newPassword];
}

/// Send the verification email again.
final class AuthVerificationEmailRequested extends AuthEvent {
  const AuthVerificationEmailRequested();
}
''';

  // ── Presentation — Views ────────────────────────────────────────────────────

  /// Returns the generated forgot-password view template: a code by email,
  /// then a new password with it.
  static String forgotPasswordView() => r'''
import 'package:material_ui/material_ui.dart';

// TODO: build the two steps and call
// 1. context.read<AuthBloc>().add(AuthPasswordResetRequested(email: ...))
// 2. context.read<AuthBloc>().add(AuthPasswordResetConfirmed(code: ..., newPassword: ...))
// then send the user back to the login screen.

class ForgotPasswordView extends StatelessWidget {
  const ForgotPasswordView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reset password')),
      body: const SizedBox.shrink(),
    );
  }
}
''';

  /// Returns the generated verify-email view template — where the router
  /// holds a signed-in user whose address is not verified yet.
  static String verifyEmailView() => r'''
import 'package:material_ui/material_ui.dart';

// TODO: say where the email went, and call
// context.read<AuthBloc>().add(const AuthVerificationEmailRequested())
// context.read<AuthBloc>().add(const AuthUserReloadRequested())  ("I've verified it")
// The router moves on by itself once the address is verified.

class VerifyEmailView extends StatelessWidget {
  const VerifyEmailView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verify your email')),
      body: const SizedBox.shrink(),
    );
  }
}
''';

  /// Returns the generated login view template.
  static String loginView() => r'''
import 'package:material_ui/material_ui.dart';

// TODO: build your login UI and dispatch
// context.read<AuthBloc>().add(AuthLoginRequested(email: ..., password: ...))

class LoginView extends StatelessWidget {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: const SizedBox.shrink(),
    );
  }
}
''';

  /// Returns the generated register view template.
  static String registerView() => r'''
import 'package:material_ui/material_ui.dart';

// TODO: build your register UI and dispatch
// context.read<AuthBloc>().add(AuthRegisterRequested(email: ..., password: ...))

class RegisterView extends StatelessWidget {
  const RegisterView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register')),
      body: const SizedBox.shrink(),
    );
  }
}
''';

  // ── Presentation — Bloc ─────────────────────────────────────────────────────

  /// Returns the generated auth bloc template.
  ///
  /// [withPushNotifications] registers this device with the backend at the two
  /// moments a session starts: opening the app on a restored session, and
  /// signing in or up.
  /// Rewrites [source]'s `on<Event>(_handler);` registrations for [events] to
  /// drop a repeat while the first is still running, and adds the import.
  ///
  /// A double-tapped "Log in" otherwise sends two requests, and the second
  /// one's failure can land after the first one's success. `droppable()` is
  /// the answer for anything the user submits: the tap that arrives mid-flight
  /// is ignored, not queued. Session restore and the auth stream keep the
  /// default, since every one of those events has to be seen.
  static String withDroppable(String source, List<String> events) {
    var out = source.replaceFirst(
      "import 'package:bloc/bloc.dart';",
      "import 'package:bloc/bloc.dart';\n"
          "import 'package:bloc_concurrency/bloc_concurrency.dart';",
    );
    for (final event in events) {
      out = out.replaceFirstMapped(
        RegExp(
          'on<$event>'
          r'\((_\w+)\);',
        ),
        (m) => 'on<$event>(${m[1]}, transformer: droppable());',
      );
    }
    return out;
  }

  /// The auth bloc. [withConcurrency] drops a repeated submit while the
  /// first is in flight — see [withDroppable]. It is read off the pubspec
  /// (`bloc_concurrency`), so a project without the package refreshes into a
  /// bloc that still compiles.
  static String bloc({
    bool withPushNotifications = false,
    bool withConcurrency = false,
    bool withAppleSignIn = false,
    bool withGoogleSignIn = false,
  }) {
    final source = _bloc(
      withPushNotifications: withPushNotifications,
      withAppleSignIn: withAppleSignIn,
      withGoogleSignIn: withGoogleSignIn,
    );
    return DartSource.format(
      withConcurrency
          ? withDroppable(source, [
              'AuthLoginRequested',
              'AuthRegisterRequested',
              if (withAppleSignIn) 'AuthAppleSignInRequested',
              if (withGoogleSignIn) 'AuthGoogleSignInRequested',
              'AuthUserReloadRequested',
              'AuthPasswordResetRequested',
              'AuthPasswordResetConfirmed',
              'AuthVerificationEmailRequested',
              'AuthLogoutRequested',
              'AuthAccountDeleted',
            ])
          : source,
    );
  }

  static String _bloc({
    bool withPushNotifications = false,
    bool withAppleSignIn = false,
    bool withGoogleSignIn = false,
  }) {
    final googleRegistration = withGoogleSignIn
        ? '\n    on<AuthGoogleSignInRequested>(_onGoogleSignIn);'
        : '';
    final googleHandler = withGoogleSignIn
        ? '''

  Future<void> _onGoogleSignIn(
    AuthGoogleSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    final current = state;
    emit(const AuthLoading());
    try {
      final user = await _repo.signInWithGoogle();${withPushNotifications ? '\n      unawaited(_repo.syncDeviceToken());' : ''}
      emit(AuthAuthenticated(user: user));
    } on CancelledException {
      // Dismissing the Google sheet is not a failure.
      emit(current);
    } on AppException catch (e) {
      emit(AuthFailure(e.message));
    }
  }'''
        : '';
    final appleRegistration = withAppleSignIn
        ? '\n    on<AuthAppleSignInRequested>(_onAppleSignIn);'
        : '';
    final appleHandler = withAppleSignIn
        ? '''

  Future<void> _onAppleSignIn(
    AuthAppleSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    final current = state;
    emit(const AuthLoading());
    try {
      final user = await _repo.signInWithApple();${withPushNotifications ? '\n      unawaited(_repo.syncDeviceToken());' : ''}
      emit(AuthAuthenticated(user: user));
    } on CancelledException {
      // Dismissing the Apple sheet is not a failure.
      emit(current);
    } on AppException catch (e) {
      emit(AuthFailure(e.message));
    }
  }'''
        : '';
    final syncOnRestore = withPushNotifications
        ? '''

    // The FCM registration can change across a reinstall, a restore or a rotation.
    unawaited(_repo.syncDeviceToken());
'''
        : '';

    final syncAfterAuth = withPushNotifications
        ? '\n      unawaited(_repo.syncDeviceToken());'
        : '';

    return '''
import 'dart:async';

import 'package:bloc/bloc.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/app_logger.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/auth_repository.dart';
import 'auth_event.dart';
import 'auth_state.dart';

/// The session, as the whole app sees it.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._repo) : super(const AuthInitial()) {
    on<AuthStarted>(_onStarted);
    on<AuthLoginRequested>(_onLogin);
    on<AuthRegisterRequested>(_onRegister);
    on<AuthUserReloadRequested>(_onUserReload);$appleRegistration$googleRegistration
    on<AuthPasswordResetRequested>(_onPasswordReset);
    on<AuthPasswordResetConfirmed>(_onPasswordResetConfirmed);
    on<AuthVerificationEmailRequested>(_onVerificationEmail);
    on<AuthLogoutRequested>(_onLogout);
    on<AuthAccountDeleted>(_onDeleteAccount);
  }

  final AuthRepository _repo;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    try {
      final loggedIn = await _repo.isLoggedIn();
      if (!loggedIn) {
        emit(const AuthUnauthenticated());
        return;
      }
$syncOnRestore
      UserModel? user;
      try {
        user = await _repo.me();
      } on AppException catch (e) {
        appLogger.w('Signed-in user not loaded', error: e);
      }
      emit(AuthAuthenticated(user: user));
    } on AppException catch (_) {
      emit(const AuthUnauthenticated());
    }
  }

  Future<void> _onLogin(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final user = await _repo.login(
        email: event.email,
        password: event.password,
      );$syncAfterAuth
      emit(AuthAuthenticated(user: user));
    } on AppException catch (e) {
      emit(AuthFailure(e.message));
    }
  }

  Future<void> _onRegister(
    AuthRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final user = await _repo.register(
        email: event.email,
        password: event.password,
      );$syncAfterAuth
      emit(AuthAuthenticated(user: user));
    } on AppException catch (e) {
      emit(AuthFailure(e.message));
    }
  }

  Future<void> _onUserReload(
    AuthUserReloadRequested event,
    Emitter<AuthState> emit,
  ) async {
    final current = state;
    if (current is! AuthAuthenticated) return;

    try {
      emit(AuthAuthenticated(user: await _repo.me()));
    } on AppException catch (e) {
      emit(AuthFailure(e.message, session: current));
    }
  }

  Future<void> _onLogout(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _repo.logout();
    emit(const AuthUnauthenticated());
  }

  Future<void> _onDeleteAccount(
    AuthAccountDeleted event,
    Emitter<AuthState> emit,
  ) async {
    final current = state;
    if (current is! AuthAuthenticated) return;

    // No AuthLoading: the router would read it as signed out.
    try {
      await _repo.deleteAccount();
      emit(const AuthUnauthenticated());
    } on AppException catch (e) {
      emit(AuthFailure(e.message, session: current));
    }
  }$appleHandler$googleHandler

  Future<void> _onPasswordReset(
    AuthPasswordResetRequested event,
    Emitter<AuthState> emit,
  ) async {
    final current = state;
    try {
      await _repo.requestPasswordReset(email: event.email);
    } on AppException catch (e) {
      emit(AuthFailure(e.message, session: _sessionOf(current)));
    }
  }

  Future<void> _onPasswordResetConfirmed(
    AuthPasswordResetConfirmed event,
    Emitter<AuthState> emit,
  ) async {
    final current = state;
    try {
      await _repo.resetPassword(
        code: event.code,
        newPassword: event.newPassword,
      );
    } on AppException catch (e) {
      emit(AuthFailure(e.message, session: _sessionOf(current)));
    }
  }

  Future<void> _onVerificationEmail(
    AuthVerificationEmailRequested event,
    Emitter<AuthState> emit,
  ) async {
    final current = state;
    try {
      await _repo.resendVerificationEmail();
    } on AppException catch (e) {
      emit(AuthFailure(e.message, session: _sessionOf(current)));
    }
  }

  AuthAuthenticated? _sessionOf(AuthState state) => switch (state) {
    AuthAuthenticated() => state,
    AuthFailure(:final session) => session,
    _ => null,
  };
}
''';
  }
}
