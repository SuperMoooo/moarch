/// Generates the auth feature scaffold backed by Firebase Auth — email /
/// password plus Google sign-in — instead of the REST client.
///
/// The layer names and provider names match [AuthTemplates] exactly, so the
/// router guard, the notifier and anything else reading `authNotifierProvider`
/// work the same whichever backend the project chose. What changes is what
/// sits behind the datasource: `FirebaseAuth` and `GoogleSignIn` rather than
/// Dio and `TokenStorage` — Firebase persists the session itself, so there
/// are no tokens for the app to store.
class FirebaseAuthTemplates {
  FirebaseAuthTemplates._();

  /// Returns the generated auth user model template.
  ///
  /// [withFirestore] adds the JSON mapping for the `users/{uid}` profile
  /// document — Firebase Auth holds the credentials, everything else about a
  /// user belongs in Firestore.
  static String model({bool withFirestore = false}) {
    // json_serializable only enters the picture when there is a profile
    // document to parse; without Firestore the model is freezed alone, and
    // asking for a `.g.dart` part nothing generates would fail the build.
    final jsonPart = withFirestore ? "part 'auth_user_model.g.dart';\n" : '';

    // The id is the profile document's name rather than one of its fields, so
    // it is kept out of the body — the datasource folds `doc.id` back in
    // before parsing.
    final idParam = withFirestore
        ? '    @JsonKey(includeToJson: false) required String id,'
        : '    required String id,';

    final firestoreMapping = withFirestore
        ? r'''

  /// The profile document at `users/{uid}`.
  factory AuthUserModel.fromJson(Map<String, dynamic> json) =>
      _$AuthUserModelFromJson(json);
'''
        : '';

    return '''
import 'package:firebase_auth/firebase_auth.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth_user_model.freezed.dart';
$jsonPart
/// The signed-in user, as the app sees them and as Firestore holds them.
@freezed
abstract class AuthUserModel with _\$AuthUserModel {
  const factory AuthUserModel({
$idParam
    String? email,
    String? displayName,
    String? photoUrl,
    @Default(false) bool emailVerified,
  }) = _AuthUserModel;

  /// The FirebaseAuth user as the rest of the app sees it.
  factory AuthUserModel.fromFirebaseUser(User user) => AuthUserModel(
        id: user.uid,
        email: user.email,
        displayName: user.displayName,
        photoUrl: user.photoURL,
        emailVerified: user.emailVerified,
      );
$firestoreMapping}
''';
  }

  // ── Data — Remote datasource ────────────────────────────────────────────────

