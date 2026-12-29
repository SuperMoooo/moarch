import 'package:moarch/src/templates/misc/project_docs_templates.dart';
import 'package:moarch/src/templates/misc/readme_templates.dart';
import 'package:moarch/src/templates/misc/skills_templates.dart';
import 'package:moarch/src/utils/state_management.dart';
import 'package:test/test.dart';

void main() {
  for (final stack in StateManagement.values) {
    test('the update skill on ${stack.name} says what to do about a file '
        'moarch cannot read', () {
      final skill = SkillsTemplates.skill(
        SkillsTemplates.bySlug('update-scaffold')!,
        SkillOptions(stateManagement: stack),
      );

      expect(
        skill,
        allOf(
          contains('is not UTF-8 text'),
          contains('exits 1'),
          contains('writes nothing'),
          contains('plutil -convert xml1'),
        ),
      );
    });

    test('the generated README on ${stack.name} explains the message about a '
        'file that is not UTF-8 text', () {
      final readme = ReadmeTemplates.projectReadme(
        DocsOptions(projectName: 'acme_app', stateManagement: stack),
      );

      expect(readme, contains('is not UTF-8 text'));
    });
  }
}
