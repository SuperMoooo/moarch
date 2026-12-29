import 'dart:io';

import 'package:moarch/src/utils/project_manifest.dart';
import 'package:moarch/src/utils/widget_catalog.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  // The real CLI in a child process: its stdin and stdout are pipes, as in
  // CI, so nothing stands in for the terminal check. `update` without --yes
  // must exit 1 asking for --yes, not crash with "No terminal attached".
  test('moarch update without --yes, run with no terminal, asks for --yes '
      'and writes nothing', () async {
    final tempDir = Directory.systemTemp.createTempSync('moarch_update_ci');
    addTearDown(() => tempDir.deleteSync(recursive: true));
    final root = tempDir.path;

    final spec = WidgetCatalog.byName('error-view')!;
    final widgetPath = spec.pathIn(p.join(root, 'lib'));
    final stale = '// written by an older moarch\n${spec.template()}';
    File(widgetPath)
      ..createSync(recursive: true)
      ..writeAsStringSync(stale);
    final manifest = ProjectManifest.loadOrCreate(root)
      ..record(root, widgetPath, stale);
    expect(await manifest.save(root), isTrue);

    final result = await Process.run(Platform.resolvedExecutable, [
      'run',
      p.join(Directory.current.path, 'bin', 'main.dart'),
      'update',
      '--path',
      root,
    ]);
    final output = '${result.stdout}\n${result.stderr}';

    expect(result.exitCode, 1, reason: output);
    expect(output, contains('--yes'));
    expect(output, isNot(contains('No terminal attached')));
    expect(File(widgetPath).readAsStringSync(), stale);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