  /// Returns the generated auth remote datasource template.
  ///
  /// [withFirestore] adds the user-profile document calls, so the datasource
  /// holds `_firestore` alongside `_auth`.
  static String remoteDatasource({
    bool withFirestore = false,
    bool withPushNotifications = false,
  }) {
    final firestoreImport = withFirestore
        ? "import 'package:cloud_firestore/cloud_firestore.dart';\n"
        : '';

    final firestoreField = withFirestore
        ? r'''
  final FirebaseFirestore _firestore;

  /// Where the user profile documents live.
  static const String usersCollection = 'users';
'''
        : '';

    final firestoreCtorParam = withFirestore ? ', this._firestore' : '';

    final firestoreMethods = withFirestore
        ? r'''

  // Lock profile documents down in your Firestore rules to `request.auth.uid == userId`.

  DocumentReference<Map<String, dynamic>> _profileRef(String id) =>
      _firestore.collection(usersCollection).doc(id);

  /// `merge: true` so signing in again never blanks fields the profile has but
  /// FirebaseAuth doesn't know about.
  Future<void> saveProfile(AuthUserModel user) {
    return safeFirebaseCall<void>(
      call: () => _profileRef(user.id).set(
        user.toJson(),
        SetOptions(merge: true),
      ),
    );
  }

  Future<AuthUserModel?> fetchProfile(String id) {
    return safeFirebaseCall<AuthUserModel?>(
      call: () async {
        final doc = await _profileRef(id).get();
        final data = doc.data();
        if (data == null) return null;
        return AuthUserModel.fromJson({...data, 'id': doc.id});
      },
    );
  }

  Future<void> deleteProfile(String id) {
    return safeFirebaseCall<void>(call: () => _profileRef(id).delete());
  }
'''
        : '';

    // Where a device token goes depends on what the project has: the profile
    // document when Firestore is in, otherwise wherever the developer keeps
    // their devices — Firebase Auth alone has nowhere to put it.
    final deviceTokenMethod = !withPushNotifications
        ? ''
        : withFirestore
        ? '''

  /// Registers this device's FCM registration on the user's profile document, so a
  /// backend function can target them.
  Future<void> saveDeviceToken({
    required String userId,
    required String token,
  }) {
    return safeFirebaseCall<void>(
      call: () => _profileRef(userId).set(
        {
          'fcmTokens': FieldValue.arrayUnion([token]),
        },
        SetOptions(merge: true),
      ),
    );
  }
'''
        : '''

  /// Registers this device's FCM registration against the signed-in user.
  Future<void> saveDeviceToken({
    required String userId,
    required String token,
  }) async {
    // TODO: save userId + token.
  }
''';

    return '''
${firestoreImport}import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/safe_firebase_call.dart';
import '../../../../core/utils/app_logger.dart';
import '../models/auth_user_model.dart';

/// The **web** client id from Firebase console → Authentication → Sign-in
/// method → Google → Web SDK configuration.
const String? kGoogleServerClientId = null;

class AuthRemoteDataSource {
  AuthRemoteDataSource(this._auth, this._googleSignIn$firestoreCtorParam);

  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn;
$firestoreField
  bool _googleReady = false;

  /// Fires on sign-in, sign-out, token refresh and account deletion — and once
  /// at start-up with the session Firebase restored from disk.
  Stream<AuthUserModel?> authStateChanges() => _auth.authStateChanges().map(
        (user) => user == null ? null : AuthUserModel.fromFirebaseUser(user),
      );

  AuthUserModel? get currentUser {
    final user = _auth.currentUser;
    return user == null ? null : AuthUserModel.fromFirebaseUser(user);
  }

  Future<AuthUserModel> login({
    required String email,
    required String password,
  }) {
    return safeFirebaseCall<AuthUserModel>(
      call: () async {
        final credential = await _auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
        return AuthUserModel.fromFirebaseUser(credential.user!);
      },
    );
  }

  Future<AuthUserModel> register({
    required String email,
    required String password,
    String? displayName,
  }) {
    return safeFirebaseCall<AuthUserModel>(
      call: () async {
        final credential = await _auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        final user = credential.user!;
        if (displayName != null && displayName.isNotEmpty) {
          await user.updateDisplayName(displayName);
          // updateDisplayName does not touch the cached user object.
          await user.reload();
        }
        try {
          await user.sendEmailVerification();
        } on FirebaseAuthException catch (error) {
          appLogger.w('Verification email not sent', error: error);
        }
        return AuthUserModel.fromFirebaseUser(_auth.currentUser ?? user);
      },
    );
  }

  /// Interactive Google sign-in, exchanged for a Firebase session.
  Future<AuthUserModel> signInWithGoogle() {
    return safeFirebaseCall<AuthUserModel>(
      call: () async {
        await _ensureGoogleInitialized();

        // google_sign_in has no interactive call on the web: render its own button there.
        if (!_googleSignIn.supportsAuthenticate()) {
          throw AppException.fromError(
            'Google sign-in needs the platform button on this target',
            StackTrace.current,
          );
        }

        final GoogleSignInAccount account;
        try {
          account = await _googleSignIn.authenticate();
        } on GoogleSignInException catch (error) {
          if (error.code == GoogleSignInExceptionCode.canceled) {
            throw AppException.cancelled();
          }
          rethrow;
        }

        final idToken = account.authentication.idToken;
        if (idToken == null) {
          throw AppException.fromError(
            'Google returned no ID token — set kGoogleServerClientId',
            StackTrace.current,
          );
        }

        final credential = GoogleAuthProvider.credential(idToken: idToken);
        final userCredential = await _auth.signInWithCredential(credential);
        return AuthUserModel.fromFirebaseUser(userCredential.user!);
      },
    );
  }

  /// Sign in with Apple: the native sheet on iOS and macOS, Apple's web flow
  /// elsewhere, exchanged for a Firebase session.
  Future<AuthUserModel> signInWithApple() {
    return safeFirebaseCall<AuthUserModel>(
      call: () async {
        final provider = AppleAuthProvider()
          ..addScope('email')
          ..addScope('name');
        final UserCredential credential;
        try {
          credential = await _auth.signInWithProvider(provider);
        } on FirebaseAuthException catch (error) {
          if (_cancelCodes.contains(error.code)) throw AppException.cancelled();
          rethrow;
        }
        return AuthUserModel.fromFirebaseUser(credential.user!);
      },
    );
  }

  static const _cancelCodes = {
    'canceled',
    'web-context-canceled',
    'web-context-cancelled',
  };

  Future<void> sendPasswordResetEmail({required String email}) {
    return safeFirebaseCall<void>(
      call: () => _auth.sendPasswordResetEmail(email: email),
    );
  }

  /// Sends the signed-in user's verification email again.
  Future<void> sendEmailVerification() {
    return safeFirebaseCall<void>(
      call: () async => _auth.currentUser?.sendEmailVerification(),
    );
  }

  /// The signed-in user, read again from Firebase — what picks up a
  /// verification done in the browser, which no auth event reports.
  Future<AuthUserModel?> reloadUser() {
    return safeFirebaseCall<AuthUserModel?>(
      call: () async {
        await _auth.currentUser?.reload();
        final user = _auth.currentUser;
        return user == null ? null : AuthUserModel.fromFirebaseUser(user);
      },
    );
  }

  Future<void> logout() {
    return safeFirebaseCall<void>(
      call: () async {
        // Without it the next sign-in reuses the same Google account without asking.
        await _googleSignIn.signOut();
        await _auth.signOut();
      },
    );
  }

  Future<void> delete() {
    return safeFirebaseCall<void>(
      call: () async {
        final user = _auth.currentUser;
        if (user == null) return;

        final linkedToGoogle = user.providerData.any(
          (provider) => provider.providerId == GoogleAuthProvider.PROVIDER_ID,
        );
        if (linkedToGoogle) await _googleSignIn.disconnect();

        final linkedToApple = user.providerData.any(
          (provider) => provider.providerId == 'apple.com',
        );
        if (linkedToApple) {
          // App Store review requires revoking the Apple grant, and Apple gives the code only at sign-in.
          final again = await user.reauthenticateWithProvider(
            AppleAuthProvider(),
          );
          final code = again.additionalUserInfo?.authorizationCode;
          if (code != null) await _auth.revokeTokenWithAuthorizationCode(code);
        }

        await user.delete();
      },
    );
  }

  Future<void> _ensureGoogleInitialized() async {
    if (_googleReady) return;
    await _googleSignIn.initialize(serverClientId: kGoogleServerClientId);
    _googleReady = true;
  }
$firestoreMethods$deviceTokenMethod}
''';
  }

