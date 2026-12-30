import 'dart:io';

import 'project_manifest.dart';
import 'scaffold_catalog.dart';

/// What [refreshUntouched] did with a file.
enum RefreshOutcome {
  /// The project does not have the file, or it already says what the template
  /// gives.
  unchanged,

  /// The file was rewritten.
  refreshed,

  /// The file was edited since moarch wrote it, so it was left alone.
  edited,
}

/// Rewrites [spec]'s file with what its template gives for [context] now,
/// unless someone edited it since moarch wrote it. A file the project does
/// not have is left out, as `moarch update` would.
RefreshOutcome refreshUntouched(
  ScaffoldContext context,
  ProjectManifest manifest,
  ScaffoldSpec spec,
) {
  final root = context.projectRoot;
  final file = File(context.resolve(spec.pathIn(context)));
  if (!file.existsSync()) return RefreshOutcome.unchanged;
  final current = file.readAsStringSync();
  final next = spec.template(context);
  if (_normalize(current) == _normalize(next)) return RefreshOutcome.unchanged;

  final recorded = manifest.recordedHash(root, file.path);
  if (recorded == null || recorded != ProjectManifest.hashContent(current)) {
    return RefreshOutcome.edited;
  }
  file.writeAsStringSync(next);
  manifest.record(root, file.path, next);
  return RefreshOutcome.refreshed;
}

String _normalize(String content) => content.replaceAll('\r\n', '\n');
