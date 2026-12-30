import '../templates/core/cache_templates.dart';
import '../templates/core/core_templates.dart';
import 'scaffold_catalog.dart';

/// The project `init` is about to write, answering the questions a
/// [ScaffoldContext] otherwise reads off disk.
///
/// The catalog's templates render the same against either, so `init` and
/// `update` cannot disagree about a file.
class PlannedScaffoldContext extends ScaffoldContext {
  /// Creates the context of a project with [files] and [packages].
  PlannedScaffoldContext({
    required super.projectRoot,
    required String projectName,
    required Iterable<String> packages,
    required this.files,
    required this.hasDarkTheme,
    required this.hasPushEntitlement,
    required this.hasAppleSignInEntitlement,
    required this.hasHealthKitEntitlement,
    required this.hasMemoryEntitlement,
  }) : super(
         pubspec: [
           'name: $projectName',
           'dependencies:',
           for (final package in packages) '  $package',
         ].join('\n'),
       );

  /// The project-relative paths `init` writes.
  final Set<String> files;

  @override
  final bool hasDarkTheme;

  @override
  final bool hasPushEntitlement;

  @override
  final bool hasAppleSignInEntitlement;

  @override
  final bool hasHealthKitEntitlement;

  @override
  final bool hasMemoryEntitlement;

  /// The native projects come from `flutter create`, so they are on disk.
  @override
  bool hasFile(String path) =>
      files.contains(path) ||
      ((path.startsWith('android/') || path.startsWith('ios/')) &&
          super.hasFile(path));

  @override
  bool get hasRestEmailVerification => hasRestAuthFeature;

  @override
  bool get hasDartMcp => files.contains('.mcp.json');

  @override
  bool get keepsLocalRecords => hasLocalCache && !hasDio && !hasFirestore;

  @override
  List<FeatureTableRef> get featureTables => const [];

  @override
  int get databaseSchemaVersion => 1;

  @override
  late final Set<String> apiEndpoints = CoreTemplates.declaredEndpoints(
    ScaffoldCatalog.byName('api-constants')!.template(this),
  );
}
