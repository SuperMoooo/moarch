import 'package:moarch/src/templates/misc/agents_templates.dart';
import 'package:moarch/src/templates/misc/project_docs_templates.dart';
import 'package:moarch/src/templates/misc/skills_templates.dart';
import 'package:moarch/src/utils/state_management.dart';
import 'package:test/test.dart';

/// `moarch api generate --from` takes only a file, so no document moarch
/// writes into a project may tell a developer or an agent to pass it an
/// address: following that advice would only earn the refusal.
void main() {
  /// Advice that passes `--from` an address, or says it takes one.
  final addressAdvice = RegExp(
    r'--from\s+(<url|https?://|<backend)|url-or-path',
    caseSensitive: false,
  );

  final generatedDocs = <String, String>{
    'AGENTS.md': AgentsTemplates.agentsMd(
      projectName: 'demo',
      stateManagement: StateManagement.riverpod,
      withDio: true,
      withApiClient: true,
      withSkills: true,
    ),
    'the networking guide': ProjectDocsTemplates.networking(
      const DocsOptions(
        projectName: 'demo',
        stateManagement: StateManagement.riverpod,
        withDio: true,
        withApiClient: true,
      ),
    ),
    'the moarch-api skill': SkillsTemplates.skill(
      SkillsTemplates.bySlug('api')!,
      const SkillOptions(
        stateManagement: StateManagement.riverpod,
        withDio: true,
        withApiClient: true,
      ),
    ),
  };

  for (final MapEntry(key: name, value: body) in generatedDocs.entries) {
    test('$name gives --from a file, never an address', () {
      expect(body, contains('moarch api generate'));
      expect(body, matches(RegExp(r'--from (<path>|openapi\.json)')));
      expect(body, isNot(matches(addressAdvice)));
    });
  }
}
