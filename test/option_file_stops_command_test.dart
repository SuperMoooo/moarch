import 'dart:io';

import 'package:moarch/src/runner.dart';
import 'package:moarch/src/utils/scaffold_catalog.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support/unreadable_files.dart';

const _theme = 'lib/config/theme/app_theme.dart';

void main() {
  late Directory tempDir;
  late String root;
  late RecordingLogger logger;

  File file(String relative) => fileIn(root, relative);

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('moarch_option_file');
    root = tempDir.path;
    logger = RecordingLogger();
    file('pubspec.yaml').writeAsStringSync(
      'name: demo\ndependencies:\n  flutter_riverpod: ^3.0.0\n',
    );
    for (final name in ['constants', 'theme']) {
      final spec = ScaffoldCatalog.byName(name)!;
      file(spec.path)
        ..createSync(recursive: true)
        ..writeAsStringSync(spec.template(ScaffoldContext.detect(root)));
    }
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  // The theme stops `create feature` after its spinner started, and a spinner
  // reports the file on stdout, past the logger.
  for (final (command, unreadable, isReportedByLogger) in [
    ('create widget toast', _theme, true),
    ('create widget toast', 'pubspec.yaml', true),
    ('create feature --all invoices', _theme, false),
    ('create feature --all invoices', 'pubspec.yaml', true),
    ('create table orders', 'pubspec.yaml', true),
    ('create tests', 'pubspec.yaml', true),
    ('create model orders order', 'pubspec.yaml', true),
    ('create bloc orders cart', 'pubspec.yaml', true),
    ('create scope orders checkout', 'pubspec.yaml', true),
  ]) {
    for (final MapEntry(key: encoding, value: encode)
        in unreadableEncodings.entries) {
      test('`$command` fails and writes nothing when $unreadable, which it '
          'reads options from, is $encoding', () async {
        file(
          unreadable,
        ).writeAsBytesSync(encode(file(unreadable).readAsStringSync()));
        Directory(
          p.join(root, 'lib', 'features', 'orders'),
        ).createSync(recursive: true);
        final before = snapshotOf(root);

        final code = await MoarchRunner(
          logger: logger,
        ).run([...command.split(' '), '--path', p.join(root, 'lib')]);

        expect(code, isNot(0));
        expect(snapshotOf(root), before);
        if (isReportedByLogger) {
          expect(logger.everything, contains(p.basename(unreadable)));
        }
      });
    }
  }

  for (final (command, unreadable) in [
    ('create flavors', 'pubspec.yaml'),
    ('create flavors', 'android/app/build.gradle.kts'),
    ('l10n extract', 'pubspec.yaml'),
  ]) {
    for (final MapEntry(key: encoding, value: encode)
        in unreadableEncodings.entries) {
      test('`$command` fails and writes nothing when $unreadable is '
          '$encoding', () async {
        file('android/app/build.gradle.kts')
          ..createSync(recursive: true)
          ..writeAsStringSync('applicationId = "com.acme.shop"\n');
        file('l10n.yaml').writeAsStringSync('arb-dir: lib/l10n\n');
        file(unreadable).saveUnreadable(encode);
        final before = snapshotOf(root);

        final code = await MoarchRunner(
          logger: logger,
        ).run([...command.split(' '), '--path', root]);

        expect(code, isNot(0));
        expect(snapshotOf(root), before);
        expect(logger.everything, contains(p.basename(unreadable)));
      });
    }
  }
}
