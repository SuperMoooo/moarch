import 'dart:io';

import 'package:path/path.dart' as p;

import 'dart_source.dart';

/// What [RouterUtils.register] did with a feature's route.
enum RoutePatchResult {
  /// The project has no GoRouter, so there was nothing to add a route to.
  noRouter,

  /// The path went into `app_routes.dart` and the `GoRoute` into
  /// `app_router.dart`.
  added,

  /// Both files already had it — `create feature` re-run on a feature whose
  /// route is there.
  alreadyThere,

  /// One of the two files has no [RouterUtils.anchor] (a project from before
  /// the anchors, or one that removed them), so neither was touched.
  missingAnchor,
}

/// Adds a feature's route to the project's GoRouter — the router's
/// counterpart to `InjectorUtils`.
///
/// `lib/config/router/app_routes.dart` gets the path constant and
/// `app_router.dart` the `GoRoute`, each above the [anchor] comment their
/// templates carry. Either both are patched or neither is: a path with no
/// route, or a route naming a constant that does not exist, would not
/// compile.
abstract final class RouterUtils {
  /// The comment each route is inserted above. Load-bearing: the generated
  /// source says so.
  static const String anchor = '// moarch:routes';

  /// `lib/config/router/app_routes.dart` inside [libPath].
  static String routesFileFor(String libPath) =>
      p.join(libPath, 'config', 'router', 'app_routes.dart');

  /// `lib/config/router/app_router.dart` inside [libPath].
  static String routerFileFor(String libPath) =>
      p.join(libPath, 'config', 'router', 'app_router.dart');

  /// The URL path for [featureName]: `order_history` → `/order-history`.
  static String pathFor(String featureName) =>
      '/${featureName.replaceAll('_', '-')}';

  /// The `AppRoutes` constant declaring [featureName]'s path.
  static String routeConstant(String featureName, String varName) =>
      "  static const $varName = '${pathFor(featureName)}';";

  /// The `GoRoute` entry for [screen], at [indent] — the anchor's own.
  static String goRoute(String varName, String screen, String indent) => [
    'GoRoute(',
    '  path: AppRoutes.$varName,',
    '  builder: (context, state) => const $screen(),',
    '),',
  ].map((line) => '$indent$line').join('\n');

  /// Registers [screen] (the page on bloc, the view on Riverpod) at
  /// [featureName]'s path, importing it from [screenImport] (relative to
  /// `lib/config/router/`).
  static Future<RoutePatchResult> register(
    String libPath, {
    required String featureName,
    required String varName,
    required String screen,
    required String screenImport,
  }) async {
    final routesFile = File(routesFileFor(libPath));
    final routerFile = File(routerFileFor(libPath));
    if (!routesFile.existsSync() || !routerFile.existsSync()) {
      return RoutePatchResult.noRouter;
    }

    final routes = routesFile.readAsStringSync();
    final router = routerFile.readAsStringSync();
    if (!routes.contains(anchor) || !router.contains(anchor)) {
      return RoutePatchResult.missingAnchor;
    }

    final hasConstant = routes.contains('static const $varName ');
    final hasRoute = router.contains('path: AppRoutes.$varName,');
    if (hasConstant && hasRoute) return RoutePatchResult.alreadyThere;

    if (!hasConstant) {
      await routesFile.writeAsString(
        DartSource.insertAbove(
          routes,
          anchor,
          routeConstant(featureName, varName),
        )!,
      );
    }
    if (!hasRoute) {
      final withImport = DartSource.addImports(router, [
        "import '$screenImport';",
      ]);
      await routerFile.writeAsString(
        DartSource.insertAbove(
          withImport,
          anchor,
          goRoute(varName, screen, _indentOf(withImport, anchor)),
        )!,
      );
    }
    return RoutePatchResult.added;
  }

  /// Whether `AppRoutes` already declares [varName] for something other than
  /// [screen] imported from [screenImport]: a route `init` wrote (`home` is
  /// its placeholder, `splash` its splash screen, `login` the auth feature's
  /// own `LoginView`), another feature's, or a constant that is no route.
  ///
  /// [register] would then report the route as already there while nothing
  /// navigates to [screen], so `create feature` refuses the name instead.
  /// False when the constant is free, or when the router already builds
  /// [screen] from [screenImport] at it (a feature whose folder was deleted
  /// and is re-created). Also true when `AppRoutes` has a member of that
  /// name that is not a `static const` (`featureDetailOf`).
  static bool isTakenByAnotherScreen(
    String libPath, {
    required String varName,
    required String screen,
    required String screenImport,
  }) {
    final routesFile = File(routesFileFor(libPath));
    if (!routesFile.existsSync()) return false;
    final members = DartSource.membersNamed(
      routesFile.readAsStringSync(),
      varName,
    );
    if (members.isEmpty) return false;
    // A method or getter of that name (the template's `featureDetailOf`)
    // cannot sit beside a `static const` of the same name.
    if (members.any((member) => !member.isStaticConst)) return true;

    final routerFile = File(routerFileFor(libPath));
    final router = routerFile.existsSync() ? routerFile.readAsStringSync() : '';
    final routeStart = router.indexOf('path: AppRoutes.$varName,');
    if (routeStart < 0) return true;
    // The route's entry runs to the next GoRoute (or the end of the file).
    final nextRoute = router.indexOf('GoRoute(', routeStart);
    final route = router.substring(
      routeStart,
      nextRoute < 0 ? router.length : nextRoute,
    );
    final buildsScreen = RegExp('\\b$screen\\(').hasMatch(route);
    // The class name alone is not enough: init's auth feature has its own
    // `LoginView`, which a feature called `login` would not be.
    final importsScreen = router.contains("import '$screenImport';");
    return !(buildsScreen && importsScreen);
  }

  /// The whitespace in front of [marker] on its line.
  static String _indentOf(String source, String marker) {
    final index = source.indexOf(marker);
    final lineStart = source.lastIndexOf('\n', index) + 1;
    return source.substring(lineStart, index);
  }
}
