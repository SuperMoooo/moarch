import 'dart:io';

import 'package:moarch/src/templates/config/router_templates.dart';
import 'package:moarch/src/templates/stack_templates.dart';
import 'package:moarch/src/utils/router_utils.dart';
import 'package:moarch/src/utils/state_management.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  late Directory tempDir;
  late String libPath;

  void write(String path, String content) => File(path)
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(content);

  void writeRouter(StateManagement stateManagement) {
    final templates = StackTemplates(stateManagement);
    write(
      RouterUtils.routesFileFor(libPath),
      RouterTemplates.appRoutes(withAuth: true),
    );
    write(
      RouterUtils.routerFileFor(libPath),
      templates.appRouter(withAuth: true),
    );
    write(
      RouterUtils.featureRoutesFileFor(libPath, 'auth'),
      templates.authRoutes(),
    );
  }

  Future<RoutePatchResult> registerList() => RouterUtils.register(
    libPath,
    feature: 'order_history',
    path: '/order-history',
    varName: 'orderHistory',
    screen: 'OrderHistoryListPage',
    screenImport: 'list/order_history_list_page.dart',
  );

  Future<RoutePatchResult> registerCreate() => RouterUtils.register(
    libPath,
    feature: 'order_history',
    path: '/order-history/create',
    varName: 'orderHistoryCreate',
    screen: 'OrderHistoryCreatePage',
    screenImport: 'create/order_history_create_page.dart',
  );

  String read(String path) => File(path).readAsStringSync();
  String routes() => read(RouterUtils.routesFileFor(libPath));
  String router() => read(RouterUtils.routerFileFor(libPath));
  String featureRoutesFile() =>
      RouterUtils.featureRoutesFileFor(libPath, 'order_history');

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('moarch_router_test');
    libPath = p.join(tempDir.path, 'lib');
  });

  tearDown(() async => tempDir.delete(recursive: true));

  test('the path is the feature and its screen in kebab-case', () {
    expect(RouterUtils.pathFor(['order_history']), '/order-history');
    expect(
      RouterUtils.pathFor(['order_history', 'create']),
      '/order-history/create',
    );
  });

  for (final stack in StateManagement.values) {
    test('the first screen gets a path, the feature its routes file, and the '
        'router that list (${stack.name})', () async {
      writeRouter(stack);

      expect(await registerList(), RoutePatchResult.added);

      expect(
        routes(),
        contains(
          "  static const orderHistory = '/order-history';\n"
          '  // moarch:routes',
        ),
      );
      expect(read(featureRoutesFile()), '''
import 'package:go_router/go_router.dart';

import '../../../config/router/app_routes.dart';
import 'list/order_history_list_page.dart';

final List<RouteBase> orderHistoryRoutes = [
  GoRoute(
    path: AppRoutes.orderHistory,
    builder: (context, state) => const OrderHistoryListPage(),
  ),
  // moarch:routes
];
''');
      final indent = stack.isBloc ? '    ' : '      ';
      expect(
        router(),
        contains('$indent...orderHistoryRoutes,\n$indent// moarch:routes'),
      );
      expect(
        router(),
        contains(
          "import '../../features/order_history/presentation/"
          "order_history_routes.dart';",
        ),
      );
    });
  }

  test(
    'the next screen joins the feature and leaves the router alone',
    () async {
      writeRouter(StateManagement.bloc);
      await registerList();
      final routerOnce = router();

      expect(await registerCreate(), RoutePatchResult.added);

      expect(router(), routerOnce);
      expect(
        read(featureRoutesFile()),
        allOf(
          contains('path: AppRoutes.orderHistory,'),
          contains('path: AppRoutes.orderHistoryCreate,'),
          contains("import 'create/order_history_create_page.dart';"),
        ),
      );
    },
  );

  test('a second run adds nothing twice', () async {
    writeRouter(StateManagement.bloc);
    await registerList();
    final before = [routes(), router(), read(featureRoutesFile())];

    expect(await registerList(), RoutePatchResult.alreadyThere);
    expect([routes(), router(), read(featureRoutesFile())], before);
  });

  test('without an anchor in one file, no file is touched', () async {
    writeRouter(StateManagement.riverpod);
    write(
      RouterUtils.routesFileFor(libPath),
      routes().replaceAll(RouterUtils.anchor, '//'),
    );
    final before = [routes(), router()];

    expect(await registerList(), RoutePatchResult.missingAnchor);
    expect([routes(), router()], before);
    expect(File(featureRoutesFile()).existsSync(), isFalse);
  });

  group('a route name already in AppRoutes', () {
    bool isTaken(
      String varName, {
      String? feature,
      String? path,
      String screen = 'SomeView',
      String screenImport = 'list/some_view.dart',
    }) => RouterUtils.isTakenByAnotherScreen(
      libPath,
      feature: feature ?? varName,
      path: path ?? '/$varName',
      varName: varName,
      screen: screen,
      screenImport: screenImport,
    );

    test('is taken by the screens init routes', () {
      writeRouter(StateManagement.riverpod);

      for (final varName in ['home', 'splash', 'login']) {
        expect(isTaken(varName), isTrue, reason: varName);
      }
    });

    test('is taken by a member that is not a path', () {
      writeRouter(StateManagement.riverpod);
      write(
        RouterUtils.routesFileFor(libPath),
        routes().replaceFirst(
          '  // moarch:routes',
          "  static String orderOf(String id) => '/orders/\$id';\n"
              '  // moarch:routes',
        ),
      );

      expect(isTaken('publicRoutes'), isTrue);
      expect(isTaken('orderOf'), isTrue);
    });

    test('is free when the feature already routes this screen', () async {
      writeRouter(StateManagement.bloc);
      await registerList();

      expect(
        isTaken(
          'orderHistory',
          feature: 'order_history',
          path: '/order-history',
          screen: 'OrderHistoryListPage',
          screenImport: 'list/order_history_list_page.dart',
        ),
        isFalse,
      );
      expect(
        isTaken(
          'orderHistory',
          feature: 'order_history',
          path: '/order-history',
        ),
        isTrue,
      );
    });

    test('is free again once the feature folder was deleted', () async {
      writeRouter(StateManagement.bloc);
      await registerList();
      await registerCreate();
      Directory(
        p.join(libPath, 'features', 'order_history'),
      ).deleteSync(recursive: true);

      expect(
        isTaken(
          'orderHistoryCreate',
          feature: 'order_history',
          path: '/order-history/create',
        ),
        isFalse,
      );
      expect(await registerCreate(), RoutePatchResult.added);
      expect('...orderHistoryRoutes,'.allMatches(router()), hasLength(1));
    });

    test('is free when AppRoutes does not declare it', () {
      writeRouter(StateManagement.riverpod);
      expect(isTaken('orders'), isFalse);
    });
  });

  test('a project without a router is left alone', () async {
    expect(await registerList(), RoutePatchResult.noRouter);
    expect(Directory(libPath).existsSync(), isFalse);
  });
}
