import 'dart:io';

import 'package:moarch/src/runner.dart';
import 'package:moarch/src/templates/misc/skills_templates.dart';
import 'package:moarch/src/utils/project_inspector.dart';
import 'package:moarch/src/utils/project_manifest.dart';
import 'package:moarch/src/utils/support_window.dart';
import 'package:moarch/src/utils/widget_catalog.dart';
import 'package:moarch/src/version.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  late Directory project;

  setUp(() {
    project = Directory.systemTemp.createTempSync('moarch_support');
    File(p.join(project.path, 'pubspec.yaml')).writeAsStringSync('name: app\n');
    Directory(p.join(project.path, 'lib')).createSync();
  });
  tearDown(() => project.deleteSync(recursive: true));

  void scaffoldedWith(String version) => File(
    p.join(project.path, ProjectManifest.fileName),
  ).writeAsStringSync("version: '$version'\ngenerated_with: '$version'\n");

  Future<bool> offersNewSkills() async {
    File(p.join(project.path, SkillsTemplates.all.first.agentsPath))
      ..createSync(recursive: true)
      ..writeAsStringSync('');
    final findings = await ProjectInspector.inspect(project.path);
    return findings.any((f) => f.message.contains('Agent skills added since'));
  }

  test('covers the running major and nothing older', () {
    expect(
      packageVersion.split('.').first,
      supportedSince.split('.').first,
      reason: 'a new major moves supportedSince with it',
    );
    expect(SupportWindow.covers(packageVersion), isTrue);
    expect(SupportWindow.covers(supportedSince), isTrue);
    expect(SupportWindow.covers('11.99.99'), isFalse);
    expect(SupportWindow.covers('99.0.0'), isTrue);
    expect(SupportWindow.covers('unknown'), isFalse);
  });

  test('a project without a manifest is covered', () {
    expect(SupportWindow.tooOldVersionOf(project.path), isNull);
  });

  group('doctor', () {
    test('keeps the general checks for an older project', () async {
      scaffoldedWith('11.7.1');

      final findings = await ProjectInspector.inspect(project.path);

      expect(findings.first.message, startsWith('Scaffolded by moarch 11.7.1'));
      expect(findings.first.hint, contains('moarch 11.7.1'));
      expect(findings.map((f) => f.message), contains('.env is missing'));
    });

    test('offers what is new only to a covered project', () async {
      scaffoldedWith('11.7.1');
      expect(await offersNewSkills(), isFalse);

      scaffoldedWith(supportedSince);
      expect(await offersNewSkills(), isTrue);
    });
  });

  group('commands that write templates', () {
    final badge = WidgetCatalog.byName('badge')!;

    test('refuse an older project and write nothing', () async {
      scaffoldedWith('11.7.1');

      for (final command in [
        ['create', 'widget', 'badge'],
        ['create', 'feature', 'orders'],
        ['update', '--yes'],
        ['api', 'generate'],
      ]) {
        for (final path in [project.path, p.join(project.path, 'lib')]) {
          final code = await MoarchRunner().run([...command, '--path', path]);
          expect(code, 1, reason: '${command.join(' ')} in $path');
        }
      }
      expect(Directory(p.join(project.path, 'lib')).listSync(), isEmpty);
    });

    test('write into a covered project', () async {
      scaffoldedWith(supportedSince);

      final code = await MoarchRunner().run([
        'create',
        'widget',
        'badge',
        '--path',
        project.path,
      ]);

      expect(code, 0);
      final libPath = p.join(project.path, 'lib');
      expect(File(badge.pathIn(libPath)).existsSync(), isTrue);
    });

    test('still list what they know in an older project', () async {
      scaffoldedWith('11.7.1');

      final code = await MoarchRunner().run([
        'update',
        '--list',
        '--path',
        project.path,
      ]);
      expect(code, 0);
    });
  });
}
