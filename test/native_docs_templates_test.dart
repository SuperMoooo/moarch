import 'package:moarch/src/templates/misc/project_docs_templates.dart';
import 'package:moarch/src/templates/misc/skills_templates.dart';
import 'package:moarch/src/utils/state_management.dart';
import 'package:test/test.dart';

void main() {
  for (final stack in StateManagement.values) {
    final guide = ProjectDocsTemplates.all
        .singleWhere((doc) => doc.slug == 'native-doc')
        .render!(DocsOptions(projectName: 'demo', stateManagement: stack));

    test('every project gets the native guide: ${stack.name}', () {
      for (final section in ['## Pigeon', '## JNIgen', '## FFIgen']) {
        expect(guide, contains(section));
      }
    });

    test('no binding is named like build_runner output: ${stack.name}', () {
      final outputs = RegExp(
        r"'[^'\n]*lib/core/services/[^'\n]*'",
      ).allMatches(guide).map((match) => match[0]!);
      expect(outputs, hasLength(3));
      expect(outputs.where((path) => path.contains('.g.dart')), isEmpty);
    });
  }

  test('the skill sends the agent to the guide', () {
    final skill = SkillsTemplates.skill(
      SkillsTemplates.bySlug('native-code')!,
      const SkillOptions(stateManagement: StateManagement.riverpod),
    );
    expect(skill, contains('docs/NATIVE.md'));
    expect(skill, contains('lib/config/di/core_module.dart'));
  });
}
