import 'package:moarch/src/templates/core/sync_templates.dart';
import 'package:moarch/src/templates/misc/deep_links_templates.dart';
import 'package:moarch/src/templates/misc/docs_templates.dart';
import 'package:moarch/src/templates/misc/offline_docs_templates.dart';
import 'package:moarch/src/templates/misc/project_docs_templates.dart';
import 'package:moarch/src/templates/misc/readme_templates.dart';
import 'package:moarch/src/utils/state_management.dart';
import 'package:moarch/src/utils/widget_catalog.dart';
import 'package:test/test.dart';

const _mostWords = 200;

void main() {
  for (final stack in StateManagement.values) {
    test('the README and every guide on ${stack.name} open with a short, plain '
        'version', () {
      final options = DocsOptions(
        projectName: 'acme_app',
        stateManagement: stack,
        withDio: true,
        withRouter: true,
        withAuthFeature: true,
        withNotifications: true,
        withFirebaseNotifications: true,
        withWorkflows: true,
        withLocalCache: true,
      );
      final guides = {
        'README.md': ReadmeTemplates.projectReadme(options),
        for (final doc in ProjectDocsTemplates.written)
          doc.file: doc.render!(options),
        'UI_KIT.md': WidgetCatalog.markdown(),
        'CHECKLIST_BEFORE_DEPLOYMENT.md': DocsTemplates.prodChecklist(),
        'SECURITY_BEFORE_DEPLOYMENT.md': DocsTemplates.securityChecklist(),
        'GENERATE_JKS_FILE.md': DocsTemplates.generateJKS(),
        'STEPS_FOR_WORKFLOW.md': DocsTemplates.stepsForWorkflow(),
        'FIREBASE_SETUP.md': DocsTemplates.firebaseSetup(withAuth: true),
        'DEEP_LINKS.md': DeepLinksTemplates.doc(),
        'SYNC_SETUP.md': SyncTemplates.setupDoc(),
        'OFFLINE_FIRST.md': OfflineDocsTemplates.doc(withSync: true),
      };

      guides.forEach((file, source) {
        final sections = source.split(RegExp('^## ', multiLine: true));
        expect(sections[1], startsWith('In short\n'), reason: file);
        final inShort = sections[1].split('\n---\n').first;
        final words = inShort.trim().split(RegExp(r'\s+')).length;
        expect(words, lessThanOrEqualTo(_mostWords), reason: file);
      });
    });
  }
}