  // ── Data — Repository ───────────────────────────────────────────────────────

  /// Returns the generated auth repository template: the one class the
  /// state holder calls, over the FirebaseAuth datasource.
  ///
  /// [withPushNotifications] hands the FCM service to the repository, so a
  /// signed-in session can register the device.
  static String repository({
    bool withFirestore = false,
    bool withPushNotifications = false,
    bool withLocalCache = false,
  }) {
    // The offline-first cache holds the signed-in account's data, so signing
    // out or deleting the account empties it.
    final cacheImport = withLocalCache
        ? '''import '../../../../core/database/local_cache.dart';
'''
        : '';
    final cacheCtorParam = withLocalCache ? ', this._cache' : '';
    final cacheField = withLocalCache
        ? '''

  final LocalCache _cache;'''
        : '';
    final logout = withLocalCache
        ? '''Future<void> logout() async {
    await _remote.logout();
    await _cache.clearAll();
  }'''
        : 'Future<void> logout() => _remote.logout();';
    final clearCacheOnDelete = withLocalCache
        ? '''

    await _cache.clearAll();'''
        : '';

    final pushImports = withPushNotifications
        ? "import '../../../../core/errors/app_exception.dart';\n"
              "import '../../../../core/services/firebase_notifications_service.dart';\n"
              "import '../../../../core/utils/app_logger.dart';\n"
        : '';

    final pushCtorParam = withPushNotifications ? ', this._push' : '';

    final pushField = withPushNotifications
        ? '\n  final FirebaseNotificationsService _push;'
        : '';

    final syncDeviceToken = withPushNotifications
        ? '''

  /// Reads this device's FCM registration and saves it against the signed-in user, so
  /// a notification can be targeted at them.
  Future<void> syncDeviceToken() async {
    final id = await currentUserId();
    if (id == null) return;

    final deviceToken = await _push.getDeviceToken();
    if (deviceToken == null) return;

    try {
      await _remote.saveDeviceToken(userId: id, token: deviceToken);
    } on AppException catch (e) {
      appLogger.w('Device token not registered', error: e);
    }
  }
'''
        : '';

    final saveProfileOnRegister = withFirestore
        ? '\n    await _remote.saveProfile(user);'
        : '';

    final saveProfileOnGoogle = withFirestore
        ? '\n    await _remote.saveProfile(user);'
        : '';

    final deleteProfile = withFirestore
        ? '''
    // Deleted first: once the account is gone, the rules no longer grant its document.
    final id = await currentUserId();
    if (id != null) await _remote.deleteProfile(id);
'''
        : '';

    final saveProfileOnApple = withFirestore
        ? '\n    await _remote.saveProfile(user);'
        : '';

    return '''
$cacheImport${pushImports}import '../datasources/auth_remote_datasource.dart';
import '../models/auth_user_model.dart';

class AuthRepository {
  const AuthRepository(this._remote$pushCtorParam$cacheCtorParam);

  final AuthRemoteDataSource _remote;$pushField$cacheField

  /// Emits the signed-in user, or null once they sign out.
  Stream<AuthUserModel?> authStateChanges() => _remote.authStateChanges();

  /// True when a session was restored for this device.
  Future<bool> isLoggedIn() async => _remote.currentUser != null;

  /// The signed-in user, or null.
  Future<AuthUserModel?> currentUser() async => _remote.currentUser;

  /// Signs in with email and password.
  Future<AuthUserModel> login({
    required String email,
    required String password,
  }) async {
    return _remote.login(email: email, password: password);
  }

  /// Creates the account, optionally setting a display name on it.
  Future<AuthUserModel> register({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final user = await _remote.register(
      email: email,
      password: password,
      displayName: displayName,
    );$saveProfileOnRegister
    return user;
  }

  /// Google sign-in, exchanged for a Firebase session.
  Future<AuthUserModel> signInWithGoogle() async {
    final user = await _remote.signInWithGoogle();$saveProfileOnGoogle
    return user;
  }

  /// Sign in with Apple, exchanged for a Firebase session.
  Future<AuthUserModel> signInWithApple() async {
    final user = await _remote.signInWithApple();$saveProfileOnApple
    return user;
  }

  /// Sends the password reset email Firebase hosts.
  Future<void> sendPasswordResetEmail({required String email}) =>
      _remote.sendPasswordResetEmail(email: email);

  /// Sends the verification email again.
  Future<void> sendEmailVerification() => _remote.sendEmailVerification();

  /// The signed-in user, read again — after a verification, or a profile change
  /// made elsewhere.
  Future<AuthUserModel?> reloadUser() => _remote.reloadUser();

  /// Ends the session — Google's too, when that is how the user signed in.
  $logout

  /// Deletes the account.
  Future<void> deleteAccount() async {
$deleteProfile    await _remote.delete();$clearCacheOnDelete
  }
$syncDeviceToken
  /// The signed-in user's uid.
  Future<String?> currentUserId() async => _remote.currentUser?.id;
}
''';
  }

