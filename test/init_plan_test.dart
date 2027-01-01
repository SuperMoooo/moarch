import 'package:moarch/src/init/init_options.dart';
import 'package:moarch/src/init/init_plan.dart';
import 'package:moarch/src/utils/state_management.dart';
import 'package:test/test.dart';

void main() {
  InitPlan plan(
    Set<String> options, {
    StateManagement stateManagement = StateManagement.riverpod,
  }) => InitPlan(
    options: options,
    stateManagement: stateManagement,
    projectRoot: 'C:/nowhere/shop',
    projectName: 'shop',
  );

  List<String> specNames(InitPlan plan) => [
    for (final spec in plan.specs) spec.name,
  ];

  test('auth calls the REST API unless Firebase Auth is selected', () {
    final rest = plan({InitOptions.authFeature, InitOptions.dio});
    expect(rest.hasRestAuthFeature, isTrue);
    expect(rest.hasFirebaseAuthFeature, isFalse);

    final firebase = plan({
      InitOptions.authFeature,
      InitOptions.dio,
      InitOptions.firebaseAuth,
    });
    expect(firebase.hasFirebaseAuthFeature, isTrue);
    expect(firebase.hasRestAuthFeature, isFalse);
    expect(firebase.usesFirebase, isTrue);
  });

  test('purchases over REST come with their test', () {
    expect(
      specNames(plan({InitOptions.purchases, InitOptions.dio})),
      containsAll(['purchase-service', 'purchase-service-test']),
    );
    expect(
      specNames(plan({InitOptions.purchases})),
      isNot(contains('purchase-service-test')),
    );
  });

  test('the workflows come with Dependabot', () {
    expect(specNames(plan({InitOptions.workflows})), contains('dependabot'));
    expect(specNames(plan({})), isNot(contains('dependabot')));
  });

  test('zero-tap sign-in needs the REST auth feature', () {
    expect(plan({InitOptions.zeroTapSignIn}).hasZeroTapSignIn, isFalse);
  });

  test('the redirect and its test come with the router and auth', () {
    final options = {
      InitOptions.router,
      InitOptions.dio,
      InitOptions.authFeature,
    };
    expect(
      specNames(plan(options)),
      containsAll(['auth-redirect', 'auth-routes', 'auth-redirect-test']),
    );
    expect(
      specNames(plan({InitOptions.router, InitOptions.dio})),
      isNot(contains('auth-redirect')),
    );
  });

  test('a widget that opens a route is left out without a router', () {
    expect(plan({InitOptions.router}).skippedWidgets, isEmpty);
    final withoutRouter = plan(const {});
    expect(withoutRouter.skippedWidgets, isNotEmpty);
    expect(
      withoutRouter.widgets.where((widget) => widget.needsRouter),
      isEmpty,
    );
  });

  test('only bloc projects get bloc packages', () {
    bool takesBloc(InitPlan plan) =>
        plan.packages.any((entry) => entry.startsWith('flutter_bloc'));
    expect(takesBloc(plan(const {})), isFalse);
    expect(
      takesBloc(plan(const {}, stateManagement: StateManagement.bloc)),
      isTrue,
    );
  });
}
