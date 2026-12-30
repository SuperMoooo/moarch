import 'package:moarch/src/templates/misc/code_push_templates.dart';
import 'package:moarch/src/templates/misc/project_docs_templates.dart';
import 'package:moarch/src/templates/misc/screenshot_templates.dart';
import 'package:moarch/src/templates/misc/site_templates.dart';
import 'package:moarch/src/templates/misc/store_release_templates.dart';
import 'package:moarch/src/templates/misc/workflow_templates.dart';
import 'package:moarch/src/utils/state_management.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

const _plain = SiteOptions(projectName: 'shop_app');
const _full = SiteOptions(
  projectName: 'shop_app',
  withAccounts: true,
  withAnalytics: true,
  withMixpanel: true,
  withCrashlytics: true,
  withSentry: true,
  withPush: true,
  withLocation: true,
  withHealth: true,
);

DocsOptions _docs({bool all = false}) => DocsOptions(
  projectName: 'shop_app',
  stateManagement: StateManagement.riverpod,
  flavors: all ? const ['dev', 'prod'] : const [],
  withAuthFeature: all,
  withAppInfo: all,
  withLandingSite: all,
  withStoreScreenshots: all,
  withCodePush: all,
  withSentry: all,
  withMixpanel: all,
  withUpdateGate: all,
  withFirebase: all,
);

void main() {
  group('the site', () {
    test('the policy names what the project collects, and nothing else', () {
      final plain = SiteTemplates.privacy(_plain);
      for (final word in ['Mixpanel', 'Sentry', 'Firebase', 'location']) {
        expect(plain, isNot(contains(word)), reason: word);
      }

      final full = SiteTemplates.privacy(_full);
      for (final word in ['Mixpanel', 'Sentry', 'Google (Firebase)']) {
        expect(full, contains(word));
      }
      expect(full, contains('id="delete"'));
    });

    test('is marked as a draft, not legal advice', () {
      for (final page in [
        SiteTemplates.privacy(_full),
        SiteTemplates.terms(_full),
      ]) {
        expect(page, contains('not legal advice'));
      }
    });

    test('every page links the others with paths a project site keeps', () {
      for (final page in [
        SiteTemplates.landing(_plain),
        SiteTemplates.privacy(_plain),
        SiteTemplates.terms(_plain),
      ]) {
        expect(page, startsWith('<!DOCTYPE html>'));
        expect(page, contains('<title>'));
        expect(page, contains('href="privacy.html"'));
        expect(page, contains('href="terms.html"'));
        // GitHub Pages serves a project under /<repository>/.
        expect(page, isNot(contains('href="/')));
        expect('['.allMatches(page).length, ']'.allMatches(page).length);
      }
    });

    test('the workflow refuses to publish what is not filled in', () {
      final workflow = SiteTemplates.workflow();
      expect(() => loadYaml(workflow), returnsNormally);
      expect(workflow, contains(r"grep -rn '\[\[' site/"));
      expect(SiteTemplates.landing(_plain), contains('[['));
      expect(workflow, isNot(contains('schedule:')));
    });
  });

  group('the screenshots', () {
    test('the flow is YAML, with and without a sign-in', () {
      for (final withAuth in [false, true]) {
        final flow = ScreenshotTemplates.maestroFlow(withAuth: withAuth);
        final documents = loadYamlStream(flow);
        expect(documents, hasLength(2));
        expect((documents.first as Map)['appId'], r'${APP_ID}');
        expect(flow.contains('DEMO_EMAIL'), withAuth);
      }
    });

    test('the Fastfile has both ids and leaves Ruby its own syntax', () {
      final source = ScreenshotTemplates.fastfile(
        androidApplicationId: 'com.acme.shop',
        iosBundleId: 'com.acme.Shop',
      );
      expect(source, contains('ANDROID_APP_ID = "com.acme.shop"'));
      expect(source, contains('IOS_APP_ID = "com.acme.Shop"'));
      expect(source, contains('--test-output-dir=#{results}'));
      expect(source, contains('skip_binary_upload: true'));
      expect(source, contains('skip_upload_aab: true'));
    });
  });

  group('the Shorebird workflow', () {
    test('releases and patches with the same arguments', () {
      final source = WorkflowTemplates.shorebird(
        withSentry: true,
        withMixpanel: true,
        flavors: const ['dev', 'prod'],
      );
      expect(source, isNot(contains('{{args}}')));
      final jobs = (loadYaml(source) as Map)['jobs'] as Map;
      final steps = (jobs['shorebird-android'] as Map)['steps'] as List;
      String argsOf(String action) =>
          ((steps.firstWhere(
                        (step) => '${(step as Map)['uses']}'.contains(action),
                      )
                      as Map)['with']
                  as Map)['args']
              as String;
      expect(argsOf('shorebird-release'), argsOf('shorebird-patch'));
      expect(argsOf('shorebird-release'), contains('--flavor='));
      expect(argsOf('shorebird-release'), contains('SENTRY_DSN'));
    });

    test('needs no arguments without options', () {
      final source = WorkflowTemplates.shorebird();
      expect(() => loadYaml(source), returnsNormally);
      expect(source, isNot(contains('args:')));
      expect(source, isNot(contains('flavor:')));
      // Shorebird cannot patch what Dart obfuscation renamed differently.
      expect(source, isNot(contains('--obfuscate')));
    });
  });

  group('the guides', () {
    test('the store guide follows the options', () {
      final plain = StoreReleaseTemplates.doc(_docs());
      final full = StoreReleaseTemplates.doc(_docs(all: true));

      expect(plain, contains('12 testers'));
      expect(plain, isNot(contains('Publish site')));
      expect(plain, isNot(contains('Account deletion')));
      expect(full, contains('Publish site'));
      expect(full, contains('Account deletion'));
      expect(full, contains('app_info.dart'));
      expect(full, contains('docs/SCREENSHOTS.md'));
      expect(full, contains('docs/CODE_PUSH.md'));
      expect(full, contains('latest_version'));
      expect(full, contains(r'$99 a year'));
      expect(full, isNot(contains(r'\$')));
    });

    test('the code push commands carry the flavor and the defines', () {
      final full = CodePushTemplates.doc(_docs(all: true));
      expect(
        full,
        contains(
          'shorebird release ios --flavor prod '
          r'--dart-define=SENTRY_DSN=$SENTRY_DSN',
        ),
      );
      expect(
        CodePushTemplates.doc(_docs()),
        contains('shorebird release ios\n'),
      );
    });
  });
}
