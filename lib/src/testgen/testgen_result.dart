import 'dart:io';

import '../utils/project_manifest.dart';
import 'testgen_conventions.dart';

/// What one generator run did, for `moarch create tests` to report.
///
/// The orchestrators collect rather than print: output belongs to the
/// command's `Logger`, and a test can assert on these lists directly.
class TestGenResult {
  /// Creates a result. With a [manifest], the files written are recorded in
  /// it, and a file whose content no longer matches its record counts as
  /// edited even while it still carries the generated marker.
  TestGenResult({
    this.manifest,
    this.projectRoot,
    this.isManifestUnreadable = false,
  });

  /// The project's manifest, or null when it has none: a project without one
  /// is not given one by a test run.
  final ProjectManifest? manifest;

  /// The project root the manifest's paths are relative to.
  final String? projectRoot;

  /// Whether the project has a manifest that cannot be read (a merge
  /// conflict left in it). Its records are out of reach, so an edit below
  /// the marker cannot be told apart from an untouched test: every existing
  /// test is then kept, as if edited, unless `--force`.
  final bool isManifestUnreadable;

  /// Features that had something to generate from.
  int featuresScanned = 0;

  /// Files written, as absolute paths.
  final List<String> written = [];

  /// Files a dry run would have written.
  final List<String> planned = [];

  /// Existing files left alone because they no longer carry the generated
  /// marker — someone edited them. `--force` overwrites them.
  final List<String> handMaintained = [];

  /// Something the generator had to skip or guess, worth a look.
  final List<String> warnings = [];

  /// Files that could not be parsed or generated.
  final List<String> errors = [];

  /// Whether anything went wrong.
  bool get hasErrors => errors.isNotEmpty;

  /// Writes [content] to [path] — or, for a dry run, only records it — unless
  /// an existing file there is hand-maintained and [force] is off.
  void emit(
    String path,
    String content, {
    required bool dryRun,
    required bool force,
  }) {
    if (dryRun) {
      planned.add(path);
      return;
    }
    final file = File(path);
    if (!force && file.existsSync()) {
      final String existing;
      try {
        existing = file.readAsStringSync();
      } catch (_) {
        handMaintained.add(path);
        return;
      }
      if (isManifestUnreadable ||
          !TestGenConventions.isGenerated(existing) ||
          _editedSinceGenerated(path, existing)) {
        handMaintained.add(path);
        return;
      }
    }
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(content);
    if (manifest != null && projectRoot != null) {
      manifest!.record(projectRoot!, path, content);
    }
    written.add(path);
  }

  /// Whether [existing] differs from what a run last recorded for [path].
  ///
  /// The marker alone cannot tell: it is the first line, and a developer who
  /// edits the body leaves it in place. A file with no record (written
  /// before runs recorded them) falls back to the marker.
  bool _editedSinceGenerated(String path, String existing) {
    final recorded = (manifest == null || projectRoot == null)
        ? null
        : manifest!.recordedHash(projectRoot!, path);
    return recorded != null &&
        recorded != ProjectManifest.hashContent(existing);
  }
}
