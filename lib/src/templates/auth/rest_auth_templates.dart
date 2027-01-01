/// The data layer of the auth feature over a REST API: the Dio client and
/// TokenStorage. The same in both stacks.
abstract final class RestAuthTemplates {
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

    /// The API's `has_password`: false for an account that only ever signed in
    /// with Google or Apple.
    @Default(true) bool hasPassword,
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

  /// Ends the user's session on every device, this one too.
  Future<void> logoutEverywhere() {
    return safeApiCall<void>(
      apiCall: () async {
        await _dio.post<dynamic>(ApiConstants.authLogoutAll);
      },
    );
  }

  Future<UserModel> changeName({required String name}) {
    return safeApiCall<UserModel>(
      apiCall: () async {
        final response = await _dio.patch<dynamic>(
          ApiConstants.authAccount,
          data: {'name': name},
        );
        return UserModel.fromJson(response.data as Map<String, dynamic>);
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

  /// Sets [newPassword] with the [code] emailed to [email].
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) {
    return safeApiCall<void>(
      apiCall: () async {
        await _dio.post<dynamic>(
          ApiConstants.authPasswordReset,
          data: {'email': email, 'code': code, 'password': newPassword},
        );
      },
    );
  }

  /// Sets [newPassword]; the API signs the user's other devices out.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return safeApiCall<void>(
      apiCall: () async {
        await _dio.post<dynamic>(
          ApiConstants.authPasswordChange,
          data: {
            'current_password': currentPassword,
            'new_password': newPassword,
          },
        );
      },
    );
  }

  /// Confirms the signed-in user's address with the emailed [code].
  Future<void> verifyEmail({required String code}) {
    return safeApiCall<void>(
      apiCall: () async {
        await _dio.post<dynamic>(
          ApiConstants.authEmailVerify,
          data: {'code': code},
        );
      },
    );
  }

  /// Asks the API to email [newEmail] a code; [password] proves who asks.
  Future<void> requestEmailChange({
    required String newEmail,
    required String password,
  }) {
    return safeApiCall<void>(
      apiCall: () async {
        await _dio.post<dynamic>(
          ApiConstants.authEmailChange,
          data: {'new_email': newEmail, 'password': password},
        );
      },
    );
  }

  /// Changes the address to the one the [code] was sent to.
  Future<void> confirmEmailChange({required String code}) {
    return safeApiCall<void>(
      apiCall: () async {
        await _dio.post<dynamic>(
          ApiConstants.authEmailChangeConfirm,
          data: {'code': code},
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
    final clearRestoreKeyOnRefusal = withZeroTapSignIn
        ? '\n    await _restorer.clearKey();'
        : '';
    final clearRestoreKeyOnLogout = withZeroTapSignIn
        ? '\n      await _restorer.clearKey();'
        : '';
    final clearRestoreKeyOnDelete = withZeroTapSignIn
        ? '\n    await _restorer.clearKey();'
        : '';

    return '''
import 'dart:async';

${cacheImport}import '../../../../core/errors/app_exception.dart';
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
    } on AppException catch (e) {
      if (e.isRefusal) return false;
      // No connection, or a server that is down, says nothing about the session.
      appLogger.w('Session kept without a refresh', error: e);
      return true;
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

  /// The signed-in user read again, after a verification or a profile change.
  Future<UserModel> reloadUser() async {
    final user = await me();
    _sessionChanges.add(user);
    return user;
  }

  Future<UserModel> _startSession(AuthTokensModel tokens) async {
    final user = await _saveSession(tokens);
    _sessionChanges.add(user);
    return user;
  }

  Future<UserModel> _saveSession(AuthTokensModel tokens) async {$clearCacheOnStart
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

  final _sessionChanges = StreamController<UserModel?>.broadcast();

  /// The user each time a session starts or is reloaded, and null once it ends:
  /// signed out, deleted, or refused by the server.
  Stream<UserModel?> get sessionChanges => _sessionChanges.stream;

  int _signOuts = 0;
  Future<void>? _refreshing;

  /// Exchanges the stored refresh token for a new access token.
  Future<void> refresh() {
    return _refreshing ??= _refresh().whenComplete(() => _refreshing = null);
  }

  Future<void> _refresh() async {
    final signOutsBefore = _signOuts;
    final refreshToken = await _tokens.refreshToken;
    if (refreshToken == null) {
      _sessionChanges.add(null);
      throw AppException.sessionExpired();
    }
    final AuthTokensModel tokens;
    try {
      tokens = await _remote.refresh(refreshToken: refreshToken);
    } on AppException catch (e) {
      if (e.isRefusal && _signOuts == signOutsBefore) await _endSession();
      rethrow;
    }
    // Signed out meanwhile: saving these would sign the user in again.
    if (_signOuts != signOutsBefore) throw AppException.sessionExpired();
    await _tokens.saveSession(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
    );
  }

  Future<void> _endSession() async {$clearRestoreKeyOnRefusal
    await _tokens.clearSession();
    _sessionChanges.add(null);
  }

  /// Revokes the session on the backend (best effort) and always clears the
  /// local session.
  Future<void> logout() async {
    _signOuts++;
    final refreshToken = await _tokens.refreshToken;
    try {
      if (refreshToken != null) {
        await _remote.logout(refreshToken: refreshToken);
      }
    } on AppException catch (e) {
      appLogger.w('Remote logout failed', error: e);
    } finally {$clearRestoreKeyOnLogout
      await _tokens.clearSession();$clearCache
      _sessionChanges.add(null);
    }
  }

  /// Ends the user's session on every device. A failure keeps this one: the
  /// others are still signed in.
  Future<void> logoutEverywhere() async {
    await _remote.logoutEverywhere();
    await _forgetSession();
  }

  /// Deletes the account on the backend and clears the local session.
  Future<void> deleteAccount() async {
    await _remote.delete();
    await _forgetSession();
  }

  Future<void> _forgetSession() async {
    _signOuts++;$clearRestoreKeyOnDelete
    await _tokens.clearSession();$clearCacheOnDelete
    _sessionChanges.add(null);
  }
$google$apple
  /// Emails [email] a reset code.
  Future<void> requestPasswordReset({required String email}) =>
      _remote.requestPasswordReset(email: email);

  /// Sets [newPassword] with the [code] emailed to [email].
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) =>
      _remote.resetPassword(email: email, code: code, newPassword: newPassword);

  /// Sets [newPassword] and keeps this session.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => _remote.changePassword(
    currentPassword: currentPassword,
    newPassword: newPassword,
  );

  /// Renames the signed-in user.
  Future<void> changeName({required String name}) async {
    _sessionChanges.add(await _remote.changeName(name: name));
  }

  /// Confirms the address with the emailed [code], then reads the user again.
  Future<void> verifyEmail({required String code}) async {
    await _remote.verifyEmail(code: code);
    await reloadUser();
  }

  /// Sends the verification email again.
  Future<void> resendVerificationEmail() => _remote.resendVerificationEmail();

  /// Emails [newEmail] a code.
  Future<void> requestEmailChange({
    required String newEmail,
    required String password,
  }) => _remote.requestEmailChange(newEmail: newEmail, password: password);

  /// Changes the address with the emailed [code], then reads the user again.
  Future<void> confirmEmailChange({required String code}) async {
    await _remote.confirmEmailChange(code: code);
    await reloadUser();
  }
$syncDeviceToken}
''';
  }
}
