import '../version.dart';
import 'project_manifest.dart';

/// Which projects this moarch still looks after.
///
/// Every major release starts afresh: its templates, `update` and `doctor`
/// know only projects scaffolded from [supportedSince] on, so nothing written
/// for an older layout is carried from one major to the next.
abstract final class SupportWindow {
  /// The version that scaffolded [projectRoot] when it is older than
  /// [supportedSince], or null when the project is covered.
  ///
  /// A project without a manifest cannot say, so it counts as covered.
  static String? tooOldVersionOf(String projectRoot) {
    final version = ProjectManifest.load(projectRoot)?.generatedWith;
    return version == null || covers(version) ? null : version;
  }

  /// Whether a project scaffolded by [version] is covered. A version that
  /// does not parse is not.
  static bool covers(String version) => _isAtLeast(version, supportedSince);

  /// Whether the project in [projectRoot] was scaffolded before [release],
  /// and so never offered what that release added. A project without a
  /// manifest cannot say, so it counts as not.
  static bool predates(String projectRoot, String release) {
    final version = ProjectManifest.load(projectRoot)?.generatedWith;
    return version != null && !_isAtLeast(version, release);
  }

  static bool _isAtLeast(String version, String release) {
    final parts = _partsOf(version);
    if (parts == null) return false;
    final floor = _partsOf(release)!;
    for (var i = 0; i < floor.length; i++) {
      if (parts[i] != floor[i]) return parts[i] > floor[i];
    }
    return true;
  }

  /// What a developer with a project from [version] can do.
  static String adviceFor(String version) {
    final release = _partsOf(version)?.join('.');
    final pinned = release == null ? '' : ' $release';
    return 'Keep using the moarch that wrote it (`dart pub global activate '
        'moarch$pinned`), or move the project over by hand — CHANGELOG.md '
        'says what changed — and set `generated_with: \'$supportedSince\'` '
        'in ${ProjectManifest.fileName}.';
  }

  static List<int>? _partsOf(String version) {
    final match = RegExp(r'^(\d+)\.(\d+)\.(\d+)').firstMatch(version);
    return match == null
        ? null
        : [for (var i = 1; i <= 3; i++) int.parse(match[i]!)];
  }
}
