@TestOn('windows')
library;

import 'dart:io';

import 'package:moarch/src/utils/process_runner.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  test('a program in the project folder does not run in place of the one on '
      'the PATH', () async {
    final project = await Directory.systemTemp.createTemp('planted_program');
    addTearDown(() => project.delete(recursive: true));
    final marker = File(p.join(project.path, 'planted.txt'));
    File(
      p.join(project.path, 'dart.bat'),
    ).writeAsStringSync('@echo planted > "${marker.path}"\r\n');

    final exitCode = await runInTerminal('dart', [
      '--version',
    ], workingDirectory: project.path);

    expect(exitCode, 0);
    expect(marker.existsSync(), isFalse);
  });
}
