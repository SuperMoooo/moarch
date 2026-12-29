import 'dart:convert';
import 'dart:io';

import 'package:moarch/src/runner.dart';
import 'package:moarch/src/utils/project_file.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support/unreadable_files.dart';

void main() {
  late Directory tempDir;

  File file(String relative, List<int> bytes) =>
      File(p.join(tempDir.path, relative))
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes);

  setUp(() => tempDir = Directory.systemTemp.createTempSync('moarch_file'));
  tearDown(() => tempDir.deleteSync(recursive: true));

  group('readProjectFile', () {
    test('reads UTF-8 text, with or without a byte-order mark', () {
      final plain = file('a.dart', utf8.encode('// olá\n'));
      final marked = file('b.dart', [
        0xEF,
        0xBB,
        0xBF,
        ...plain.readAsBytesSync(),
      ]);

      expect(readProjectFile(plain), '// olá\n');
      expect(readProjectFile(marked), '// olá\n');
    });

    for (final MapEntry(key: encoding, value: encode)
        in unreadableEncodings.entries) {
      test('refuses a $encoding file with an error the CLI explains', () {
        final source = file('lib/a.dart', encode('void main() {}'));

        Object? thrown;
        try {
          readProjectFile(source);
        } on Object catch (error) {
          thrown = error;
        }

        expect(thrown, isA<UnreadableFileException>());
        expect(
          MoarchRunner.explain(thrown!),
          allOf(contains(source.path), contains('Save it as UTF-8 text')),
        );
      });
    }
  });

  group('UnreadableFiles', () {
    test('names every file it could not read, once each', () {
      final latin = file('lib/a.dart', latin1.encode('// é'));
      final utf16 = file('lib/b.dart', utf16Le('// b'));
      final unreadable = UnreadableFiles();

      unreadable
        ..read(latin)
        ..read(utf16)
        ..read(latin);

      expect(unreadable.all.map((file) => file.pathIn(tempDir.path)), [
        'lib/a.dart',
        'lib/b.dart',
      ]);
      expect(unreadable.all.first.problem, 'is not UTF-8 text');
      expect(unreadable.all.first.advice, contains('Save it as UTF-8 text'));
    });

    test("gives the system's reason for a file that cannot be opened", () {
      final unreadable = UnreadableFiles()
        ..read(File(p.join(tempDir.path, 'gone.dart')));

      expect(unreadable.all.single.problem, startsWith('cannot be opened: '));
      expect(unreadable.all.single.advice, isNot(contains('UTF-8')));
    });

    test('says how to convert a binary property list', () {
      final plist = file('Info.plist', [
        ...ascii.encode('bplist00'),
        0xD1,
        0x00,
      ]);
      final unreadable = UnreadableFiles()..read(plist);

      expect(unreadable.all.single.isBinaryPlist, isTrue);
      expect(unreadable.all.single.advice, contains('plutil -convert xml1'));
    });
  });
}
