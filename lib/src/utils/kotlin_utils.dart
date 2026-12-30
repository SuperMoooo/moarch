/// Utility helpers for editing the Android `MainActivity.kt`.
class KotlinUtils {
  KotlinUtils._();

  /// Switches `MainActivity` from `FlutterActivity` to
  /// `FlutterFragmentActivity`, which local_auth (and other plugins that show
  /// a native dialog, like biometric prompts) requires as the activity host.
  ///
  /// Returns [content] unchanged when it already extends
  /// `FlutterFragmentActivity`, or when `FlutterActivity` isn't mentioned at
  /// all (a customized MainActivity is left alone rather than risk breaking
  /// it).
  static String ensureFragmentActivity(String content) {
    if (content.contains('FlutterFragmentActivity')) return content;
    if (!content.contains('FlutterActivity')) return content;
    return content.replaceAll(
      RegExp(r'\bFlutterActivity\b'),
      'FlutterFragmentActivity',
    );
  }

  /// Whether `MainActivity` registers the restore key channel.
  static bool registersRestoreKeyChannel(String content) =>
      content.contains(_restoreKeyRegistration);

  /// Registers `RestoreKeyChannel` in `MainActivity.configureFlutterEngine`,
  /// adding the override when there is none.
  ///
  /// Returns [content] unchanged when it is already registered, or when the
  /// class is written in a way this cannot place the call in.
  static String ensureRestoreKeyChannel(String content) {
    if (registersRestoreKeyChannel(content)) return content;

    final superCall = RegExp(
      r'^([ \t]*)super\.configureFlutterEngine\((\w+)\)[ \t]*;?[ \t]*$',
      multiLine: true,
    ).firstMatch(content);
    if (superCall != null) {
      return _withImports(
        content.replaceRange(
          superCall.end,
          superCall.end,
          '\n${superCall[1]}${_registerRestoreKey(superCall[2]!)}',
        ),
        const ['restorekey.RestoreKeyChannel'],
      );
    }
    if (content.contains('configureFlutterEngine')) return content;

    final declaration = RegExp(
      r'^class\s+MainActivity\s*(?:\(\s*\))?\s*:\s*Flutter(?:Fragment)?Activity\(\)[ \t]*(\{)?',
      multiLine: true,
    ).firstMatch(content);
    if (declaration == null) return content;
    final hasBody = declaration[1] != null;
    final override =
        '    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {\n'
        '        super.configureFlutterEngine(flutterEngine)\n'
        '        ${_registerRestoreKey('flutterEngine')}\n'
        '    }';
    return _withImports(
      content.replaceRange(
        declaration.end,
        declaration.end,
        hasBody ? '\n$override\n' : ' {\n$override\n}',
      ),
      const [
        'io.flutter.embedding.engine.FlutterEngine',
        'restorekey.RestoreKeyChannel',
      ],
    );
  }

  static const String _restoreKeyRegistration = 'RestoreKeyChannel.register(';

  static String _registerRestoreKey(String engine) =>
      '$_restoreKeyRegistration$engine, applicationContext)';

  static String _withImports(String content, List<String> classes) {
    final missing = [
      for (final name in classes)
        if (!RegExp(
          '^import\\s+${RegExp.escape(name)}\\s*;?\\s*\$',
          multiLine: true,
        ).hasMatch(content))
          'import $name',
    ];
    if (missing.isEmpty) return content;
    final lines = content.split('\n');
    final lastImport = lines.lastIndexWhere((l) => l.startsWith('import '));
    if (lastImport != -1) {
      lines.insertAll(lastImport + 1, missing);
      return lines.join('\n');
    }
    final package = lines.indexWhere((l) => l.startsWith('package '));
    lines.insertAll(package + 1, [if (package != -1) '', ...missing, '']);
    return lines.join('\n');
  }
}
