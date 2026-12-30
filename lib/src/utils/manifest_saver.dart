import 'package:mason_logger/mason_logger.dart';

import 'project_manifest.dart';

/// Saves the manifest for a command that may do so several times, saying once
/// when an unreadable one was left as it is.
class ManifestSaver {
  /// Reports through [logger].
  ManifestSaver({required Logger logger}) : _logger = logger;

  final Logger _logger;
  bool _hasWarned = false;

  /// Saves [manifest] into the project at [root].
  Future<void> save(ProjectManifest manifest, String root) async {
    if (await manifest.save(root) || _hasWarned) return;
    _hasWarned = true;
    _logger.warn(ProjectManifest.unrecordedWarning(root));
  }
}
