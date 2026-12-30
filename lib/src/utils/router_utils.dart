import 'dart:io';

import 'package:path/path.dart' as p;

import 'dart_source.dart';
import 'file_utils.dart';
import 'string_utils.dart';

/// What [RouterUtils.register] did with a screen's route.
enum RoutePatchResult {
  /// The project has no GoRouter, so there was nothing to add a route to.
  noRouter,

  /// The path went into `app_routes.dart` and the `GoRoute` into the
  /// feature's routes.
  added,

  /// Everything was already there: `create feature` re-run on a feature
  /// whose route is there.
  alreadyThere,

  /// One of the files has no [RouterUtils.anchor], so none was touched.
  missingAnchor,
}

/// Adds a screen's route to the project's GoRouter, the router's counterpart
/// to `InjectorUtils`.
///
/// Three files take part: `app_routes.dart` declares the path, the feature's
/// `presentation/<feature>_routes.dart` holds the `GoRoute`, and
/// `app_router.dart` spreads that list. Either all are patched or none is: a
/// route naming a constant that does not exist would not compile.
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

  /// The file listing the screens of [feature] inside [libPath].
  static String featureRoutesFileFor(String libPath, String feature) => p.join(
    libPath,
    'features',
    feature,
    'presentation',
    '${feature}_routes.dart',
  );

  /// The list in that file: `order_history` → `orderHistoryRoutes`.
  static String featureRoutesName(String feature) =>
      '${StringUtils.toCamelCase(feature)}Routes';

  /// The URL path of [segments]: `['order_history', 'create']` →
  /// `/order-history/create`.
  static String pathFor(List<String> segments) =>
      segments.map((segment) => '/${segment.replaceAll('_', '-')}').join();

  /// The `AppRoutes` constant [varName] declaring [path].
  static String routeConstant(String path, String varName) =>
      DartSource.formatMember("  static const $varName = '$path';");

  /// The `GoRoute` entry for [screen], at [indent] — the anchor's own.
  static String goRoute(String varName, String screen, String indent) =>
      DartSource.formatListEntry(
        'GoRoute(path: AppRoutes.$varName, '
        'builder: (context, state) => const $screen())',
        indent: indent.length,
      );

  /// Registers [screen] (the page on bloc, the view on Riverpod) of [feature]
  /// at [path], importing it from [screenImport] (relative to the feature's
  /// `presentation/`).
  static Future<RoutePatchResult> register(
    String libPath, {
    required String feature,
    required String path,
    required String varName,
    required String screen,
    required String screenImport,
  }) async {
    final routesFile = File(routesFileFor(libPath));
    final routerFile = File(routerFileFor(libPath));
    if (!routesFile.existsSync() || !routerFile.existsSync()) {
      return RoutePatchResult.noRouter;
    }

    final featureFile = File(featureRoutesFileFor(libPath, feature));
    final routes = routesFile.readAsStringSync();
    final router = routerFile.readAsStringSync();
    final featureRoutes = featureFile.existsSync()
        ? featureFile.readAsStringSync()
        : _emptyFeatureRoutes(feature);

    final spread = '...${featureRoutesName(feature)},';
    final patches = [
      _Patch(
        routesFile,
        routes,
        isDone: routes.contains('static const $varName '),
        entry: (_) => routeConstant(path, varName),
      ),
      _Patch(
        featureFile,
        featureRoutes,
        isDone: _routeOf(featureRoutes, varName) != null,
        importUri: screenImport,
        entry: (indent) => goRoute(varName, screen, indent),
      ),
      _Patch(
        routerFile,
        router,
        isDone: router.contains(spread),
        importUri: _featureRoutesImport(feature),
        entry: (indent) => '$indent$spread',
      ),
    ].where((patch) => !patch.isDone).toList();

    if (patches.isEmpty) return RoutePatchResult.alreadyThere;
    if (patches.any((patch) => !patch.source.contains(anchor))) {
      return RoutePatchResult.missingAnchor;
    }
    for (final patch in patches) {
      final patched = patch.apply();
      if (patch.file.existsSync()) {
        await patch.file.writeAsString(patched);
      } else {
        await FileUtils.writeFile(patch.file.path, patched);
      }
    }
    return RoutePatchResult.added;
  }

  /// What to write by hand, and where, when [register] answered
  /// [RoutePatchResult.missingAnchor].
  static List<String> manualSteps({
    required String feature,
    required String path,
    required String varName,
    required String screen,
  }) => [
    'In AppRoutes:',
    routeConstant(path, varName),
    'In ${featureRoutesName(feature)} '
        '(features/$feature/presentation/${feature}_routes.dart):',
    goRoute(varName, screen, '  '),
    "In app_router.dart's routes, unless it is there:",
    '    ...${featureRoutesName(feature)},',
  ];

  /// Whether [varName] in `AppRoutes` belongs to something other than
  /// [screen] of [feature]: a route `init` wrote (`home` is its placeholder,
  /// `login` the auth feature's own `LoginView`), another feature's, or a
  /// member that is no route at [path].
  ///
  /// [register] would then report the route as already there while nothing
  /// navigates to [screen], so the commands refuse the name instead. False
  /// when the constant is free, or is [path] and no other screen is built
  /// there: what a feature whose folder was deleted leaves behind.
  static bool isTakenByAnotherScreen(
    String libPath, {
    required String feature,
    required String path,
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
    if (members.any((member) => member.stringValue != path)) return true;

    final featureFile = featureRoutesFileFor(libPath, feature);
    for (final file in _filesWithRoutes(libPath)) {
      final source = file.readAsStringSync();
      final route = _routeOf(source, varName);
      if (route == null) continue;
      if (!p.equals(file.path, featureFile)) return true;
      final buildsScreen = RegExp('\\b$screen\\(').hasMatch(route);
      return !(buildsScreen && source.contains("import '$screenImport';"));
    }
    return false;
  }

  /// `app_router.dart` and every feature's routes.
  static Iterable<File> _filesWithRoutes(String libPath) sync* {
    final router = File(routerFileFor(libPath));
    if (router.existsSync()) yield router;
    final features = Directory(p.join(libPath, 'features'));
    if (!features.existsSync()) return;
    for (final feature in features.listSync().whereType<Directory>()) {
      final routes = File(
        featureRoutesFileFor(libPath, p.basename(feature.path)),
      );
      if (routes.existsSync()) yield routes;
    }
  }

  /// The entry of [source] that routes `AppRoutes.[varName]`, up to the next
  /// one, or null when there is none.
  static String? _routeOf(String source, String varName) {
    final start = source.indexOf('path: AppRoutes.$varName,');
    if (start < 0) return null;
    final next = source.indexOf('GoRoute(', start);
    return source.substring(start, next < 0 ? source.length : next);
  }

  static String _featureRoutesImport(String feature) =>
      '../../features/$feature/presentation/${feature}_routes.dart';

  static String _emptyFeatureRoutes(String feature) =>
      '''
import 'package:go_router/go_router.dart';

import '../../../config/router/app_routes.dart';

final List<RouteBase> ${featureRoutesName(feature)} = [
  $anchor
];
''';
}

/// One line or entry to add above [RouterUtils.anchor] in [file].
class _Patch {
  const _Patch(
    this.file,
    this.source, {
    required this.isDone,
    required this.entry,
    this.importUri,
  });

  final File file;
  final String source;
  final bool isDone;
  final String? importUri;

  /// The text to add, given the anchor's indent.
  final String Function(String indent) entry;

  String apply() {
    final uri = importUri;
    final withImport = uri == null
        ? source
        : DartSource.addImports(source, ["import '$uri';"]);
    final anchorIndex = withImport.indexOf(RouterUtils.anchor);
    final lineStart = withImport.lastIndexOf('\n', anchorIndex) + 1;
    return DartSource.insertAbove(
      withImport,
      RouterUtils.anchor,
      entry(withImport.substring(lineStart, anchorIndex)),
    )!;
  }
}
