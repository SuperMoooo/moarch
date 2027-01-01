import 'package:moarch/src/templates/auth/firebase_auth_templates.dart';
import 'package:moarch/src/templates/auth/rest_auth_templates.dart';
import 'package:moarch/src/templates/core/core_templates.dart';
import 'package:moarch/src/templates/misc/ios_templates.dart';
import 'package:test/test.dart';

void main() {
  group('REST auth', () {
    test('password reset and verification resend on every project', () {
      final datasource = RestAuthTemplates.remoteDatasource();
      expect(datasource, contains('ApiConstants.authPasswordForgot'));
      expect(datasource, contains('ApiConstants.authPasswordReset'));
      expect(datasource, contains('ApiConstants.authEmailResend'));
      final repo = RestAuthTemplates.repository();
      expect(repo, contains('Future<void> requestPasswordReset('));
      expect(repo, contains('Future<void> resetPassword({'));
      expect(repo, contains('Future<void> resendVerificationEmail()'));
    });

    test('Sign in with Apple only when asked for', () {
      expect(
        RestAuthTemplates.remoteDatasource(),
        isNot(contains('sign_in_with_apple')),
      );
      final apple = RestAuthTemplates.remoteDatasource(withAppleSignIn: true);
      expect(
        apple,
        contains(
          "import 'package:sign_in_with_apple/sign_in_with_apple.dart';",
        ),
      );
      expect(apple, contains('SignInWithApple.getAppleIDCredential('));
      expect(apple, contains('ApiConstants.authApple'));
      // A dismissed sheet is a cancel, not an error.
      expect(apple, contains('throw AppException.cancelled();'));
      expect(
        RestAuthTemplates.repository(withAppleSignIn: true),
        contains('Future<UserModel> signInWithApple() async {'),
      );
    });

    test('Sign in with Google only when asked for, against /auth/google', () {
      expect(
        RestAuthTemplates.remoteDatasource(),
        isNot(contains('google_sign_in')),
      );
      final google = RestAuthTemplates.remoteDatasource(withGoogleSignIn: true);
      expect(
        google,
        contains("import 'package:google_sign_in/google_sign_in.dart';"),
      );
      expect(google, contains('await google.authenticate();'));
      // The ID token is what moarch-py's POST /auth/google takes.
      expect(google, contains("data: {'id_token': idToken},"));
      expect(google, contains('ApiConstants.authGoogle'));
      expect(google, contains('const String? kGoogleServerClientId = null;'));
      expect(google, contains('throw AppException.cancelled();'));
      // With Apple too, both methods and one AppException import.
      final both = RestAuthTemplates.remoteDatasource(
        withAppleSignIn: true,
        withGoogleSignIn: true,
      );
      expect(both, contains('signInWithApple()'));
      expect(both, contains('signInWithGoogle()'));
      expect(
        "import '../../../../core/errors/app_exception.dart';"
            .allMatches(both)
            .length,
        1,
      );
      expect(
        RestAuthTemplates.repository(withGoogleSignIn: true),
        contains('Future<UserModel> signInWithGoogle() async {'),
      );
      expect(
        CoreTemplates.apiConstants(
          withAuthFeature: true,
          withGoogleSignIn: true,
        ),
        contains("authGoogle = '/auth/google'"),
      );
      expect(
        CoreTemplates.dioClient(withAuthFeature: true, withGoogleSignIn: true),
        contains('ApiConstants.authGoogle,'),
      );
    });

    test('the model carries emailVerified', () {
      expect(
        RestAuthTemplates.userModel(),
        contains('@Default(true) bool emailVerified'),
      );
    });

    test('changes the account through the API, signed in', () {
      final datasource = RestAuthTemplates.remoteDatasource();
      final constants = CoreTemplates.apiConstants(withAuthFeature: true);
      final dio = CoreTemplates.dioClient(withAuthFeature: true);
      for (final (constant, path) in [
        ('authLogoutAll', '/auth/logout/all'),
        ('authPasswordChange', '/auth/password/change'),
        ('authEmailVerify', '/auth/email/verify'),
        ('authEmailChange', '/auth/email/change'),
        ('authEmailChangeConfirm', '/auth/email/change/confirm'),
      ]) {
        expect(datasource, contains('ApiConstants.$constant'));
        expect(constants, contains("$constant = '$path'"));
        expect(CoreTemplates.endpointLiterals[constant], path);
        expect(dio, isNot(contains('ApiConstants.$constant')));
      }
      expect(datasource, contains('_dio.patch<dynamic>('));
    });

    test('an emailed code goes with its address and has a set length', () {
      expect(
        RestAuthTemplates.remoteDatasource(),
        contains("{'email': email, 'code': code, 'password': newPassword}"),
      );
      expect(
        CoreTemplates.apiConstants(withAuthFeature: true),
        contains('static const emailCodeLength = 6;'),
      );
    });

    test('a failed sign-out everywhere keeps the session', () {
      final repository = RestAuthTemplates.repository();
      expect(
        repository,
        contains(
          'await _remote.logoutEverywhere();\n    await _forgetSession();',
        ),
      );
    });

    test('ApiConstants declares the new paths, Apple only with Apple', () {
      final constants = CoreTemplates.apiConstants(withAuthFeature: true);
      expect(
        constants,
        contains("authPasswordForgot = '/auth/password/forgot'"),
      );
      expect(constants, contains("authEmailResend = '/auth/email/resend'"));
      expect(constants, isNot(contains('authApple')));
      expect(
        CoreTemplates.apiConstants(
          withAuthFeature: true,
          withAppleSignIn: true,
        ),
        contains("authApple = '/auth/apple'"),
      );
      // Signed out, so no token and no refresh retry.
      final dio = CoreTemplates.dioClient(
        withAuthFeature: true,
        withAppleSignIn: true,
      );
      expect(dio, contains('ApiConstants.authPasswordForgot,'));
      expect(dio, contains('ApiConstants.authApple,'));
    });

    test('an older ApiConstants gets the literal paths instead', () {
      final source = CoreTemplates.inlineMissingEndpoints(
        RestAuthTemplates.remoteDatasource(),
        {
          'authLogin',
          'authRegister',
          'authRefresh',
          'authLogout',
          'authAccount',
        },
      );
      expect(source, contains("'/auth/password/forgot'"));
      expect(source, isNot(contains('ApiConstants.authPasswordForgot')));
    });
  });

  group('Firebase auth', () {
    test('asks for the password before it changes one or the email', () {
      final datasource = FirebaseAuthTemplates.remoteDatasource();
      expect(datasource, contains('user.reauthenticateWithCredential('));
      expect(datasource, contains('user.updatePassword(newPassword)'));
      expect(datasource, contains('user.verifyBeforeUpdateEmail(newEmail)'));
      expect(
        FirebaseAuthTemplates.repository(),
        isNot(contains('logoutEverywhere')),
      );
    });

    test('keeps hasPassword out of the profile document', () {
      expect(
        FirebaseAuthTemplates.model(withFirestore: true),
        contains('@JsonKey(includeToJson: false) @Default(true) bool hasPass'),
      );
      expect(FirebaseAuthTemplates.model(), isNot(contains('JsonKey')));
    });

    test('Sign in with Apple, always, through FirebaseAuth', () {
      final datasource = FirebaseAuthTemplates.remoteDatasource();
      expect(datasource, contains('_auth.signInWithProvider(provider)'));
      expect(datasource, isNot(contains('sign_in_with_apple')));
      // App Store review: the Apple grant is revoked with the account.
      expect(
        datasource,
        contains('_auth.revokeTokenWithAuthorizationCode(code)'),
      );
      expect(
        FirebaseAuthTemplates.repository(),
        contains('Future<AuthUserModel> signInWithApple() async {'),
      );
    });

    test('a new account is sent the verification email', () {
      final datasource = FirebaseAuthTemplates.remoteDatasource();
      expect(datasource, contains('await user.sendEmailVerification();'));
      expect(datasource, contains('Future<AuthUserModel> reloadUser()'));
    });
  });

  group('entitlements', () {
    test('Apple sign-in and push each add only their own key', () {
      final apple = IosTemplates.runnerEntitlements(
        withPush: false,
        withAppleSignIn: true,
      );
      expect(apple, contains('com.apple.developer.applesignin'));
      expect(apple, isNot(contains('aps-environment')));

      final push = IosTemplates.runnerEntitlements();
      expect(push, contains('aps-environment'));
      expect(push, isNot(contains('applesignin')));

      expect(
        IosTemplates.runnerProfileEntitlements(
          withPush: false,
          withAppleSignIn: true,
        ),
        contains('<string>Default</string>'),
      );
    });
  });
}