  // ── Presentation — State ────────────────────────────────────────────────────

  /// Returns the generated auth state template.
  static String state() => r'''
import '../../../../core/utils/action_notifier.dart';

class AuthState implements ActionState<AuthState> {
  const AuthState({
    this.authenticated = false,
    this.userId,
    this.email,
    this.displayName,
    this.photoUrl,
    this.emailVerified = true,
    this.isLoadingAction = false,
    this.error,
    this.success,
  });

  final bool authenticated;
  final String? userId;
  final String? email;
  final String? displayName;
  final String? photoUrl;

  /// Whether the address is verified.
  final bool emailVerified;
  final bool isLoadingAction;

  /// One-shot: cleared by any copyWith that omits them.
  final String? error;
  final String? success;

  AuthState copyWith({
    bool? authenticated,
    String? userId,
    String? email,
    String? displayName,
    String? photoUrl,
    bool? emailVerified,
    bool? isLoadingAction,
    String? error,
    String? success,
  }) {
    return AuthState(
      authenticated: authenticated ?? this.authenticated,
      userId: userId ?? this.userId,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      emailVerified: emailVerified ?? this.emailVerified,
      isLoadingAction: isLoadingAction ?? this.isLoadingAction,
      error: error,
      success: success,
    );
  }

  @override
  AuthState copyWithLoading() => copyWith(isLoadingAction: true);

  @override
  AuthState copyWithError(String message) => copyWith(error: message);
}
''';

  // ── Presentation — Notifier ─────────────────────────────────────────────────

