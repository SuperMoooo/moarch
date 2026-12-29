import 'dart:io';

import 'package:moarch/src/utils/state_management.dart';
import 'package:moarch/src/utils/widget_catalog.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// `generated_format_test.dart` covers what `init` writes; most of the kit is
/// created on demand, for whichever options the project has.
void main() {
  test('every widget of the kit is already formatted, for every set of '
      'options it varies with', () async {
    final tempDir = await Directory.systemTemp.createTemp('moarch_kit_format');
    addTearDown(() => tempDir.delete(recursive: true));
    File(
      p.join(tempDir.path, 'pubspec.yaml'),
    ).writeAsStringSync('name: kit\nenvironment:\n  sdk: ^3.14.0\n');

    final written = <String>{};
    for (final (index, variants) in _everyVariant().indexed) {
      for (final spec in WidgetCatalog.all) {
        final source = WidgetCatalog.sourceFor(spec, variants);
        if (!written.add('${spec.name}\n$source')) continue;
        File(p.join(tempDir.path, 'lib', '${spec.name}__$index.dart'))
          ..createSync(recursive: true)
          ..writeAsStringSync(source);
      }
    }

    final result = await Process.run(
      'dart',
      ['format', '--output=none', '--show=changed', 'lib'],
      workingDirectory: tempDir.path,
      runInShell: Platform.isWindows,
    );
    final unformatted = [
      for (final line in (result.stdout as String).split('\n'))
        if (line.startsWith('Changed ')) line.trim(),
    ];

    expect(unformatted, isEmpty);
    expect(result.exitCode, 0, reason: '${result.stderr}');
  });
}

Iterable<WidgetVariants> _everyVariant() sync* {
  for (final stateManagement in StateManagement.values) {
    for (final hasDarkTheme in [false, true]) {
      for (final (hasDio, hasFirestore, apiEndpoints) in [
        (false, false, <String>{}),
        (true, false, <String>{}),
        (true, false, {'configMaintenance', 'configAppVersion'}),
        (false, true, <String>{}),
      ]) {
        yield WidgetVariants(
          stateManagement: stateManagement,
          hasBiometric: hasDarkTheme,
          hasFirestore: hasFirestore,
          hasDio: hasDio,
          hasDarkTheme: hasDarkTheme,
          apiEndpoints: apiEndpoints,
        );
      }
    }
  }
}
