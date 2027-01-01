/// The data layer of the auth feature over Firebase Auth: email and password,
/// Google and Apple. The same in both stacks.
///
/// The repository has the methods of the REST one, so the session and the
/// screens above it are the same whichever backend the project chose.
/// Firebase persists the session itself, so there are no tokens to store.
abstract final class FirebaseAuthTemplates {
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

    final hasPasswordParam = withFirestore
        ? '@JsonKey(includeToJson: false) @Default(true) bool hasPassword,'
        : '@Default(true) bool hasPassword,';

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

    /// False for an account that only ever signed in with Google or Apple.
    $hasPasswordParam
  }) = _AuthUserModel;

  /// A user with nothing filled in, for tests and placeholders.
  factory AuthUserModel.empty() => const AuthUserModel(id: '');

  /// The FirebaseAuth user as the rest of the app sees it.
  factory AuthUserModel.fromFirebaseUser(User user) => AuthUserModel(
    id: user.uid,
    email: user.email,
    displayName: user.displayName,
    photoUrl: user.photoURL,
    emailVerified: user.emailVerified,
    hasPassword: user.providerData.any(
      (provider) => provider.providerId == EmailAuthProvider.PROVIDER_ID,
    ),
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
      call: () =>
          _profileRef(user.id).set(user.toJson(), SetOptions(merge: true)),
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
      call: () => _profileRef(userId).set({
        'fcmTokens': FieldValue.arrayUnion([token]),
      }, SetOptions(merge: true)),
    );
  }

  Future<void> removeDeviceToken({
    required String userId,
    required String token,
  }) {
    return safeFirebaseCall<void>(
      call: () => _profileRef(userId).update({
        'fcmTokens': FieldValue.arrayRemove([token]),
      }),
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

  Future<void> removeDeviceToken({
    required String userId,
    required String token,
  }) async {
    // TODO: remove userId + token, or the next user of this phone gets this
    // user's pushes.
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

  /// The user on every sign-in, sign-out, token refresh and reload, and once at
  /// start-up with the session Firebase restored from disk.
  Stream<AuthUserModel?> sessionChanges() => _auth.userChanges().map(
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
  Future<AuthUserModel> reloadUser() {
    return safeFirebaseCall<AuthUserModel>(
      call: () async {
        await _auth.currentUser?.reload();
        final user = currentUser;
        if (user == null) throw AppException.sessionExpired();
        return user;
      },
    );
  }

  Future<AuthUserModel> changeName({required String name}) {
    return safeFirebaseCall<AuthUserModel>(
      call: () async {
        await _signedInUser.updateDisplayName(name);
        return reloadUser();
      },
    );
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return safeFirebaseCall<void>(
      call: () async {
        final user = await _confirmPassword(currentPassword);
        await user.updatePassword(newPassword);
      },
    );
  }

  /// Emails [newEmail] a link that changes the address once it is opened.
  Future<void> requestEmailChange({
    required String newEmail,
    required String password,
  }) {
    return safeFirebaseCall<void>(
      call: () async {
        final user = await _confirmPassword(password);
        await user.verifyBeforeUpdateEmail(newEmail);
      },
    );
  }

  User get _signedInUser =>
      _auth.currentUser ?? (throw AppException.sessionExpired());

  /// Firebase refuses a new password or address long after the last sign-in.
  Future<User> _confirmPassword(String password) async {
    final user = _signedInUser;
    await user.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: user.email!, password: password),
    );
    return user;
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

  /// Everything that can stop an account deletion: call it before deleting any
  /// of the user's data.
  Future<void> prepareDeletion() {
    return safeFirebaseCall<void>(
      call: () async {
        final user = _signedInUser;
        bool isLinkedTo(String providerId) => user.providerData.any(
          (provider) => provider.providerId == providerId,
        );

        if (isLinkedTo('apple.com')) await _revokeAppleGrant(user);
        await _requireRecentSignIn(user);
        if (isLinkedTo(GoogleAuthProvider.PROVIDER_ID)) {
          await _googleSignIn.disconnect();
        }
      },
    );
  }

  /// App Store review requires it, and Apple gives the code only at sign-in.
  Future<void> _revokeAppleGrant(User user) async {
    final again = await user.reauthenticateWithProvider(AppleAuthProvider());
    final code = again.additionalUserInfo?.authorizationCode;
    if (code != null) await _auth.revokeTokenWithAuthorizationCode(code);
  }

  /// Firebase deletes an account only within five minutes of its last sign-in.
  static const _recentSignIn = Duration(minutes: 4);

  Future<void> _requireRecentSignIn(User user) async {
    final token = await user.getIdTokenResult(true);
    final signedInAt = token.authTime;
    final now = token.issuedAtTime;
    if (signedInAt == null ||
        now == null ||
        now.difference(signedInAt) > _recentSignIn) {
      throw FirebaseAuthException(code: 'requires-recent-login');
    }
  }

  /// Deletes the account; [prepareDeletion] comes first.
  Future<void> delete() {
    return safeFirebaseCall<void>(call: () => _signedInUser.delete());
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
    final logoutSteps = [
      if (withPushNotifications) 'await _forgetDevice();',
      'await _remote.logout();',
      if (withLocalCache) 'await _cache.clearAll();',
    ];
    final logout = logoutSteps.length == 1
        ? 'Future<void> logout() => _remote.logout();'
        : '''Future<void> logout() async {
${logoutSteps.map((step) => '    $step\n').join()}  }''';
    final clearCacheOnDelete = withLocalCache
        ? '''

    await _cache.clearAll();'''
        : '';

    final pushImports = withPushNotifications
        ? "import '../../../../core/services/firebase_notifications_service.dart';\n"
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

  static const _forgetDeviceTimeout = Duration(seconds: 5);

  /// Stops this user's pushes to this device. Best effort: a bad connection
  /// must not hold up the sign-out.
  Future<void> _forgetDevice() async {
    final id = await currentUserId();
    if (id == null) return;
    try {
      await _unregisterDevice(id).timeout(_forgetDeviceTimeout);
    } on Object catch (e) {
      appLogger.w('Device still registered for pushes', error: e);
    }
  }

  Future<void> _unregisterDevice(String userId) async {
    final deviceToken = await _push.unregister();
    if (deviceToken == null) return;
    await _remote.removeDeviceToken(userId: userId, token: deviceToken);
  }
'''
        : '';

    final saveProfileOnRegister = withFirestore
        ? '\n    await _remote.saveProfile(user);'
        : '';

    final changeName = withFirestore
        ? 'final user = await _remote.changeName(name: name);\n'
              '    await _remote.saveProfile(user);'
        : 'await _remote.changeName(name: name);';

    final saveProfileOnGoogle = withFirestore
        ? '\n    await _remote.saveProfile(user);'
        : '';

    final deleteProfile = withFirestore
        ? '''
    // Before the account: once it is gone, the rules no longer grant its document.
    final id = await currentUserId();
    if (id != null) await _remote.deleteProfile(id);
'''
        : '';

    final saveProfileOnApple = withFirestore
        ? '\n    await _remote.saveProfile(user);'
        : '';

    return '''
${cacheImport}import '../../../../core/errors/app_exception.dart';
${pushImports}import '../datasources/auth_remote_datasource.dart';
import '../models/auth_user_model.dart';

class AuthRepository {
  const AuthRepository(this._remote$pushCtorParam$cacheCtorParam);

  final AuthRemoteDataSource _remote;$pushField$cacheField

  /// The signed-in user each time it changes, and null once they sign out.
  Stream<AuthUserModel?> get sessionChanges => _remote.sessionChanges();

  /// True when a session was restored for this device. Firebase restores it
  /// asynchronously: the first event says who is signed in, not currentUser.
  Future<bool> isLoggedIn() async => await sessionChanges.first != null;

  /// The signed-in user.
  Future<AuthUserModel> me() async =>
      _remote.currentUser ?? (throw AppException.sessionExpired());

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
  Future<void> requestPasswordReset({required String email}) =>
      _remote.sendPasswordResetEmail(email: email);

  /// Sends the verification email again.
  Future<void> resendVerificationEmail() => _remote.sendEmailVerification();

  /// The signed-in user, read again — after a verification, or a profile change
  /// made elsewhere.
  Future<AuthUserModel> reloadUser() => _remote.reloadUser();

  /// Renames the signed-in user.
  Future<void> changeName({required String name}) async {
    $changeName
  }

  /// Sets [newPassword]; Firebase signs the user's other devices out.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => _remote.changePassword(
    currentPassword: currentPassword,
    newPassword: newPassword,
  );

  /// Emails [newEmail] the link that changes the address.
  Future<void> requestEmailChange({
    required String newEmail,
    required String password,
  }) => _remote.requestEmailChange(newEmail: newEmail, password: password);

  /// Ends the session — Google's too, when that is how the user signed in.
  $logout

  /// Deletes the account.
  Future<void> deleteAccount() async {
    await _remote.prepareDeletion();
$deleteProfile    await _remote.delete();$clearCacheOnDelete
  }
$syncDeviceToken
  /// The signed-in user's uid.
  Future<String?> currentUserId() async => _remote.currentUser?.id;
}
''';
  }
}
