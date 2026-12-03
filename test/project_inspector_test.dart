import 'dart:io';

import 'package:moarch/src/templates/core/core_templates.dart';
import 'package:moarch/src/templates/misc/dev_templates.dart';
import 'package:moarch/src/templates/misc/skills_templates.dart';
import 'package:moarch/src/utils/api_constants_utils.dart';
import 'package:moarch/src/utils/file_utils.dart';
import 'package:moarch/src/utils/injector_utils.dart';
import 'package:moarch/src/utils/project_inspector.dart';
import 'package:moarch/src/utils/project_manifest.dart';
import 'package:moarch/src/utils/widget_catalog.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  late Directory tempDir;
  late String root;
  late String libPath;

  /// A project that passes every structural check, so each test can break
  /// exactly one thing and assert on that finding alone.
  Future<void> scaffoldHealthyProject() async {
    for (final dir in ['core', 'config', 'shared']) {
      await Directory(p.join(libPath, dir)).create(recursive: true);
    }
    await File(p.join(libPath, 'main.dart')).writeAsString('void main() {}');
    await File(p.join(root, '.env')).writeAsString('API_URL=http://x');
    await File(p.join(root, '.fvmrc')).writeAsString('{}');
    await File(p.join(root, 'AGENTS.md')).writeAsString('# AGENTS.md\n');
    for (final skill in SkillsTemplates.all) {
      await File(
        p.join(root, skill.agentsPath),
      ).create(recursive: true).then((file) => file.writeAsString('---\n'));
    }
    await File(
      p.join(root, '.mcp.json'),
    ).writeAsString(SkillsTemplates.mcpJson());
    await File(p.join(root, '.vscode', 'settings.json'))
        .create(recursive: true)
        .then((file) => file.writeAsString(DevTemplates.vscodeSettings()));
    // Stands in for the symlink `fvm use` creates — the checks only ask that
    // the path resolves, and a real directory does that on every platform
    // without needing the privileges a Windows symlink would.
    await Directory(
      p.join(root, '.fvm', 'flutter_sdk'),
    ).create(recursive: true);
    // The locator is part of a healthy project in both stacks now: it is
    // where the data layer is wired, whichever one holds the state. And it is
    // five files rather than one — `injector.dart` calls a registrar per
    // layer, so every module it calls has to be there too. This fixture is
    // Riverpod, so there is no presentation module.
    await File(p.join(libPath, 'config', 'di', 'injector.dart'))
        .create(recursive: true)
        .then(
          (file) => file.writeAsString('''
final getIt = GetIt.instance;

Future<void> setupInjector() async {
  registerExternals();
  registerCoreServices();
  registerDataLayer();
  await getIt.allReady();
}
'''),
        );
    for (final module in ['external_module', 'core_module']) {
      await File(
        p.join(libPath, 'config', 'di', '$module.dart'),
      ).writeAsString('void register() {}\n');
    }
    await File(
      p.join(libPath, 'config', 'di', 'data_module.dart'),
    ).writeAsString('''
void registerDataLayer() {
  // moarch:registrations
}
''');
    await File(p.join(root, 'pubspec.yaml')).writeAsString('''
name: demo

dependencies:
  flutter_riverpod: ^2.0.0
  get_it: ^8.0.0
  envied: ^0.5.0
''');
  }

  /// Writes a widget from the catalog into the project as the generator would.
  Future<void> writeWidget(String name) async {
    final spec = WidgetCatalog.byName(name)!;
    final path = spec.pathIn(libPath);
    await Directory(p.dirname(path)).create(recursive: true);
    await File(path).writeAsString(spec.template());
  }

  List<Diagnostic> matching(List<Diagnostic> findings, String fragment) =>
      findings.where((f) => f.message.contains(fragment)).toList();

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('moarch_inspector_test');
    root = tempDir.path;
    libPath = p.join(root, 'lib');
    FileUtils.beginSession();
  });

  tearDown(() async => tempDir.delete(recursive: true));

  group('structure', () {
    test('a healthy project reports nothing', () async {
      await scaffoldHealthyProject();
      expect(await ProjectInspector.inspect(root), isEmpty);
    });

    test('flags each missing structural piece', () async {
      await scaffoldHealthyProject();
      await Directory(p.join(libPath, 'core')).delete();
      await File(p.join(root, '.env')).delete();

      final findings = await ProjectInspector.inspect(root);
      expect(matching(findings, 'lib/core/'), hasLength(1));
      expect(matching(findings, '.env'), hasLength(1));
    });
  });

  group('fvm', () {
    String settingsPath() => p.join(root, '.vscode', 'settings.json');

    test(
      'flags an SDK path that points nowhere, because the editor does not',
      () async {
        await scaffoldHealthyProject();
        // What a fresh clone looks like: .fvm/ is gitignored, so the symlink
        // the committed settings.json points at is simply absent.
        await Directory(p.join(root, '.fvm', 'flutter_sdk')).delete();

        final findings = await ProjectInspector.inspect(root);
        final finding = matching(findings, 'does not exist').single;
        expect(finding.severity, DiagnosticSeverity.error);
        expect(finding.hint, contains('fvm use'));
        // Only a human running fvm can create it.
        expect(finding.isFixable, isFalse);
      },
    );

    test(
      'flags a versioned SDK path, and --fix points it back at the symlink',
      () async {
        await scaffoldHealthyProject();
        // What `fvm use` leaves behind when it rewrites the file.
        await File(
          settingsPath(),
        ).writeAsString('{"dart.flutterSdkPath": ".fvm/versions/stable"}');

        final finding = matching(
          await ProjectInspector.inspect(root),
          'versioned path',
        ).single;
        expect(finding.severity, DiagnosticSeverity.warning);
        expect(finding.isFixable, isTrue);

        await finding.fix!();

        expect(
          await File(settingsPath()).readAsString(),
          contains('"dart.flutterSdkPath": ".fvm/flutter_sdk"'),
        );
        // The rewritten path resolves again, so the whole group falls silent.
        expect(await ProjectInspector.inspect(root), isEmpty);
      },
    );

    test('flags settings.json when it is missing entirely', () async {
      await scaffoldHealthyProject();
      await File(settingsPath()).delete();

      final finding = matching(
        await ProjectInspector.inspect(root),
        '.vscode/settings.json is missing',
      ).single;
      expect(finding.severity, DiagnosticSeverity.warning);
    });

    test('flags settings.json that never sets dart.flutterSdkPath', () async {
      await scaffoldHealthyProject();
      await File(settingsPath()).writeAsString('{"editor.tabSize": 2}');

      expect(
        matching(
          await ProjectInspector.inspect(root),
          'no dart.flutterSdkPath',
        ),
        hasLength(1),
      );
    });

    test(
      'leaves an absolute SDK path alone — that is a deliberate override',
      () async {
        await scaffoldHealthyProject();
        await File(settingsPath()).writeAsString(
          '{"dart.flutterSdkPath": "${p.join(root, 'lib').replaceAll(r'\', r'\\')}"}',
        );

        expect(await ProjectInspector.inspect(root), isEmpty);
      },
    );

    test('says nothing about a project that does not use fvm', () async {
      await scaffoldHealthyProject();
      await File(p.join(root, '.fvmrc')).delete();
      await File(settingsPath()).delete();

      // The missing .fvmrc is the structural check's finding, not this
      // group's — no editor-config noise piled on top of it.
      final findings = await ProjectInspector.inspect(root);
      expect(matching(findings, '.fvmrc'), hasLength(1));
      expect(matching(findings, 'settings.json'), isEmpty);
    });
  });

  group('the locator', () {
    /// Replaces the split layout the healthy fixture scaffolds with the one
    /// file projects generated before the split still have.
    Future<void> collapseToSingleFile() async {
      final di = Directory(p.join(libPath, 'config', 'di'));
      for (final file in di.listSync().whereType<File>()) {
        if (p.basename(file.path) != 'injector.dart') file.deleteSync();
      }
      await File(p.join(di.path, 'injector.dart')).writeAsString('''
final getIt = GetIt.instance;

Future<void> setupInjector() async {
  // moarch:registrations
}
''');
    }

    test('flags a module injector.dart calls but does not have', () async {
      await scaffoldHealthyProject();
      File(p.join(libPath, 'config', 'di', 'core_module.dart')).deleteSync();

      final findings = await ProjectInspector.inspect(root);
      final finding = matching(findings, 'core_module.dart').single;
      expect(finding.severity, DiagnosticSeverity.error);
      expect(finding.hint, contains('registerCoreServices()'));
    });

    test('flags a data module that lost its anchor', () async {
      await scaffoldHealthyProject();
      final dataFile = File(InjectorUtils.dataFileFor(libPath));
      await dataFile.writeAsString(
        dataFile.readAsStringSync().replaceAll(InjectorUtils.anchor, '//'),
      );

      final findings = await ProjectInspector.inspect(root);
      final finding = matching(findings, 'data_module.dart').single;
      expect(finding.severity, DiagnosticSeverity.warning);
      expect(finding.hint, contains('never wired up'));
    });

    test('asks a bloc project for its presentation module', () async {
      await scaffoldHealthyProject();
      await File(p.join(root, 'pubspec.yaml')).writeAsString('''
name: demo

dependencies:
  flutter_bloc: ^8.0.0
  get_it: ^8.0.0
  envied: ^0.5.0
''');

      final findings = await ProjectInspector.inspect(root);
      expect(matching(findings, 'presentation_module.dart'), hasLength(1));
    });

    test('does not ask a Riverpod project for one', () async {
      await scaffoldHealthyProject();

      final findings = await ProjectInspector.inspect(root);
      expect(matching(findings, 'presentation_module.dart'), isEmpty);
    });

    test('notes the pre-split layout without calling it a problem', () async {
      await scaffoldHealthyProject();
      await collapseToSingleFile();

      final findings = await ProjectInspector.inspect(root);
      final finding = matching(findings, 'one file').single;
      // Informational: the single file still works, and moarch still writes
      // to it. `doctor` prints this and exits 0.
      expect(finding.severity, DiagnosticSeverity.info);
      expect(finding.hint, contains('data_module'));
      // Nothing is asked of the modules a pre-split project never had.
      expect(matching(findings, 'external_module.dart'), isEmpty);
    });

    test('still wants the anchor in a pre-split locator', () async {
      await scaffoldHealthyProject();
      await collapseToSingleFile();
      final injector = File(InjectorUtils.fileFor(libPath));
      await injector.writeAsString(
        injector.readAsStringSync().replaceAll(InjectorUtils.anchor, '//'),
      );

      final findings = await ProjectInspector.inspect(root);
      expect(
        matching(findings, 'injector.dart has no').single.severity,
        DiagnosticSeverity.warning,
      );
    });

    test('a locator that is not there at all is the only finding', () async {
      await scaffoldHealthyProject();
      Directory(p.join(libPath, 'config', 'di')).deleteSync(recursive: true);

      final findings = await ProjectInspector.inspect(root);
      // One error, not five: without injector.dart the modules are moot.
      expect(matching(findings, 'config/di'), hasLength(1));
      expect(matching(findings, 'injector.dart is missing'), hasLength(1));
    });
  });

  group('code generation', () {
    test('flags app_env.g.dart when build_runner has not run', () async {
      await scaffoldHealthyProject();
      final envDir = p.join(libPath, 'config', 'env');
      await Directory(envDir).create(recursive: true);
      await File(p.join(envDir, 'app_env.dart')).writeAsString('// envied');

      final findings = await ProjectInspector.inspect(root);
      final finding = matching(findings, 'app_env.g.dart').single;
      expect(finding.severity, DiagnosticSeverity.error);
      expect(finding.hint, contains('build_runner'));
    });

    test('stays quiet once app_env.g.dart exists', () async {
      await scaffoldHealthyProject();
      final envDir = p.join(libPath, 'config', 'env');
      await Directory(envDir).create(recursive: true);
      await File(p.join(envDir, 'app_env.dart')).writeAsString('// envied');
      await File(
        p.join(envDir, 'app_env.g.dart'),
      ).writeAsString('// generated');

      expect(
        matching(await ProjectInspector.inspect(root), 'app_env.g.dart'),
        isEmpty,
      );
    });
  });

  group('localization', () {
    test('flags both localization approaches installed at once', () async {
      await scaffoldHealthyProject();
      await File(p.join(root, 'pubspec.yaml')).writeAsString('''
name: demo

dependencies:
  flutter_riverpod: ^2.0.0
  envied: ^0.5.0
  easy_localization: ^3.0.0
  flutter_localizations:
    sdk: flutter
''');

      final finding = matching(
        await ProjectInspector.inspect(root),
        'both flutter_localizations and easy_localization',
      ).single;
      expect(finding.severity, DiagnosticSeverity.warning);
      // Which one to drop is the user's call, not ours.
      expect(finding.isFixable, isFalse);
    });

    test('flags flutter_localizations without its l10n files', () async {
      await scaffoldHealthyProject();
      await File(p.join(root, 'pubspec.yaml')).writeAsString('''
name: demo

dependencies:
  flutter_riverpod: ^2.0.0
  envied: ^0.5.0
  flutter_localizations:
    sdk: flutter
''');

      expect(
        matching(await ProjectInspector.inspect(root), 'lib/l10n/ is missing'),
        hasLength(1),
      );
    });

    group('the gen-l10n header on Flutter 3.50', () {
      /// A flutter_localizations project pinned to [flutter], whose
      /// `l10n.yaml` is [l10nYaml] — the one `init` wrote before 11.2.0 by
      /// default.
      Future<File> localizedProject({
        String flutter = '3.50.0',
        String l10nYaml =
            'arb-dir: lib/l10n\n'
            'template-arb-file: app_en.arb\n'
            'output-localization-file: app_localizations.dart\n\n'
            '# flutter gen-l10n',
      }) async {
        await scaffoldHealthyProject();
        await File(p.join(root, 'pubspec.yaml')).writeAsString('''
name: demo

dependencies:
  flutter_riverpod: ^2.0.0
  envied: ^0.5.0
  flutter_localizations:
    sdk: flutter
''');
        await File(
          p.join(root, '.fvmrc'),
        ).writeAsString('{\n  "flutter": "$flutter"\n}\n');
        await Directory(p.join(libPath, 'l10n')).create(recursive: true);
        final file = File(p.join(root, 'l10n.yaml'));
        await file.writeAsString(l10nYaml);
        return file;
      }

      test('adds the header to an l10n.yaml from before it', () async {
        final l10nYaml = await localizedProject();

        final finding = matching(
          await ProjectInspector.inspect(root),
          'l10n.yaml has no header',
        ).single;
        expect(finding.severity, DiagnosticSeverity.warning);
        expect(finding.isFixable, isTrue);
        await finding.fix!();

        final fixed = await l10nYaml.readAsString();
        expect(fixed, startsWith('arb-dir: lib/l10n\n'));
        expect(
          fixed,
          contains('\nheader: "// ignore_for_file: deprecated_member_use"\n'),
        );
        expect(
          matching(
            await ProjectInspector.inspect(root),
            'l10n.yaml has no header',
          ),
          isEmpty,
          reason: 'a second run finds nothing to do',
        );
      });

      test(
        'is quiet on a pin before 3.50, where nothing is deprecated',
        () async {
          await localizedProject(flutter: '3.47.9');

          expect(
            matching(
              await ProjectInspector.inspect(root),
              'l10n.yaml has no header',
            ),
            isEmpty,
          );
        },
      );

      test('leaves a header the project chose alone', () async {
        await localizedProject(
          l10nYaml:
              'arb-dir: lib/l10n\n'
              'header-file: l10n_header.txt\n',
        );

        expect(
          matching(
            await ProjectInspector.inspect(root),
            'l10n.yaml has no header',
          ),
          isEmpty,
        );
      });

      test('what init writes needs no fix', () async {
        await localizedProject(l10nYaml: DevTemplates.l10nYaml());

        expect(
          matching(
            await ProjectInspector.inspect(root),
            'l10n.yaml has no header',
          ),
          isEmpty,
        );
      });
    });
  });

  group('router', () {
    test('flags go_router without config/router/', () async {
      await scaffoldHealthyProject();
      await File(p.join(root, 'pubspec.yaml')).writeAsString('''
name: demo

dependencies:
  flutter_riverpod: ^2.0.0
  envied: ^0.5.0
  go_router: ^14.0.0
''');

      expect(
        matching(
          await ProjectInspector.inspect(root),
          'config/router/ is missing',
        ),
        hasLength(1),
      );
    });

    test('notes a router with no anchor, and not one that has it', () async {
      await scaffoldHealthyProject();
      await File(p.join(root, 'pubspec.yaml')).writeAsString('''
name: demo

dependencies:
  flutter_riverpod: ^2.0.0
  envied: ^0.5.0
  go_router: ^14.0.0
''');
      final routerDir = p.join(libPath, 'config', 'router');
      await Directory(routerDir).create(recursive: true);
      await File(
        p.join(routerDir, 'app_router.dart'),
      ).writeAsString('// routes: [\n// moarch:routes\n');
      await File(
        p.join(routerDir, 'app_routes.dart'),
      ).writeAsString('abstract final class AppRoutes {}\n');

      final finding = matching(
        await ProjectInspector.inspect(root),
        'moarch:routes',
      ).single;
      expect(finding.severity, DiagnosticSeverity.info);
      expect(finding.message, startsWith('app_routes.dart has no'));

      await File(p.join(routerDir, 'app_routes.dart')).writeAsString(
        'abstract final class AppRoutes {\n  // moarch:routes\n}\n',
      );
      expect(
        matching(await ProjectInspector.inspect(root), 'moarch:routes'),
        isEmpty,
      );
    });

    test('flags config/router/ without go_router', () async {
      await scaffoldHealthyProject();
      final routerDir = p.join(libPath, 'config', 'router');
      await Directory(routerDir).create(recursive: true);
      await File(
        p.join(routerDir, 'app_router.dart'),
      ).writeAsString('// router');

      expect(
        matching(
          await ProjectInspector.inspect(root),
          'go_router is not in pubspec.yaml',
        ),
        hasLength(1),
      );
    });
  });

  group('widget kit', () {
    test('flags a widget whose dependency was never generated', () async {
      await scaffoldHealthyProject();
      // AppSwitch imports AppInputStyle; generate only the switch.
      await writeWidget('switch');

      final finding = matching(
        await ProjectInspector.inspect(root),
        'AppInputStyle is missing',
      ).single;
      expect(finding.severity, DiagnosticSeverity.error);
      expect(finding.isFixable, isTrue);
    });

    test('the fix generates the missing dependency', () async {
      await scaffoldHealthyProject();
      await writeWidget('switch');

      final finding = matching(
        await ProjectInspector.inspect(root),
        'AppInputStyle is missing',
      ).single;
      await finding.fix!();

      final style = WidgetCatalog.byName('input-style')!;
      expect(
        File(p.join(libPath, 'shared', 'widgets', style.file)).existsSync(),
        isTrue,
      );
      // And the project is clean afterwards.
      expect(
        matching(
          await ProjectInspector.inspect(root),
          'AppInputStyle is missing',
        ),
        isEmpty,
      );
    });

    test('names every dependent of a missing widget', () async {
      await scaffoldHealthyProject();
      await writeWidget('switch');
      await writeWidget('slider');

      final finding = matching(
        await ProjectInspector.inspect(root),
        'AppInputStyle is missing',
      ).single;
      expect(finding.message, contains('slider'));
      expect(finding.message, contains('switch'));
    });

    test('flags a pub package a generated widget needs', () async {
      await scaffoldHealthyProject();
      await writeWidget('avatar'); // needs cached_network_image

      final finding = matching(
        await ProjectInspector.inspect(root),
        'cached_network_image is missing',
      ).single;
      expect(finding.isFixable, isTrue);
    });

    test('the fix adds the package to pubspec.yaml', () async {
      await scaffoldHealthyProject();
      await writeWidget('avatar');

      final finding = matching(
        await ProjectInspector.inspect(root),
        'cached_network_image is missing',
      ).single;
      await finding.fix!();

      final pubspec = await File(p.join(root, 'pubspec.yaml')).readAsString();
      expect(pubspec, contains('cached_network_image'));
      expect(
        matching(
          await ProjectInspector.inspect(root),
          'cached_network_image is missing',
        ),
        isEmpty,
      );
    });

    test('stays quiet when the package is already present', () async {
      await scaffoldHealthyProject();
      await File(p.join(root, 'pubspec.yaml')).writeAsString('''
name: demo

dependencies:
  flutter_riverpod: ^2.0.0
  envied: ^0.5.0
  cached_network_image: ^3.0.0
''');
      await writeWidget('avatar');

      expect(
        matching(await ProjectInspector.inspect(root), 'cached_network_image'),
        isEmpty,
      );
    });

    test('does not ask for the other stack\'s widgets', () async {
      await scaffoldHealthyProject();
      // The preview lists the whole kit as its deps; a Riverpod project never
      // has the bloc-only AppStatusView, and never imports it.
      await writeWidget('design-system');

      final findings = await ProjectInspector.inspect(root);
      expect(matching(findings, 'AppStatusView is missing'), isEmpty);
      expect(matching(findings, 'AppAsyncView is missing'), hasLength(1));
    });

    test('a bloc project is not asked for the Riverpod-only ones', () async {
      await scaffoldHealthyProject();
      await File(p.join(root, 'pubspec.yaml')).writeAsString('''
name: demo

dependencies:
  flutter_bloc: ^8.0.0
  get_it: ^8.0.0
  envied: ^0.5.0
''');
      await writeWidget('design-system');

      final findings = await ProjectInspector.inspect(root);
      expect(matching(findings, 'AppAsyncView is missing'), isEmpty);
      expect(matching(findings, 'ActionListener is missing'), isEmpty);
      expect(matching(findings, 'AppStatusView is missing'), hasLength(1));
    });

    test('reports nothing when no widgets are generated', () async {
      await scaffoldHealthyProject();
      expect(await ProjectInspector.inspect(root), isEmpty);
    });
  });

  group('generatedWidgets', () {
    test('detects exactly the widgets present on disk', () async {
      await scaffoldHealthyProject();
      await writeWidget('button');
      await writeWidget('card');

      final names = ProjectInspector.generatedWidgets(
        libPath,
      ).map((s) => s.name).toSet();
      expect(names, {'button', 'card'});
    });

    test('is empty for a project with no widgets', () async {
      await scaffoldHealthyProject();
      expect(ProjectInspector.generatedWidgets(libPath), isEmpty);
    });
  });

  group('mogen', () {
    test('swaps the mogen dev dependencies for mocktail', () async {
      await scaffoldHealthyProject();
      final pubspec = File(p.join(root, 'pubspec.yaml'));
      await pubspec.writeAsString(
        '${await pubspec.readAsString()}'
        'dev_dependencies:\n'
        '  mogen_unit_tests: ^1.4.2\n'
        '  mogen_integration_tests: ^1.1.1\n',
      );

      final finding = matching(
        await ProjectInspector.inspect(root),
        'replaced by `moarch create tests`',
      ).single;
      expect(finding.severity, DiagnosticSeverity.info);

      await finding.fix!();

      final after = await pubspec.readAsString();
      expect(after, isNot(contains('mogen_')));
      expect(after, contains('mocktail:'));
      // Riverpod fixture: no bloc_test.
      expect(after, isNot(contains('bloc_test')));
      expect(await ProjectInspector.inspect(root), isEmpty);
    });
  });

  group('agent skills', () {
    Future<void> removeSkills() =>
        Directory(p.join(root, '.agents')).delete(recursive: true);

    test('offers them to a project that has AGENTS.md but no skills', () async {
      await scaffoldHealthyProject();
      await removeSkills();

      final finding = matching(
        await ProjectInspector.inspect(root),
        'No agent skills',
      ).single;
      expect(finding.severity, DiagnosticSeverity.info);

      await finding.fix!();

      for (final skill in SkillsTemplates.all) {
        expect(File(p.join(root, skill.agentsPath)).existsSync(), isTrue);
        expect(File(p.join(root, skill.claudePath)).existsSync(), isTrue);
      }
      expect(
        File(p.join(root, '.claude', 'settings.json')).existsSync(),
        isTrue,
      );
      expect(
        File(p.join(root, '.gemini', 'settings.json')).existsSync(),
        isTrue,
      );
      expect(await ProjectInspector.inspect(root), isEmpty);
    });

    test('leaves alone a project from 9.1.0 on that has none', () async {
      await scaffoldHealthyProject();
      await removeSkills();
      // Written by hand: `save` stamps the running version, not this one.
      await File(
        p.join(root, ProjectManifest.fileName),
      ).writeAsString("version: '9.1.0'\nstack: []\n");

      expect(
        matching(await ProjectInspector.inspect(root), 'No agent skills'),
        isEmpty,
      );
    });

    test('a project with no AGENTS.md gets the skills with it', () async {
      await scaffoldHealthyProject();
      await removeSkills();
      await File(p.join(root, 'AGENTS.md')).delete();

      final findings = await ProjectInspector.inspect(root);
      // One offer, not two: the AGENTS.md fix brings the skills along.
      expect(matching(findings, 'No agent skills'), isEmpty);
      await matching(findings, 'No AGENTS.md').single.fix!();

      final agents = await File(p.join(root, 'AGENTS.md')).readAsString();
      expect(agents, contains('## Skills'));
      expect(
        File(p.join(root, SkillsTemplates.all.last.agentsPath)).existsSync(),
        isTrue,
      );
    });

    File skillFile(String slug) =>
        File(p.join(root, SkillsTemplates.bySlug(slug)!.agentsPath));

    test('offers the skills added since the project was scaffolded', () async {
      await scaffoldHealthyProject();
      await skillFile('plan-feature').parent.delete(recursive: true);
      await skillFile('fix-bug').parent.delete(recursive: true);

      final finding = matching(
        await ProjectInspector.inspect(root),
        'Agent skills added since',
      ).single;
      expect(finding.severity, DiagnosticSeverity.info);
      expect(finding.message, contains('moarch-plan-feature, moarch-fix-bug'));

      await finding.fix!();

      for (final slug in ['plan-feature', 'fix-bug']) {
        final skill = SkillsTemplates.bySlug(slug)!;
        expect(skillFile(slug).existsSync(), isTrue);
        expect(File(p.join(root, skill.claudePath)).existsSync(), isTrue);
      }
      // The ones it already had are not rewritten.
      expect(await skillFile('review').readAsString(), '---\n');
      expect(await ProjectInspector.inspect(root), isEmpty);
    });

    test('leaves alone a skill the project generated and deleted', () async {
      await scaffoldHealthyProject();
      final skill = SkillsTemplates.bySlug('fix-bug')!;
      await skillFile('fix-bug').parent.delete(recursive: true);
      await File(p.join(root, ProjectManifest.fileName)).writeAsString(
        "version: '9.4.0'\nstack: []\nfiles:\n  '${skill.agentsPath}': 'abc'\n",
      );

      expect(
        matching(
          await ProjectInspector.inspect(root),
          'Agent skills added since',
        ),
        isEmpty,
      );
    });
  });

  group('dart mcp server', () {
    Future<void> removeMcp() => File(p.join(root, '.mcp.json')).delete();

    test('offers .mcp.json to a project that has the skills', () async {
      await scaffoldHealthyProject();
      await removeMcp();

      final finding = matching(
        await ProjectInspector.inspect(root),
        'No Dart MCP server',
      ).single;
      expect(finding.severity, DiagnosticSeverity.info);

      await finding.fix!();

      expect(
        await File(p.join(root, '.mcp.json')).readAsString(),
        SkillsTemplates.mcpJson(),
      );
      expect(await ProjectInspector.inspect(root), isEmpty);
    });

    test('never rewrites a .mcp.json the team wrote', () async {
      await scaffoldHealthyProject();
      const theirs = '{"mcpServers": {"figma": {"command": "figma-mcp"}}}';
      await File(p.join(root, '.mcp.json')).writeAsString(theirs);

      final finding = matching(
        await ProjectInspector.inspect(root),
        '.mcp.json has no Dart MCP server',
      ).single;
      expect(finding.fix, isNull);
      expect(finding.hint, contains('"mcp-server"'));
      expect(await File(p.join(root, '.mcp.json')).readAsString(), theirs);
    });

    test('leaves alone a project that generated it and deleted it', () async {
      await scaffoldHealthyProject();
      await removeMcp();
      await File(p.join(root, ProjectManifest.fileName)).writeAsString(
        "version: '9.10.0'\nstack: []\nfiles:\n  '.mcp.json': 'abc'\n",
      );

      expect(
        matching(await ProjectInspector.inspect(root), 'Dart MCP server'),
        isEmpty,
      );
    });

    test('is not offered without the skills', () async {
      await scaffoldHealthyProject();
      await removeMcp();
      await Directory(p.join(root, '.agents')).delete(recursive: true);

      expect(
        matching(await ProjectInspector.inspect(root), 'Dart MCP server'),
        isEmpty,
      );
    });
  });

  group('auth', () {
    setUp(scaffoldHealthyProject);

    Future<void> writeRestAuth() => File(
      p.join(
        libPath,
        'features',
        'auth',
        'presentation',
        'notifiers',
        'auth_notifier.dart',
      ),
    ).create(recursive: true);

    test('writes the UserModel a pre-9.3.0 REST auth feature lacks', () async {
      await writeRestAuth();

      final finding = matching(
        await ProjectInspector.inspect(root),
        'no UserModel',
      ).single;
      expect(finding.isFixable, isTrue);
      await finding.fix!();

      final model = File(
        p.join(
          libPath,
          'features',
          'auth',
          'data',
          'models',
          'user_model.dart',
        ),
      );
      expect(model.readAsStringSync(), contains('abstract class UserModel'));
      expect(
        matching(await ProjectInspector.inspect(root), 'UserModel'),
        isEmpty,
      );
    });

    test('finds a UserModel still under domain/, from before 10.0.0', () async {
      await writeRestAuth();
      await File(
        p.join(
          libPath,
          'features',
          'auth',
          'domain',
          'models',
          'user_model.dart',
        ),
      ).create(recursive: true);

      expect(
        matching(await ProjectInspector.inspect(root), 'UserModel'),
        isEmpty,
      );
    });

    test('leaves a Firebase auth feature alone', () async {
      await writeRestAuth();
      await File(
        p.join(
          libPath,
          'features',
          'auth',
          'data',
          'models',
          'auth_user_model.dart',
        ),
      ).create(recursive: true);

      expect(
        matching(await ProjectInspector.inspect(root), 'UserModel'),
        isEmpty,
      );
    });

    test(
      'offers the account screens and their routes to an older feature',
      () async {
        await writeRestAuth();
        final routes = File(
          p.join(libPath, 'config', 'router', 'app_routes.dart'),
        );
        await routes.create(recursive: true);
        await routes.writeAsString('''
abstract final class AppRoutes {
  static const login = '/login';
  static const register = '/register';

  static const publicRoutes = {login, register};
}
''');

        final finding = matching(
          await ProjectInspector.inspect(root),
          'password-reset',
        ).single;
        await finding.fix!();

        final views = p.join(
          libPath,
          'features',
          'auth',
          'presentation',
          'views',
        );
        expect(
          File(p.join(views, 'forgot_password_view.dart')).existsSync(),
          isTrue,
        );
        expect(
          File(p.join(views, 'verify_email_view.dart')).existsSync(),
          isTrue,
        );
        final source = routes.readAsStringSync();
        expect(source, contains("static const verifyEmail = '/verify-email';"));
        expect(
          source,
          contains(
            'static const publicRoutes = {login, register, forgotPassword};',
          ),
        );
        expect(
          matching(await ProjectInspector.inspect(root), 'password-reset'),
          isEmpty,
        );
      },
    );
  });

  group('paging', () {
    setUp(scaffoldHealthyProject);

    File libFile(String path) =>
        File(p.join(libPath, p.joinAll(path.split('/'))));

    test('writes the PagedList a project with Paginated lacks', () async {
      await libFile('core/network/paginated.dart').create(recursive: true);

      final finding = matching(
        await ProjectInspector.inspect(root),
        'No PagedList',
      ).single;
      expect(finding.severity, DiagnosticSeverity.info);
      await finding.fix!();

      expect(
        libFile('core/utils/paged_list.dart').readAsStringSync(),
        contains('class PagedList<T> {'),
      );
      expect(
        matching(await ProjectInspector.inspect(root), 'No PagedList'),
        isEmpty,
      );
    });

    test('leaves a project that does not page alone', () async {
      expect(
        matching(await ProjectInspector.inspect(root), 'No PagedList'),
        isEmpty,
      );
    });
  });

  group('endpoints', () {
    setUp(scaffoldHealthyProject);

    test('notes api_constants.dart without the anchor', () async {
      await File(ApiConstantsUtils.fileFor(libPath))
          .create(recursive: true)
          .then(
            (file) =>
                file.writeAsString('abstract final class ApiConstants {}\n'),
          );

      final finding = matching(
        await ProjectInspector.inspect(root),
        ApiConstantsUtils.anchor,
      ).single;
      expect(finding.severity, DiagnosticSeverity.info);
    });

    test('says nothing about the generated file', () async {
      await File(ApiConstantsUtils.fileFor(libPath))
          .create(recursive: true)
          .then((file) => file.writeAsString(CoreTemplates.apiConstants()));

      expect(await ProjectInspector.inspect(root), isEmpty);
    });
  });

  group('platform declarations', () {
    setUp(scaffoldHealthyProject);

    File manifest() => File(
      p.join(root, 'android', 'app', 'src', 'main', 'AndroidManifest.xml'),
    );

    test('declares what the media service needs, on both platforms', () async {
      await File(
        p.join(libPath, 'core', 'services', 'media_service.dart'),
      ).create(recursive: true);
      await manifest()
          .create(recursive: true)
          .then(
            (file) => file.writeAsString(
              '<manifest>\n    <application>\n    </application>\n</manifest>\n',
            ),
          );
      final plist = File(p.join(root, 'ios', 'Runner', 'Info.plist'));
      await plist
          .create(recursive: true)
          .then(
            (file) =>
                file.writeAsString('<plist>\n<dict>\n</dict>\n</plist>\n'),
          );

      final finding = matching(
        await ProjectInspector.inspect(root),
        'MediaService',
      ).single;
      expect(finding.isFixable, isTrue);
      await finding.fix!();

      expect(
        manifest().readAsStringSync(),
        contains('android.permission.CAMERA'),
      );
      expect(plist.readAsStringSync(), contains('NSCameraUsageDescription'));
      expect(await ProjectInspector.inspect(root), isEmpty);
    });

    test(
      'applying every fix to Info.plist keeps what each one wrote',
      () async {
        // A project that needs two edits to the same Info.plist: the UIScene
        // migration and the media service's usage descriptions. Each fix read
        // the file when `inspect` ran, so the second overwrote the first.
        await File(
          p.join(libPath, 'core', 'services', 'media_service.dart'),
        ).create(recursive: true);
        final plist = File(p.join(root, 'ios', 'Runner', 'Info.plist'));
        await plist
            .create(recursive: true)
            .then(
              (file) =>
                  file.writeAsString('<plist>\n<dict>\n</dict>\n</plist>\n'),
            );
        await File(
          p.join(root, 'ios', 'Runner', 'AppDelegate.swift'),
        ).writeAsString('''
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
''');

        final fixable = (await ProjectInspector.inspect(
          root,
        )).where((finding) => finding.isFixable).toList();
        expect(fixable.length, greaterThanOrEqualTo(2));
        for (final finding in fixable) {
          await finding.fix!();
        }

        final written = plist.readAsStringSync();
        expect(written, contains('UIApplicationSceneManifest'));
        expect(written, contains('NSCameraUsageDescription'));
      },
    );

    test('says nothing without the platform folders', () async {
      await File(
        p.join(libPath, 'core', 'services', 'media_service.dart'),
      ).create(recursive: true);

      expect(await ProjectInspector.inspect(root), isEmpty);
    });
  });
}
