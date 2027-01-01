import 'package:moarch/src/templates/misc/docs_templates.dart';
import 'package:moarch/src/templates/misc/ios_templates.dart';
import 'package:moarch/src/templates/misc/site_templates.dart';
import 'package:moarch/src/templates/misc/workflow_templates.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

void main() {
  group('every workflow', () {
    final workflows = {
      'ci': WorkflowTemplates.unifiedWorkflow(),
      'csa': WorkflowTemplates.csaWorkflow(),
      'ios': WorkflowTemplates.buildIOS(withFirebase: true, withSentry: true),
      'android': WorkflowTemplates.buildAndroid(withSentry: true),
      'shorebird': WorkflowTemplates.shorebird(withSentry: true),
      'site': SiteTemplates.workflow(),
    };

    test('pins each action to one commit, with its version beside it', () {
      final uses = RegExp(r'uses: (.*)');
      final pinned = RegExp(r'^([\w./-]+)@([0-9a-f]{40}) # v\d+\.\d+\.\d+$');
      final commits = <String, String>{};
      for (final MapEntry(key: name, value: source) in workflows.entries) {
        for (final match in uses.allMatches(source)) {
          final pin = pinned.firstMatch(match[1]!);
          expect(pin, isNotNull, reason: '$name: ${match[1]}');
          final commit = commits.putIfAbsent(pin![1]!, () => pin[2]!);
          expect(pin[2], commit, reason: '$name: ${pin[1]}');
        }
      }
      expect(commits, isNotEmpty);
    });

    test('leaves no Git token on the runner', () {
      for (final MapEntry(key: name, value: source) in workflows.entries) {
        expect(
          'persist-credentials: false'.allMatches(source).length,
          'uses: actions/checkout@'.allMatches(source).length,
          reason: name,
        );
      }
    });

    test('is valid YAML', () {
      for (final MapEntry(key: name, value: source) in workflows.entries) {
        expect(loadYaml(source), isA<YamlMap>(), reason: name);
      }
    });
  });

  test('Dependabot proposes the next commit of each action', () {
    final config = loadYaml(WorkflowTemplates.dependabot()) as YamlMap;
    final update = (config['updates'] as YamlList).single as YamlMap;
    expect(update['package-ecosystem'], 'github-actions');
  });

  test('buildIOS registers Firebase files in Xcode when requested', () {
    final output = WorkflowTemplates.buildIOS(withFirebase: true);

    expect(output, contains('run: gem install xcodeproj'));
    expect(output, contains('run: ruby add_files_to_xcode.rb'));
    // The registration must happen before the compile step.
    expect(
      output.indexOf('ruby add_files_to_xcode.rb'),
      lessThan(output.indexOf('flutter build ios --config-only')),
    );
  });

  test('buildIOS signs with push entitlements when requested', () {
    final output = WorkflowTemplates.buildIOS(withPushEntitlements: true);

    expect(
      output,
      contains('CODE_SIGN_ENTITLEMENTS="Runner/Runner.entitlements" \\'),
    );
    // Inside the archive invocation, before the signing identity.
    expect(
      output.indexOf('CODE_SIGN_ENTITLEMENTS'),
      lessThan(output.indexOf(r'CODE_SIGN_IDENTITY="$IDENTITY"')),
    );
  });

  test('buildIOS omits Firebase and entitlements by default', () {
    final output = WorkflowTemplates.buildIOS();

    expect(output, isNot(contains('xcodeproj')));
    expect(output, isNot(contains('CODE_SIGN_ENTITLEMENTS')));
  });

  test('buildIOS compiles once, on the macOS runner', () {
    final output = WorkflowTemplates.buildIOS();

    // Configure only, then the archive is the one build.
    expect(output, contains('flutter build ios --config-only --release'));
    expect(output, isNot(contains('--no-codesign')));
    expect('xcodebuild -workspace'.allMatches(output), hasLength(1));
    // The secrets check runs on Linux, so a fork without them pays nothing.
    expect(
      output.indexOf('runs-on: ubuntu-latest'),
      lessThan(output.indexOf('runs-on: macos-latest')),
    );
    expect(output, contains('timeout-minutes: 45'));
  });

  test('buildIOS obfuscates and keeps the symbols of the build', () {
    final output = WorkflowTemplates.buildIOS();

    expect(output, contains('--obfuscate --split-debug-info='));
    expect(output, contains('name: Upload debug symbols'));
    // The build number is pubspec.yaml's, raised by `moarch release bump`.
    expect(output, isNot(contains('--build-number')));
  });

  test('buildIOS signs for the export method picked at dispatch', () {
    final output = WorkflowTemplates.buildIOS();

    expect(output, contains('options: [development, ad-hoc, app-store]'));
    expect(output, contains('EXPORT_METHOD=debugging'));
    expect(output, contains('EXPORT_METHOD=release-testing'));
    expect(output, contains('EXPORT_METHOD=app-store-connect'));
    expect(output, contains(r'<string>$EXPORT_METHOD</string>'));
  });

  test('buildIOS uploads to TestFlight only with app-store and a key', () {
    final output = WorkflowTemplates.buildIOS();

    expect(
      output,
      contains(
        "if: inputs.export_method == 'app-store' && "
        "needs.check-ios-secrets.outputs.has_app_store_key == 'true'",
      ),
    );
    expect(output, contains('xcrun altool --upload-app --type ios'));
    // The key is removed with the keychain, whatever happened.
    expect(output, contains('rm -rf ~/.appstoreconnect/private_keys'));
  });

  test('every workflow parses as YAML, in every variant', () {
    for (final output in [
      WorkflowTemplates.unifiedWorkflow(),
      WorkflowTemplates.csaWorkflow(),
      WorkflowTemplates.buildIOS(),
      WorkflowTemplates.buildIOS(
        withFirebase: true,
        withPushEntitlements: true,
        withSentry: true,
        flavors: const ['dev', 'prod'],
      ),
    ]) {
      expect(output, isNot(matches(RegExp(r'(?<!\$)\{\{'))));
      final doc = loadYaml(output) as YamlMap;
      expect(doc['jobs'], isA<YamlMap>());
    }
  });

  test('no workflow runs on a schedule', () {
    for (final output in [
      WorkflowTemplates.unifiedWorkflow(),
      WorkflowTemplates.csaWorkflow(),
      WorkflowTemplates.buildIOS(),
    ]) {
      expect(output, isNot(contains('schedule:')));
      expect(output, isNot(contains('cron:')));
    }
  });

  test('CI analyzes and checks formatting once, and cancels stale runs', () {
    final output = WorkflowTemplates.unifiedWorkflow();

    expect('flutter analyze'.allMatches(output), hasLength(1));
    expect(
      output,
      contains('dart format --output=none --set-exit-if-changed .'),
    );
    expect(output, isNot(contains('sast')));
    expect(output, contains('cancel-in-progress: true'));
  });

  test('CI runs every test outside test/integration as the gate', () {
    final output = WorkflowTemplates.unifiedWorkflow();

    expect(
      output,
      contains("find test -name '*_test.dart' -not -path 'test/integration/*'"),
    );
  });

  test('a scanner that fails to run fails CI, on a private repo too', () {
    final output = WorkflowTemplates.unifiedWorkflow();
    final jobs = (loadYaml(output) as YamlMap)['jobs'] as YamlMap;

    for (final job in ['secrets', 'dependencies']) {
      final steps = (jobs[job] as YamlMap)['steps'] as YamlList;
      final scan = (steps.last as YamlMap)['run'] as String;
      expect(scan, contains('docker run'));
      expect(scan, isNot(contains('|| true')));
    }
    expect(output, contains('--lockfile=/src/pubspec.lock'));
    // Needs a GitHub Advanced Security licence on a private repository.
    expect(output, isNot(contains('dependency-review-action')));
  });

  test('the secret scan lets the committed Firebase client config through', () {
    final output = WorkflowTemplates.unifiedWorkflow();

    expect(output, contains(r"'google-services\.json$'"));
    expect(output, contains(r"'firebase_options\w*\.dart$'"));
  });

  group('the Android build', () {
    test('signs, keeps the symbols and uploads to the internal track', () {
      final source = WorkflowTemplates.buildAndroid(
        packageNames: const {'': 'com.acme.shop'},
      );
      expect(() => loadYaml(source), returnsNormally);
      expect(
        source,
        isNot(contains(RegExp(r'(?<!\$)\{\{'))),
        reason: 'a placeholder is left',
      );
      expect(source, contains('packageName: com.acme.shop'));
      expect(source, contains('track: internal'));
      expect(source, contains('--obfuscate --split-debug-info='));
      expect(source, contains('if: always()'));
      expect(source, isNot(contains('schedule:')));
    });

    test('asks for the flavor and uploads under its id', () {
      final source = WorkflowTemplates.buildAndroid(
        packageNames: const {
          'dev': 'com.acme.shop.dev',
          'prod': 'com.acme.shop',
        },
        flavors: const ['dev', 'prod'],
        withSentry: true,
        withMixpanel: true,
      );
      final inputs =
          (((loadYaml(source) as Map)['on'] as Map)['workflow_dispatch']
                  as Map)['inputs']
              as Map;
      expect((inputs['flavor'] as Map)['options'], ['dev', 'prod']);
      expect((inputs['flavor'] as Map)['default'], 'prod');
      expect(source, contains('package=com.acme.shop.dev'));
      expect(source, contains(r'--flavor "$FLAVOR"'));
      expect(source, contains("format('BASE_URL_{0}', inputs.flavor)"));
      expect(source, contains('MIXPANEL_TOKEN'));
    });
  });

  test('every workflow asks for read access only', () {
    for (final output in [
      WorkflowTemplates.unifiedWorkflow(),
      WorkflowTemplates.csaWorkflow(),
      WorkflowTemplates.buildIOS(),
    ]) {
      final doc = loadYaml(output) as YamlMap;
      expect(doc['permissions'], {'contents': 'read'});
    }
  });

  test('buildIOS builds with the Sentry DSN and uploads the symbols', () {
    final output = WorkflowTemplates.buildIOS(withSentry: true);

    expect(output, contains(r'--dart-define=SENTRY_DSN="$SENTRY_DSN"'));
    expect(output, contains(r'SENTRY_DSN: ${{ secrets.SENTRY_DSN }}'));
    expect(output, contains('::warning::SENTRY_DSN is not set'));
    expect(output, contains('debug-files upload'));
    expect(
      output.indexOf('Upload to TestFlight'),
      lessThan(output.indexOf('Upload debug symbols to Sentry')),
    );
    expect(WorkflowTemplates.buildIOS(), isNot(contains('SENTRY')));
  });

  test('buildIOS builds the flavor picked at dispatch', () {
    final output = WorkflowTemplates.buildIOS(flavors: const ['dev', 'prod']);

    expect(output, contains('options: [dev, prod]'));
    expect(output, contains('default: prod'));
    expect(output, contains(r'--flavor "$FLAVOR"'));
    expect(output, contains(r'-scheme "$FLAVOR"'));
    expect(output, contains(r'-configuration "Release-$FLAVOR"'));

    final single = WorkflowTemplates.buildIOS();
    expect(single, contains('-scheme Runner'));
    expect(single, isNot(contains('FLAVOR')));
  });

  test('the secrets guide lists the Sentry secrets only with Sentry', () {
    final withSentry = DocsTemplates.stepsForWorkflow(withSentry: true);

    for (final secret in ['SENTRY_DSN', 'SENTRY_AUTH_TOKEN', 'SENTRY_ORG']) {
      expect(withSentry, contains('| `$secret` |'));
    }
    expect(DocsTemplates.stepsForWorkflow(), isNot(contains('SENTRY')));
    expect(withSentry, isNot(contains('{{')));
    expect(DocsTemplates.stepsForWorkflow(), isNot(contains('{{')));
  });

  test('the security checklist ticks only what the workflows do', () {
    final checklist = DocsTemplates.securityChecklist();

    expect(checklist, contains('OSV-Scanner'));
    expect(checklist, isNot(contains('dependency-review')));
    expect(checklist, isNot(contains('weekly')));
  });

  test('entitlements templates declare the APNs environment', () {
    expect(
      IosTemplates.runnerEntitlements(),
      contains('<key>aps-environment</key>'),
    );
    expect(IosTemplates.runnerEntitlements(), contains('</plist>'));
    expect(
      IosTemplates.runnerProfileEntitlements(),
      contains('<key>aps-environment</key>'),
    );
  });

  test('xcode ruby script targets the Runner project and plist', () {
    final script = IosTemplates.addFilesToXcodeScript();

    expect(script, contains("project_path = 'ios/Runner.xcodeproj'"));
    expect(script, contains("files_to_add = ['GoogleService-Info.plist']"));
    expect(script, contains('project.save'));
  });
}
