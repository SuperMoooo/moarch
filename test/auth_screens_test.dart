import 'package:moarch/src/templates/auth/auth_options.dart';
import 'package:moarch/src/templates/auth/auth_screen_templates.dart';
import 'package:moarch/src/templates/auth/auth_session_templates.dart';
import 'package:moarch/src/templates/auth/auth_view_templates.dart';
import 'package:moarch/src/templates/auth/firebase_auth_templates.dart';
import 'package:moarch/src/templates/auth/rest_auth_templates.dart';
import 'package:moarch/src/templates/config/router_templates.dart';
import 'package:moarch/src/utils/state_management.dart';
import 'package:test/test.dart';

void main() {
  const riverpod = AuthOptions(stateManagement: StateManagement.riverpod);
  const blocStack = AuthOptions(stateManagement: StateManagement.bloc);
  const riverpodFirebase = AuthOptions(
    stateManagement: StateManagement.riverpod,
    withFirebaseAuth: true,
  );
  const blocFirebase = AuthOptions(
    stateManagement: StateManagement.bloc,
    withFirebaseAuth: true,
  );

  group('the session', () {
    test('follows the repository, on both backends', () {
      for (final repository in [
        RestAuthTemplates.repository(),
        FirebaseAuthTemplates.repository(),
      ]) {
        expect(repository, contains('get sessionChanges'));
        expect(repository, contains('Future<bool> isLoggedIn()'));
        expect(repository, contains(RegExp(r'Future<\w+> me\(\)')));
        expect(repository, contains(RegExp(r'Future<\w+> reloadUser\(\)')));
      }
      for (final options in [riverpod, riverpodFirebase]) {
        expect(
          AuthSessionTemplates.notifier(options),
          contains('_repo.sessionChanges.listen('),
        );
      }
      for (final options in [blocStack, blocFirebase]) {
        expect(
          AuthSessionTemplates.bloc(options),
          contains('_repo.sessionChanges.listen('),
        );
      }
    });

    test('Firebase says who is signed in with its first event', () {
      expect(
        FirebaseAuthTemplates.repository(),
        contains('await sessionChanges.first != null'),
      );
      // authStateChanges stays silent on a reload, which is how a verified
      // address is seen.
      expect(
        FirebaseAuthTemplates.remoteDatasource(),
        contains('_auth.userChanges()'),
      );
    });

    test('the REST repository reports every start and end', () {
      final source = RestAuthTemplates.repository();

      expect('_sessionChanges.add(user);'.allMatches(source), hasLength(2));
      expect(
        '_sessionChanges.add(null);'.allMatches(source),
        hasLength(4),
        reason: 'no token, refused, logged out, deleted or out everywhere',
      );
    });

    test('leaves signing in to the screens', () {
      final sources = [
        AuthSessionTemplates.notifier(riverpod),
        AuthSessionTemplates.bloc(blocStack),
        AuthSessionTemplates.event(blocStack),
      ];
      for (final source in sources) {
        expect(source, isNot(contains('password')));
        expect(source, isNot(contains('signInWith')));
      }
    });

    test('a failed deletion keeps the user signed in and says why', () {
      expect(
        AuthSessionTemplates.bloc(blocStack),
        contains(
          'emit(AuthAuthenticated(user: session.user, '
          'errorMessage: e.message));',
        ),
      );
      // The state the redirect reads is still AuthAuthenticated, so an
      // unverified user is not let in by an error.
      expect(
        RouterTemplates.authRedirect(StateManagement.bloc),
        contains('AuthAuthenticated(emailVerified: false) =>'),
      );
    });

    test('registers the device once per session, only with FCM', () {
      for (final source in [
        AuthSessionTemplates.notifier(
          const AuthOptions(
            stateManagement: StateManagement.riverpod,
            withPushNotifications: true,
          ),
        ),
        AuthSessionTemplates.bloc(
          const AuthOptions(
            stateManagement: StateManagement.bloc,
            withPushNotifications: true,
          ),
        ),
      ]) {
        expect(source, contains('if (_isDeviceTokenSynced) return;'));
        expect(source, contains('unawaited(_repo.syncDeviceToken());'));
        expect(source, contains('_isDeviceTokenSynced = false;'));
      }
      expect(
        AuthSessionTemplates.notifier(riverpod),
        isNot(contains('syncDeviceToken')),
      );
      expect(
        AuthSessionTemplates.bloc(blocStack),
        isNot(contains('syncDeviceToken')),
      );
    });

    test('reads emailVerified only from a model that declares it', () {
      for (final stack in StateManagement.values) {
        expect(
          AuthSessionTemplates.state(AuthOptions(stateManagement: stack)),
          contains('bool get emailVerified => user?.emailVerified ?? true;'),
        );
        expect(
          AuthSessionTemplates.state(
            AuthOptions(stateManagement: stack, withEmailVerification: false),
          ),
          contains('bool get emailVerified => true;'),
        );
      }
    });
  });

  group('each screen', () {
    test('has a state and a view model of its own', () {
      for (final screen in AuthScreen.values) {
        final notifier = AuthScreenTemplates.notifier(screen, riverpod);
        expect(notifier, contains("import '${screen.file}_state.dart';"));
        expect(notifier, contains('AsyncNotifierProvider.autoDispose<'));
        expect(notifier, isNot(contains('authNotifierProvider')));

        final source = AuthScreenTemplates.bloc(screen, blocStack);
        expect(
          source,
          contains('with ActionBlocMixin<${screen.className}Event'),
        );
        expect(source, isNot(contains('AuthBloc')));
      }
    });

    test('is drawn from its own state', () {
      for (final screen in AuthScreen.values) {
        expect(
          AuthViewTemplates.view(screen, riverpod),
          contains('ref.watch(${screen.varName}NotifierProvider)'),
        );
        expect(
          AuthViewTemplates.view(screen, blocStack),
          contains('BlocListener<${screen.className}Bloc'),
        );
        expect(
          AuthScreenTemplates.page(screen),
          contains('getIt<${screen.className}Bloc>()'),
        );
      }
    });

    test('offers Google and Apple only when the project has them', () {
      const options = AuthOptions(
        stateManagement: StateManagement.bloc,
        withGoogleSignIn: true,
        withAppleSignIn: true,
      );
      final events = AuthScreenTemplates.event(AuthScreen.login, options);
      expect(events, contains('final class LoginWithGoogleRequested'));
      expect(events, contains('final class LoginWithAppleRequested'));
      final view = AuthViewTemplates.view(AuthScreen.login, options);
      expect(view, contains("label: 'Continue with Google'"));
      expect(view, contains('defaultTargetPlatform == TargetPlatform.iOS'));

      expect(
        AuthScreenTemplates.event(AuthScreen.login, blocStack),
        isNot(contains('LoginWith')),
      );
      expect(
        AuthViewTemplates.view(AuthScreen.login, blocStack),
        isNot(contains('Continue with')),
      );
    });

    test('keeps passwords out of what an event prints', () {
      for (final screen in [
        AuthScreen.login,
        AuthScreen.register,
        AuthScreen.forgotPassword,
        AuthScreen.changePassword,
        AuthScreen.changeEmail,
      ]) {
        expect(
          AuthScreenTemplates.event(screen, blocStack),
          contains('bool get stringify => false;'),
        );
      }
    });

    test('forgot password asks for a code on REST, a link on Firebase', () {
      final rest = AuthScreenTemplates.notifier(
        AuthScreen.forgotPassword,
        riverpod,
      );
      expect(rest, contains('isCodeSent: true'));
      expect(rest, contains('Future<void> resetPassword({'));

      final firebase = AuthScreenTemplates.notifier(
        AuthScreen.forgotPassword,
        riverpodFirebase,
      );
      expect(firebase, isNot(contains('isCodeSent')));
      expect(firebase, isNot(contains('resetPassword')));
      expect(firebase, contains('isFinished: true'));
    });

    test('verify email says so when the address is still not verified', () {
      for (final source in [
        AuthScreenTemplates.notifier(AuthScreen.verifyEmail, riverpodFirebase),
        AuthScreenTemplates.bloc(AuthScreen.verifyEmail, blocFirebase),
      ]) {
        expect(source, contains('_repo.reloadUser()'));
        expect(source, contains('user.emailVerified'));
        expect(source, contains('Not verified yet.'));
      }
    });

    test('verify email asks for the code on REST, a link on Firebase', () {
      for (final options in [riverpod, blocStack]) {
        final view = AuthViewTemplates.view(AuthScreen.verifyEmail, options);
        expect(view, contains('code: _code.code'));
        expect(view, isNot(contains('link')));
        // The router holds the user here: there is nowhere to go back to.
        expect(view, isNot(contains('AppBar')));
      }
      for (final options in [riverpodFirebase, blocFirebase]) {
        final view = AuthViewTemplates.view(AuthScreen.verifyEmail, options);
        expect(view, contains('Open the link we sent to'));
        expect(view, isNot(contains('_code')));
      }
    });

    test('change email asks for a code on REST, a link on Firebase', () {
      for (final options in [riverpod, blocStack]) {
        final view = AuthViewTemplates.view(AuthScreen.changeEmail, options);
        expect(view, contains("label: 'Use another email'"));
        expect(view, contains('code: _code.code'));
      }
      for (final options in [riverpodFirebase, blocFirebase]) {
        final view = AuthViewTemplates.view(AuthScreen.changeEmail, options);
        expect(view, contains("label: 'Send the link'"));
        expect(view, isNot(contains('_code')));
      }
    });

    test('a code is typed in the OTP field, as long as the API sends', () {
      for (final screen in [
        AuthScreen.forgotPassword,
        AuthScreen.verifyEmail,
        AuthScreen.changeEmail,
      ]) {
        for (final options in [riverpod, blocStack]) {
          final view = AuthViewTemplates.view(screen, options);
          expect(view, contains('length: ApiConstants.emailCodeLength'));
          expect(view, contains('final _code = AppOtpController();'));
        }
        for (final options in [riverpodFirebase, blocFirebase]) {
          expect(
            AuthViewTemplates.view(screen, options),
            isNot(contains('AppOtpInput')),
          );
        }
      }
    });

    test('the account signs out everywhere on REST only', () {
      for (final options in [riverpod, blocStack]) {
        expect(
          AuthViewTemplates.view(AuthScreen.account, options),
          contains("title: 'Sign out everywhere'"),
        );
      }
      for (final options in [riverpodFirebase, blocFirebase]) {
        expect(
          AuthViewTemplates.view(AuthScreen.account, options),
          isNot(contains('verywhere')),
        );
      }
      expect(
        AuthScreenTemplates.event(AuthScreen.account, blocFirebase),
        isNot(contains('Everywhere')),
      );
    });

    test('the account asks before it deletes, and offers a password change '
        'only to who has one', () {
      for (final options in [
        riverpod,
        blocStack,
        riverpodFirebase,
        blocFirebase,
      ]) {
        final view = AuthViewTemplates.view(AuthScreen.account, options);
        expect(view, contains('if (!isConfirmed || !mounted) return;'));
        expect(view, contains('if (user.hasPassword)'));
      }
    });

    test('the account closes itself at sign-out only without a router', () {
      for (final stack in StateManagement.values) {
        final routed = AuthOptions(stateManagement: stack);
        final bare = AuthOptions(stateManagement: stack, withRouter: false);
        expect(
          AuthScreenTemplates.state(AuthScreen.account, routed),
          isNot(contains('isFinished')),
        );
        expect(
          AuthScreenTemplates.state(AuthScreen.account, bare),
          contains('isFinished'),
        );
        final view = AuthViewTemplates.view(AuthScreen.account, bare);
        expect(view, contains('popUntil((route) => route.isFirst)'));
        expect(view, isNot(contains('go_router')));
        expect(view, isNot(contains('app_confirm_dialog')));
      }
    });

    test('opens the others through the router, or the Navigator', () {
      expect(
        AuthViewTemplates.view(AuthScreen.login, riverpod),
        contains('context.push(AppRoutes.register)'),
      );
      const withoutRouter = AuthOptions(
        stateManagement: StateManagement.bloc,
        withRouter: false,
      );
      final view = AuthViewTemplates.view(AuthScreen.login, withoutRouter);
      expect(view, isNot(contains('go_router')));
      expect(view, contains('const RegisterPage()'));
    });
  });
}