  /// Returns the generated auth notifier template.
  ///
  /// [withPushNotifications] registers this device with the backend at the
  /// moments a session starts: the restored session at start-up, and every
  /// sign-in or sign-up.
  static String notifier({bool withPushNotifications = false}) {
    final syncOnRestore = withPushNotifications
        ? '''

    // The FCM registration can change across a reinstall, a restore or a rotation.
    if (restored != null) unawaited(_repo.syncDeviceToken());
'''
        : '';

    final syncAfterAuth = withPushNotifications
        ? '\n      unawaited(_repo.syncDeviceToken());'
        : '';

    // Same call one level deeper, inside the try of the Google flow.
    final syncAfterGoogle = withPushNotifications
        ? '\n        unawaited(_repo.syncDeviceToken());'
        : '';

    return '''
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../config/di/injector.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/action_notifier.dart';
import '../../data/models/auth_user_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../states/auth_state.dart';

final authNotifierProvider = AsyncNotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

class AuthNotifier extends AsyncNotifier<AuthState>
    with ActionNotifierMixin<AuthState> {
  AuthRepository get _repo => getIt<AuthRepository>();

  @override
  FutureOr<AuthState> build() async {
    // Firebase restores the session asynchronously: the first authStateChanges event, not currentUser, says who is signed in.
    final changes = _repo.authStateChanges();
    final restored = await changes.first;

    final subscription = changes.listen(
      (user) => state = AsyncData(_stateFrom(user)),
    );
    ref.onDispose(subscription.cancel);
$syncOnRestore
    return _stateFrom(restored);
  }

  Future<void> login({required String email, required String password}) {
    return runAction((_) async {
      final user = await _repo.login(email: email, password: password);$syncAfterAuth
      return _stateFrom(user);
    });
  }

  Future<void> register({
    required String email,
    required String password,
    String? displayName,
  }) {
    return runAction((_) async {
      final user = await _repo.register(
        email: email,
        password: password,
        displayName: displayName,
      );$syncAfterAuth
      return _stateFrom(user);
    });
  }

  Future<void> signInWithGoogle() {
    return runAction((current) async {
      try {
        final user = await _repo.signInWithGoogle();$syncAfterGoogle
        return _stateFrom(user);
      } on CancelledException {
        // Dismissing the Google sheet is not a failure.
        return current;
      }
    });
  }

  Future<void> signInWithApple() {
    return runAction((current) async {
      try {
        final user = await _repo.signInWithApple();$syncAfterGoogle
        return _stateFrom(user);
      } on CancelledException {
        // Dismissing the Apple sheet is not a failure.
        return current;
      }
    });
  }

  Future<void> sendPasswordResetEmail({required String email}) {
    return runAction((current) async {
      await _repo.sendPasswordResetEmail(email: email);
      return current.copyWith(success: 'Password reset email sent');
    });
  }

  /// Sends the verification email again.
  Future<void> sendEmailVerification() {
    return runAction((current) async {
      await _repo.sendEmailVerification();
      return current.copyWith(success: 'Verification email sent');
    });
  }

  /// Reads the user again.
  Future<void> reloadUser() {
    return runAction((_) async => _stateFrom(await _repo.reloadUser()));
  }

  Future<void> logout() {
    return runAction((_) async {
      await _repo.logout();
      return const AuthState();
    });
  }

  Future<void> deleteAccount() {
    return runAction((_) async {
      await _repo.deleteAccount();
      return const AuthState(success: 'Account deleted');
    });
  }

  AuthState _stateFrom(AuthUserModel? user) {
    if (user == null) return const AuthState();
    return AuthState(
      authenticated: true,
      userId: user.id,
      email: user.email,
      displayName: user.displayName,
      photoUrl: user.photoUrl,
      emailVerified: user.emailVerified,
    );
  }
}
''';
  }

  // ── Presentation — Views ────────────────────────────────────────────────────

  /// Returns the generated login view template.
  static String loginView() => r'''
import 'package:material_ui/material_ui.dart';

// TODO: build your login UI and call
// ref.read(authNotifierProvider.notifier).login(email: ..., password: ...)
// ref.read(authNotifierProvider.notifier).signInWithGoogle()
// ref.read(authNotifierProvider.notifier).signInWithApple()
// and link "Forgot password?" to AppRoutes.forgotPassword.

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

  /// Returns the generated forgot-password view template: Firebase emails a
  /// link to its own reset page.
  static String forgotPasswordView() => r'''
import 'package:material_ui/material_ui.dart';

// TODO: ask for the email and call
// ref.read(authNotifierProvider.notifier).sendPasswordResetEmail(email: ...)
// then tell the user to check their inbox and go back to the login screen.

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
// ref.read(authNotifierProvider.notifier).sendEmailVerification()
// ref.read(authNotifierProvider.notifier).reloadUser()  ("I've verified it")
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

  /// Returns the generated register view template.
  static String registerView() => r'''
import 'package:material_ui/material_ui.dart';

// TODO: build your register UI and call
// ref.read(authNotifierProvider.notifier).register(email: ..., password: ...)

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
}
