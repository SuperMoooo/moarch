/// Utility helpers for editing the Android `app/build.gradle.kts`.
class GradleUtils {
  GradleUtils._();

  static const _desugarDependency = 'com.android.tools:desugar_jdk_libs:2.1.5';

  /// The `compileSdk` the plugins `init` adds build against: permission_handler
  /// 13 and flutter_local_notifications 23 compile against API 37, one above
  /// what Flutter (3.47 and 3.50) sets through `flutter.compileSdkVersion`.
  static const int requiredCompileSdk = 37;

  /// Ensures `compileSdk` in [content] is at least [minimum].
  ///
  /// The template's `compileSdk = flutter.compileSdkVersion` becomes
  /// `maxOf(flutter.compileSdkVersion, 37)`, so the project follows the
  /// Flutter default again the day it catches up rather than staying pinned.
  /// A literal below the minimum is raised the same way; one at or above it,
  /// an existing `maxOf`, and a file with no recognisable `compileSdk` line
  /// are left alone.
  static String ensureCompileSdk(
    String content, {
    int minimum = requiredCompileSdk,
  }) {
    final line = RegExp(
      r'^(\s*)compileSdk\s*=\s*(.+?)\s*(//.*?)?\s*$',
      multiLine: true,
    );
    final match = line.firstMatch(content);
    if (match == null) return content;
    final value = match.group(2)!;
    final literal = int.tryParse(value);
    if (literal != null && literal >= minimum) return content;
    final floor = RegExp(r'maxOf\(\s*(.+?)\s*,\s*(\d+)\s*\)').firstMatch(value);
    if (floor != null && int.parse(floor.group(2)!) >= minimum) return content;
    final base =
        floor?.group(1) ??
        (literal == null ? value : 'flutter.compileSdkVersion');
    return content.replaceRange(
      match.start,
      match.end,
      '${match.group(1)}// At least $minimum: what permission_handler and\n'
      '${match.group(1)}// flutter_local_notifications compile against.\n'
      '${match.group(1)}compileSdk = maxOf($base, $minimum)'
      '${_trailingComment(match)}',
    );
  }

  /// The `// comment` that followed the value on its line, with the space
  /// before it, or nothing. The value is wrapped in `maxOf(...)`; a comment
  /// left inside would swallow the closing parenthesis.
  static String _trailingComment(RegExpMatch line) {
    final comment = line.group(3);
    return comment == null ? '' : ' $comment';
  }

  /// The `minSdk` LiteRT-LM runs on: flutter_edge_ai_litertlm's native
  /// library needs API 30.
  static const int localAiMinSdk = 30;

  /// Ensures `minSdk` in [content] is at least [minimum].
  ///
  /// Works like [ensureCompileSdk]: `minSdk = flutter.minSdkVersion` becomes
  /// `maxOf(flutter.minSdkVersion, 30)`, a literal below the minimum is
  /// raised, and anything at or above it is left alone.
  static String ensureMinSdk(String content, {int minimum = localAiMinSdk}) {
    final line = RegExp(
      r'^(\s*)minSdk\s*=\s*(.+?)\s*(//.*?)?\s*$',
      multiLine: true,
    );
    final match = line.firstMatch(content);
    if (match == null) return content;
    final value = match.group(2)!;
    final literal = int.tryParse(value);
    if (literal != null && literal >= minimum) return content;
    final floor = RegExp(r'maxOf\(\s*(.+?)\s*,\s*(\d+)\s*\)').firstMatch(value);
    if (floor != null && int.parse(floor.group(2)!) >= minimum) return content;
    final base =
        floor?.group(1) ?? (literal == null ? value : 'flutter.minSdkVersion');
    return content.replaceRange(
      match.start,
      match.end,
      '${match.group(1)}// At least $minimum: what LiteRT-LM (on-device AI) runs on.\n'
      '${match.group(1)}minSdk = maxOf($base, $minimum)'
      '${_trailingComment(match)}',
    );
  }

  /// Ensures Java 8+ core library desugaring is enabled.
  ///
  /// flutter_local_notifications relies on `java.time` APIs under the hood,
  /// which the Android toolchain only supports below API 26 via desugaring —
  /// omitting this makes `flutter build apk`/`appbundle` fail the first time
  /// with an error pointing at `coreLibraryDesugaring`.
  ///
  /// Returns [content] unchanged when desugaring is already enabled (the
  /// user wired it up themselves) or when the `android {` anchor can't be
  /// found (a customized build.gradle.kts is left alone rather than risk
  /// breaking it).
  static String ensureCoreLibraryDesugaring(String content) {
    if (content.contains('isCoreLibraryDesugaringEnabled')) return content;

    final lines = content.split('\n');

    final compileOptionsAnchor = lines.indexWhere(
      (line) => line.contains('compileOptions {'),
    );
    if (compileOptionsAnchor != -1) {
      final indent = RegExp(
        r'^\s*',
      ).firstMatch(lines[compileOptionsAnchor])!.group(0)!;
      lines.insert(
        compileOptionsAnchor + 1,
        '$indent    isCoreLibraryDesugaringEnabled = true',
      );
    } else {
      final androidAnchor = lines.indexWhere(
        (line) => line.trim() == 'android {',
      );
      if (androidAnchor == -1) return content;
      final indent = RegExp(
        r'^\s*',
      ).firstMatch(lines[androidAnchor])!.group(0)!;
      lines.insertAll(androidAnchor + 1, [
        '$indent    compileOptions {',
        '$indent        isCoreLibraryDesugaringEnabled = true',
        '$indent    }',
        '',
      ]);
    }

    return _withDependencies(lines.join('\n'), [
      'coreLibraryDesugaring("$_desugarDependency")',
    ]);
  }

  /// The `androidx.credentials` release the restore key channel is written
  /// against: the newest stable one.
  static const String credentialsVersion = '1.6.0';

  /// Whether [content] depends on what `RestoreKeyChannel.kt` is built on.
  static bool hasCredentials(String content) =>
      _credentialsPackages.every(content.contains);

  /// Adds the `androidx.credentials` packages `RestoreKeyChannel.kt` needs.
  /// One already declared keeps its version.
  static String ensureCredentials(String content) {
    final missing = [
      for (final package in _credentialsPackages)
        if (!content.contains(package))
          'implementation("$package$credentialsVersion")',
    ];
    return missing.isEmpty ? content : _withDependencies(content, missing);
  }

  static const _credentialsPackages = [
    'androidx.credentials:credentials:',
    'androidx.credentials:credentials-play-services-auth:',
  ];

  /// [content] with [entries] first in its `dependencies` block, which is
  /// added at the end when there is none.
  static String _withDependencies(String content, List<String> entries) {
    final lines = content.split('\n');
    final block = lines.indexWhere(
      (line) => RegExp(r'^dependencies\s*\{').hasMatch(line),
    );
    final declared = [for (final entry in entries) '    $entry'];
    if (block != -1) {
      lines.insertAll(block + 1, declared);
      return lines.join('\n');
    }
    return '${content.trimRight()}\n\n'
        'dependencies {\n${declared.join('\n')}\n}\n';
  }
}
