import 'package:moarch/src/templates/config/router_templates.dart';
import 'package:moarch/src/templates/misc/project_test_templates.dart';
import 'package:moarch/src/utils/router_utils.dart';
import 'package:moarch/src/utils/state_management.dart';
import 'package:test/test.dart';

void main() {
  test('AppRoutes declares the auth paths only with the auth feature', () {
    expect(
      RouterTemplates.appRoutes(withAuth: true),
      contains('publicRoutes = {login, register, forgotPassword}'),
    );
    final withoutAuth = RouterTemplates.appRoutes();
    expect(withoutAuth, contains("static const home = '/';"));
    expect(withoutAuth, isNot(contains('login')));
    expect(withoutAuth, isNot(contains('splash')));
  });

  for (final stack in StateManagement.values) {
    group(stack.name, () {
      final screen = stack.isBloc ? 'Page' : 'View';

      test('app_router.dart starts on home without the auth feature', () {
        final router = RouterTemplates.appRouter(stateManagement: stack);

        expect(router, contains('initialLocation: AppRoutes.home'));
        expect(router, isNot(contains('redirect')));
        expect(router, contains(RouterUtils.anchor));
      });

      test('app_router.dart only puts the parts together', () {
        final router = RouterTemplates.appRouter(
          stateManagement: stack,
          withAuth: true,
        );

        expect(router, contains('initialLocation: AppRoutes.splash'));
        expect(router, contains('refreshListenable: session'));
        expect(router, contains('authRedirect(session.status, state.uri)'));
        expect(router, contains('...authRoutes,'));
        expect(router, isNot(contains('Login$screen')));
      });

      test('auth_routes.dart holds every auth screen', () {
        final routes = RouterTemplates.authRoutes(stack);

        for (final (route, name) in [
          ('login', 'Login'),
          ('register', 'Register'),
          ('forgotPassword', 'ForgotPassword'),
          ('verifyEmail', 'VerifyEmail'),
          ('account', 'Account'),
          ('changePassword', 'ChangePassword'),
          ('changeEmail', 'ChangeEmail'),
        ]) {
          expect(routes, contains('path: AppRoutes.$route,'));
          expect(routes, contains('const $name$screen()'));
        }
        expect(routes, contains(RouterUtils.anchor));
      });

      test('auth_redirect.dart follows the session of the stack', () {
        final redirect = RouterTemplates.authRedirect(stack);

        expect(
          redirect,
          contains(
            stack.isBloc ? '_auth.stream.listen' : '_ref.listen(authNotifier',
          ),
        );
        expect(redirect, contains('String? authRedirect(SessionStatus '));
      });
    });
  }

  test('the project gets a test of who is sent where', () {
    final source = ProjectTestTemplates.authRedirectTest(projectName: 'demo');

    expect(
      source,
      contains("import 'package:demo/config/router/auth_redirect.dart';"),
    );
    expect(source, contains(r"'/login?from=$from'"));
  });
}
