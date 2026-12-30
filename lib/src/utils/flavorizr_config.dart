/// One flavor's ids, as `flavorizr.yaml` declares them.
typedef FlavorIds = ({String name, String? androidId, String? iosId});

/// Reads and patches `flavorizr.yaml`.
///
/// Scanned rather than parsed as YAML: it is a file the developer edits, and
/// a malformed one should leave the guides without a flavor list, not make
/// every template in the catalog throw.
abstract final class FlavorizrConfig {
  /// The file's project-relative path.
  static const String path = 'flavorizr.yaml';

  static const List<String> _iosTargetInstructions = [
    'ios:buildTargets',
    'ios:schema',
  ];

  /// Every flavor [source] declares, in its order.
  static List<FlavorIds> flavors(String source) {
    final flavors = <FlavorIds>[];
    var inFlavors = false;
    for (final line in source.split('\n').map((line) => line.trimRight())) {
      if (line == 'flavors:') {
        inFlavors = true;
        continue;
      }
      if (!inFlavors) continue;
      // Any other top-level key ends the block: `instructions:` follows it.
      if (RegExp(r'^\S').hasMatch(line)) break;

      final name = RegExp(r'^  ([a-z][a-z0-9]*):$').firstMatch(line)?.group(1);
      if (name != null) {
        flavors.add((name: name, androidId: null, iosId: null));
        continue;
      }
      if (flavors.isEmpty) continue;
      final current = flavors.last;
      final androidId = _valueOf('applicationId', line);
      final iosId = _valueOf('bundleId', line);
      if (androidId == null && iosId == null) continue;
      flavors[flavors.length - 1] = (
        name: current.name,
        androidId: current.androidId ?? androidId,
        iosId: current.iosId ?? iosId,
      );
    }
    return flavors;
  }

  /// Whether [source] lists the instructions to run and leaves out the ones
  /// that make the Xcode configurations and schemes. Without them
  /// `--flavor` fails on iOS.
  static bool lacksIosTargets(String source) =>
      _instructionsBlock.hasMatch(source) &&
      _iosTargetInstructions.any((name) => !source.contains('- $name'));

  /// [source] with the instructions [lacksIosTargets] looks for, after the
  /// other iOS ones.
  static String addIosTargets(String source) {
    if (!lacksIosTargets(source)) return source;
    final missing = [
      for (final name in _iosTargetInstructions)
        if (!source.contains('- $name')) '  - $name\n',
    ].join();
    final xcconfig = RegExp(
      r'^\s*- ios:xcconfig[^\n]*\n',
      multiLine: true,
    ).firstMatch(source);
    final at = xcconfig?.end ?? _instructionsBlock.firstMatch(source)!.end;
    return source.replaceRange(at, at, missing);
  }

  static final RegExp _instructionsBlock = RegExp(
    r'^instructions:[^\n]*\n',
    multiLine: true,
  );

  static String? _valueOf(String key, String line) =>
      RegExp('^\\s+$key:\\s*["\']?([\\w.-]+)["\']?').firstMatch(line)?.group(1);
}
