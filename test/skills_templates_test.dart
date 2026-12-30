import 'dart:convert';

import 'package:moarch/src/templates/misc/agents_templates.dart';
import 'package:moarch/src/templates/misc/skills_templates.dart';
import 'package:moarch/src/utils/scaffold_catalog.dart';
import 'package:moarch/src/utils/state_management.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

void main() {
  SkillOptions options(
    StateManagement stateManagement, {
    bool withDio = false,
    bool withFirestore = false,
    bool withRouter = false,
    bool withWorkflows = false,
    bool withLocalization = false,
    bool withEasyLocalization = false,
    bool withDarkTheme = false,
    bool withDartMcp = false,
  }) => SkillOptions(
    stateManagement: stateManagement,
    withDio: withDio,
    withFirestore: withFirestore,
    withRouter: withRouter,
    withWorkflows: withWorkflows,
    withLocalization: withLocalization,
    withEasyLocalization: withEasyLocalization,
    withDarkTheme: withDarkTheme,
    withDartMcp: withDartMcp,
    blocConcurrency: stateManagement.isBloc,
  );

  String render(String slug, SkillOptions o) =>
      SkillsTemplates.skill(SkillsTemplates.bySlug(slug)!, o);

  /// The YAML between the opening and closing `---` of a SKILL.md.
  YamlMap frontmatter(String source) {
    expect(source, startsWith('---\n'));
    final end = source.indexOf('\n---\n', 4);
    expect(end, greaterThan(0));
    return loadYaml(source.substring(4, end)) as YamlMap;
  }

  final every = [
    for (final stack in StateManagement.values) ...[
      options(stack),
      options(
        stack,
        withDio: true,
        withFirestore: true,
        withRouter: true,
        withWorkflows: true,
        withLocalization: true,
        withDarkTheme: true,
        withDartMcp: true,
      ),
    ],
  ];

  group('frontmatter', () {
    test('every skill parses, and its name is its directory', () {
      // An agent that cannot parse the frontmatter drops the skill silently;
      // a description holding `: ` is exactly what breaks a plain scalar.
      for (final skill in SkillsTemplates.all) {
        for (final source in [
          for (final o in every) SkillsTemplates.skill(skill, o),
          SkillsTemplates.claudeSkill(skill),
        ]) {
          final yaml = frontmatter(source);
          expect(yaml['name'], skill.name);
          expect(yaml['description'], skill.description);
        }
        expect(skill.agentsPath, '.agents/skills/${skill.name}/SKILL.md');
        expect(skill.claudePath, '.claude/skills/${skill.name}/SKILL.md');
      }
    });

    test('names and descriptions fit the Agent Skills limits', () {
      for (final skill in SkillsTemplates.all) {
        expect(skill.name, matches(RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$')));
        expect(skill.name.length, lessThanOrEqualTo(64));
        expect(skill.description.length, lessThanOrEqualTo(1024));
      }
    });

    test('slugs are unique', () {
      final slugs = SkillsTemplates.all.map((s) => s.slug).toList();
      expect(slugs.toSet(), hasLength(slugs.length));
    });
  });

  group('bodies', () {
    test('every skill a body names exists', () {
      final names = SkillsTemplates.all.map((s) => s.name).toSet();
      for (final skill in SkillsTemplates.all) {
        for (final o in every) {
          final body = SkillsTemplates.skill(skill, o);
          final referenced = RegExp(
            r'`(moarch-[a-z-]+)`',
          ).allMatches(body).map((m) => m.group(1)!).toSet();
          expect(names, containsAll(referenced), reason: skill.name);
        }
      }
    });

    test('everything runs through fvm', () {
      for (final skill in SkillsTemplates.all) {
        for (final o in every) {
          final body = SkillsTemplates.skill(skill, o);
          expect(
            body,
            isNot(
              matches(
                RegExp(
                  r'(?<!fvm )(flutter|dart) (analyze|test|run|pub)',
                  multiLine: true,
                ),
              ),
            ),
            reason: '${skill.name} runs a bare flutter/dart command',
          );
        }
      }
    });

    test('create feature is fed stdin, since it prompts', () {
      final body = render('add-feature', options(StateManagement.riverpod));
      expect(body, contains('echo | moarch create feature <name>'));
      expect(
        render(
          'add-feature',
          options(StateManagement.riverpod, withDio: true, withFirestore: true),
        ),
        contains("printf '2\\n\\n' | moarch create feature <name>"),
      );
    });

    test('add-action follows the stack', () {
      final riverpod = render('add-action', options(StateManagement.riverpod));
      expect(riverpod, contains('# Add an action (Riverpod)'));
      expect(
        riverpod,
        contains('ref.read(ordersListNotifierProvider.notifier)'),
      );
      expect(riverpod, isNot(contains('BlocConsumer')));

      final bloc = render('add-action', options(StateManagement.bloc));
      expect(bloc, contains('# Add an action (Bloc)'));
      expect(
        bloc,
        contains('final class OrderDeleted extends OrdersListEvent'),
      );
      expect(bloc, contains('runAction('));
      expect(bloc, contains('droppable()'));
      expect(bloc, contains('moarch create scope'));
      expect(bloc, isNot(contains('ref.read')));
    });

    test('build-screen points a paged list at the kit and the mixin', () {
      final riverpod = render(
        'build-screen',
        options(StateManagement.riverpod, withDio: true),
      );
      expect(riverpod, contains('`PagedNotifierMixin`'));
      expect(riverpod, contains('moarch create widget paged-list'));

      final bloc = render(
        'build-screen',
        options(StateManagement.bloc, withDio: true),
      );
      expect(bloc, contains('`PagedBlocMixin`'));
      expect(bloc, contains('`loadMore(emit)`'));

      expect(
        render(
          'build-screen',
          options(StateManagement.riverpod, withFirestore: true),
        ),
        isNot(contains('PagedList')),
      );
    });

    test('the data layer names only the boundary wrappers it has', () {
      final dio = render(
        'add-endpoint',
        options(StateManagement.riverpod, withDio: true),
      );
      expect(dio, contains('safeApiCall'));
      expect(dio, isNot(contains('safeFirebaseCall')));

      final firestore = render(
        'add-endpoint',
        options(StateManagement.riverpod, withFirestore: true),
      );
      expect(firestore, contains('safeFirebaseCall'));
      expect(firestore, isNot(contains('safeApiCall')));
      // Integration tests are generated for Dio GETs only.
      expect(firestore, isNot(contains('integration test')));
    });

    test('build-screen splits by section, not by widget', () {
      for (final stack in StateManagement.values) {
        final source = render('build-screen', options(stack));
        expect(source, contains('**Split by section, not by widget.**'));
        expect(source, contains('stays inline in its'));
        expect(source, contains("the screen's `widgets/` folder"));
        expect(source, isNot(contains('Split a growing `build` into private')));
      }
    });

    test('the route section appears only with the router', () {
      expect(
        render('build-screen', options(StateManagement.bloc)),
        isNot(contains('## The route')),
      );
      final routed = render(
        'build-screen',
        options(StateManagement.bloc, withRouter: true),
      );
      expect(routed, contains('## The route'));
      expect(routed, contains('page (which provides the bloc)'));
      expect(routed, contains('`moarch create screen` add it'));
      expect(routed, contains('Never remove a `// moarch:routes` line'));
    });

    test('add-feature says the route is already there', () {
      expect(
        render('add-feature', options(StateManagement.bloc, withRouter: true)),
        contains('It adds the route too'),
      );
      expect(
        render('add-feature', options(StateManagement.riverpod)),
        isNot(contains('moarch:routes')),
      );
    });

    test('an env key reaches CI only when there are workflows', () {
      expect(
        render('add-env-key', options(StateManagement.riverpod)),
        isNot(contains('secrets.')),
      );
      expect(
        render(
          'add-env-key',
          options(StateManagement.riverpod, withWorkflows: true),
        ),
        contains(r'PAYMENTS_KEY=${{ secrets.PAYMENTS_KEY }}'),
      );
    });

    test('plan-feature asks, and leaves the building to the other skills', () {
      for (final o in every) {
        final source = render('plan-feature', o);
        expect(source, contains('recommended answer'));
        expect(source, contains('**The architecture is not a question.**'));
        expect(source, contains('`moarch-add-feature`'));
        // It writes no code, so it has no checks to pass.
        expect(source, isNot(contains('## Done when')));
      }
    });

    test('plan-feature asks only about what the project has', () {
      final bare = render('plan-feature', options(StateManagement.riverpod));
      expect(bare, contains('**Where the data comes from**'));
      expect(bare, contains('**How the user gets there**'));
      expect(bare, isNot(contains('ApiConstants')));
      expect(bare, isNot(contains('moarch create scope')));
      expect(bare, isNot(contains('**Strings**')));
      expect(bare, contains('a notifier method through `runAction`'));

      final dio = render(
        'plan-feature',
        options(StateManagement.riverpod, withDio: true),
      );
      expect(dio, contains('**The endpoints**'));
      expect(dio, isNot(contains('Firestore')));

      final full = render(
        'plan-feature',
        options(
          StateManagement.bloc,
          withDio: true,
          withFirestore: true,
          withRouter: true,
          withLocalization: true,
        ),
      );
      expect(full, contains('**Where the data lives**'));
      expect(full, contains('**The route**'));
      expect(full, contains('\n- **Who else needs the bloc**'));
      expect(full, contains('**A second tap while the first runs**'));
      expect(full, contains('**Strings**'));
      expect(full, contains('a bloc event and handler through `runAction`'));
    });

    test('fix-bug reproduces through the stack the project has', () {
      final riverpod = render('fix-bug', options(StateManagement.riverpod));
      expect(riverpod, contains('## 2. Make it fail on command'));
      expect(riverpod, contains('A unit test on the notifier'));
      expect(riverpod, contains('ordersListNotifierProvider.notifier'));
      expect(riverpod, isNot(contains('blocTest')));
      // No Dio: no integration tests, and the device loop is the fourth.
      expect(riverpod, isNot(contains('test/integration/')));
      expect(riverpod, contains('\n4. **On a device**'));

      final bloc = render(
        'fix-bug',
        options(StateManagement.bloc, withDio: true),
      );
      expect(bloc, contains('A unit test on the bloc'));
      expect(bloc, contains('blocTest<OrdersListBloc, OrdersListState>('));
      expect(bloc, contains('missing from `props`'));
      expect(bloc, contains('through `safeApiCall`'));
      expect(bloc, contains('\n4. **An integration test**'));
      expect(bloc, contains('\n5. **On a device**'));
      expect(bloc, isNot(contains('ref.read')));
    });

    test('fix-bug runs the app itself only with the Dart MCP server', () {
      final without = render('fix-bug', options(StateManagement.riverpod));
      expect(without, contains('You cannot run this yourself'));
      expect(without, isNot(contains('Dart MCP server')));

      final withMcp = render(
        'fix-bug',
        options(StateManagement.riverpod, withDartMcp: true),
      );
      expect(withMcp, contains('With the Dart MCP server connected'));
      expect(withMcp, isNot(contains('You cannot run this yourself')));
      expect(withMcp, contains('\n4. **On a device**'));
    });

    test('build-screen names the layout errors and the space rule', () {
      final body = render('build-screen', options(StateManagement.riverpod));
      for (final error in [
        'Vertical viewport was given unbounded height',
        'An InputDecorator…cannot have an unbounded width',
        'A RenderFlex overflowed',
        'Incorrect use of ParentData widget',
        'RenderBox was not laid out',
      ]) {
        expect(body, contains(error));
      }
      expect(body, contains('never lock the orientation'));
      expect(body, isNot(contains('## See it run')));

      expect(
        render(
          'build-screen',
          options(StateManagement.bloc, withDartMcp: true),
        ),
        contains('## See it run'),
      );
    });

    test('preview-widget themes the previews the way the app is themed', () {
      final light = render('preview-widget', options(StateManagement.riverpod));
      expect(light, contains('final class AppPreview extends MultiPreview'));
      expect(light, contains('materialLight: AppTheme.light,'));
      expect(light, isNot(contains('AppTheme.dark')));
      expect(light, isNot(contains('Brightness.dark')));
      expect(light, contains('fvm flutter widget-preview start'));
      expect(light, contains('lib/shared/previews/<widget>_preview.dart'));
      // The generated Dart keeps its interpolation.
      expect(light, contains(r"'$name — ${preview.brightness!.name}'"));
      expect(light, contains('no provider above it'));

      final dark = render(
        'preview-widget',
        options(StateManagement.bloc, withDarkTheme: true),
      );
      expect(dark, contains('materialDark: AppTheme.dark,'));
      expect(dark, contains('brightness: Brightness.dark'));
      expect(dark, contains('no bloc above it'));
    });

    test('preview-widget handles the strings the project translates', () {
      expect(
        render('preview-widget', options(StateManagement.riverpod)),
        isNot(contains('localizations')),
      );
      expect(
        render(
          'preview-widget',
          options(StateManagement.riverpod, withLocalization: true),
        ),
        contains('AppLocalizations.localizationsDelegates'),
      );
      expect(
        render(
          'preview-widget',
          options(StateManagement.riverpod, withEasyLocalization: true),
        ),
        contains('`.tr()` shows its key'),
      );
    });

    test('fix-bug throws an exception the project declares', () {
      // `AppException` is sealed: a test can only throw one of its kinds.
      for (final o in every) {
        final source = render('fix-bug', o);
        expect(source, contains("const ServerException(message: '"));
        expect(source, isNot(contains('const AppException(')));
      }
    });

    test('the review checks the stack the project has', () {
      expect(
        render('review', options(StateManagement.bloc)),
        contains('registerFactory'),
      );
      expect(
        render('review', options(StateManagement.riverpod)),
        contains('Notifiers are not registered in get_it'),
      );
    });

    test('make-readable keeps behaviour and the JSON keys', () {
      final skill = render('make-readable', options(StateManagement.riverpod));
      expect(skill, contains('Behaviour does not'));
      expect(skill, contains("@JsonKey(name: 'full_name')"));
      expect(skill, contains('`old → new`'));
      expect(skill, isNot(contains('`<Name>Page`')));
      expect(
        render('make-readable', options(StateManagement.bloc)),
        contains('events in the past tense'),
      );
    });

    test('explain traces the stack and the backend the project has', () {
      final riverpod = render(
        'explain',
        options(StateManagement.riverpod, withDio: true, withRouter: true),
      );
      expect(riverpod, contains('`ref.watch` vs `ref.read`'));
      expect(riverpod, contains('→ Dio → the API'));
      expect(riverpod, contains('GoRouter'));
      expect(riverpod, contains("debugPrint('deleteOrder: id=\$id')"));
      final bloc = render('explain', options(StateManagement.bloc));
      expect(bloc, contains('`BlocConsumer`'));
      expect(bloc, isNot(contains('ref.watch')));
      expect(bloc, isNot(contains('GoRouter')));
      expect(bloc, isNot(contains('Dio')));
    });

    test('explain runs the app itself only with the Dart MCP server', () {
      expect(
        render('explain', options(StateManagement.riverpod, withDartMcp: true)),
        contains('run the app, hot reload it'),
      );
      expect(
        render('explain', options(StateManagement.riverpod)),
        contains('Ask the user to run it'),
      );
    });
  });

  group('Claude Code', () {
    test('its skill points at the .agents body', () {
      for (final skill in SkillsTemplates.all) {
        expect(
          SkillsTemplates.claudeSkill(skill),
          contains('Read `${skill.agentsPath}` and follow it.'),
        );
      }
    });

    test('settings allow the checks and deny what the rules forbid', () {
      final riverpod =
          jsonDecode(SkillsTemplates.claudeSettings(bloc: false))
              as Map<String, dynamic>;
      final permissions = riverpod['permissions'] as Map<String, dynamic>;
      expect(permissions['allow'], contains('Bash(fvm flutter test *)'));
      expect(permissions['allow'], isNot(contains('Bash(bloc lint *)')));
      expect(
        permissions['deny'],
        containsAll(['Read(./.env)', 'Edit(**/*.g.dart)']),
      );

      final bloc =
          jsonDecode(SkillsTemplates.claudeSettings(bloc: true))
              as Map<String, dynamic>;
      expect(
        (bloc['permissions'] as Map<String, dynamic>)['allow'],
        contains('Bash(bloc lint *)'),
      );
    });
  });

  test('Gemini CLI is pointed at AGENTS.md', () {
    final settings =
        jsonDecode(SkillsTemplates.geminiSettings()) as Map<String, dynamic>;
    expect(
      (settings['context'] as Map<String, dynamic>)['fileName'],
      contains('AGENTS.md'),
    );
  });

  test('Claude Code and Gemini CLI start the Dart MCP server through fvm', () {
    for (final source in [
      SkillsTemplates.mcpJson(),
      SkillsTemplates.geminiSettings(),
    ]) {
      final json = jsonDecode(source) as Map<String, dynamic>;
      final servers = json['mcpServers'] as Map<String, dynamic>;
      expect(servers['dart'], {
        'command': 'fvm',
        'args': ['dart', 'mcp-server'],
      });
    }
  });

  group('AGENTS.md', () {
    test('lists every skill when the project has them', () {
      final source = AgentsTemplates.agentsMd(
        projectName: 'demo',
        stateManagement: StateManagement.riverpod,
        withSkills: true,
      );
      expect(source, contains('## Skills'));
      for (final skill in SkillsTemplates.forProject(withApiClient: false)) {
        expect(source, contains('(${skill.agentsPath})'));
      }
      expect(source, contains('this file wins'));
      expect(source, contains('`mattpocock/skills`'));
    });

    test('lists the API skill only when the project has the API client', () {
      String agentsMd({required bool withApiClient}) =>
          AgentsTemplates.agentsMd(
            projectName: 'demo',
            stateManagement: StateManagement.riverpod,
            withSkills: true,
            withApiClient: withApiClient,
          );
      const apiSkill = '(.agents/skills/moarch-api/SKILL.md)';
      expect(agentsMd(withApiClient: false), isNot(contains(apiSkill)));
      final withClient = agentsMd(withApiClient: true);
      for (final skill in SkillsTemplates.all) {
        expect(withClient, contains('(${skill.agentsPath})'));
      }
    });

    test('the marker skill stays first', () {
      // `ScaffoldContext.hasAgentSkills` looks for the first skill: moving
      // another one there would make every existing project read as having
      // none, and its refreshed AGENTS.md would drop the table.
      expect(SkillsTemplates.all.first.slug, 'add-feature');
    });

    test('tells agents to run the app only with the Dart MCP server', () {
      final withMcp = AgentsTemplates.agentsMd(
        projectName: 'demo',
        stateManagement: StateManagement.riverpod,
        withSkills: true,
        withDartMcp: true,
      );
      expect(withMcp, contains('## Running the app'));
      expect(withMcp, contains('`fvm dart mcp-server`'));
      expect(withMcp, contains(', `.mcp.json`'));

      final without = AgentsTemplates.agentsMd(
        projectName: 'demo',
        stateManagement: StateManagement.riverpod,
        withSkills: true,
      );
      expect(without, isNot(contains('## Running the app')));
      expect(without, isNot(contains('.mcp.json')));
    });

    test('says nothing about skills a project does not have', () {
      final source = AgentsTemplates.agentsMd(
        projectName: 'demo',
        stateManagement: StateManagement.riverpod,
      );
      expect(source, isNot(contains('## Skills')));
      expect(source, isNot(contains('.agents/skills/')));
    });
  });

  group('catalog', () {
    test('the ai group holds the skills, the settings and the mod', () {
      final paths = ScaffoldCatalog.byGroup('ai').map((s) => s.path).toSet();
      for (final skill in SkillsTemplates.all) {
        expect(paths, contains(skill.agentsPath));
        expect(paths, contains(skill.claudePath));
      }
      expect(
        paths,
        containsAll([
          '.claude/settings.json',
          '.gemini/settings.json',
          '.mcp.json',
        ]),
      );
      expect(paths, hasLength(SkillsTemplates.all.length * 2 + 3));
      // The Claude Code mod was dropped in 10.1.0.
      expect(paths.where((path) => path.contains('moarch-mod')), isEmpty);
    });
  });
}
