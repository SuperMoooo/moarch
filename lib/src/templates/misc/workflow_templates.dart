import '../../utils/state_management.dart';
import '../config/flavor_templates.dart';

/// Generates CI and security workflow templates.
class WorkflowTemplates {
  WorkflowTemplates._();

  /// Returns the unified workflow template, combining every job in order.
  ///
  /// [stateManagement] adds the `bloc lint` step to the analyze job: the bloc
  /// rules live in `analysis_options.yaml` but are read by the bloc analysis
  /// server, not by `dart analyze`, so CI has to run that tool too or the
  /// rules only ever fire in the editor.
  ///
  /// [withApiClient] checks that `lib/core/api/` is what the API spec
  /// generates: it fails when someone edited the client by hand, or changed
  /// the spec without running `moarch api generate`.
  static String unifiedWorkflow({
    StateManagement stateManagement = StateManagement.riverpod,
    bool withApiClient = false,
  }) {
    final apiClientCheck = withApiClient
        ? '''

            - name: API client matches the API spec
              run: dart run swagger_parser --check
'''
        : '';
    final blocLint = stateManagement.isBloc
        ? '''

            # `flutter analyze` does not read the bloc rules in analysis_options.yaml.
            - name: Bloc lint
              run: |
                  dart pub global activate bloc_tools
                  dart pub global run bloc_tools:bloc lint .
'''
        : '';

    return _unifiedWorkflow
        .replaceFirst(_blocLintAnchor, blocLint)
        .replaceFirst(_apiClientAnchor, apiClientCheck);
  }

  /// Where [unifiedWorkflow] splices the API client check in — after the
  /// codegen step, before formatting and analysis.
  static const String _apiClientAnchor = '{{api_client_check}}';

  /// Where [unifiedWorkflow] splices the bloc lint step in — right after the
  /// analyze step, so a lint failure stops the run before the tests.
  static const String _blocLintAnchor = '{{bloc_lint}}';

  static const String _unifiedWorkflow = r'''
# Needs the BASE_URL secret: your API base URL.

name: CI

on:
    push:
        branches: [main, develop]
    pull_request:
        branches: [main]
    workflow_dispatch: {}

permissions:
    contents: read

concurrency:
    group: ci-${{ github.ref }}
    cancel-in-progress: true

jobs:
    unit:
        runs-on: ubuntu-latest
        timeout-minutes: 20

        steps:
            - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
              with:
                  persist-credentials: false

            - uses: subosito/flutter-action@65e5822761c45b7f5db6a348c78e39e77e3ff2dc # v2.24.0
              with:
                  flutter-version-file: .fvmrc
                  cache: true

            - name: Install dependencies
              run: flutter pub get
            
            - name: Create .env & generate env code
              run: |
                  cat <<EOF > .env
                  BASE_URL=${{ secrets.BASE_URL }}
                  EOF
                  dart run build_runner build
{{api_client_check}}
            - name: Check formatting
              run: dart format --output=none --set-exit-if-changed .

            - name: Analyze
              run: flutter analyze
{{bloc_lint}}
            # Everything but test/integration, which the next job runs against the API.
            - name: Unit and widget tests
              run: |
                  TESTS=$(find test -name '*_test.dart' -not -path 'test/integration/*' 2>/dev/null || true)
                  if [ -n "$TESTS" ]; then
                    echo "$TESTS" | xargs flutter test
                  else
                    echo "No unit or widget tests found — skipping."
                  fi

    integration:
        runs-on: ubuntu-latest
        timeout-minutes: 20
        needs: unit

        steps:
            - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
              with:
                  persist-credentials: false

            - uses: subosito/flutter-action@65e5822761c45b7f5db6a348c78e39e77e3ff2dc # v2.24.0
              with:
                  flutter-version-file: .fvmrc
                  cache: true

            - name: Install dependencies
              run: flutter pub get

            - name: Create .env & generate env code
              run: |
                  cat <<EOF > .env
                  BASE_URL=${{ secrets.BASE_URL }}
                  EOF
                  dart run build_runner build

            - name: Integration tests
              run: |
                  if [ -d test/integration ] && [ -n "$(find test/integration -name '*_test.dart')" ]; then
                    flutter test test/integration/
                  else
                    echo "No tests found in test/integration/ — skipping."
                  fi
              continue-on-error: true

    secrets:
        runs-on: ubuntu-latest
        timeout-minutes: 10

        steps:
            - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
              with:
                  persist-credentials: false
                  fetch-depth: 0

            # Reads the whole history. A finding that is not a secret goes in .gitleaksignore.
            - name: Secret scan (gitleaks)
              env:
                  # Firebase's client config identifies the app and is committed on purpose.
                  GITLEAKS_CONFIG_TOML: |
                      [extend]
                      useDefault = true
                      [[allowlists]]
                      description = "Firebase client config"
                      paths = ['google-services\.json$', 'GoogleService-Info\.plist$', 'firebase_options\w*\.dart$']
              run: |
                  docker run --rm -e GITLEAKS_CONFIG_TOML -v "$PWD:/repo" \
                    ghcr.io/gitleaks/gitleaks:v8.30.1 git --no-banner --redact --verbose /repo

    dependencies:
        runs-on: ubuntu-latest
        timeout-minutes: 10

        steps:
            - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
              with:
                  persist-credentials: false

            # Ignore a CVE that has no fix yet in osv-scanner.toml, with a reason and an ignoreUntil date.
            - name: Known vulnerabilities (OSV-Scanner)
              run: |
                  docker run --rm -v "$PWD:/src" \
                    ghcr.io/google/osv-scanner:v2.8.1 scan source --lockfile=/src/pubspec.lock

''';

  /// BUILD IOS WORKFLOW
  ///
  /// [withFirebase] adds a step that links GoogleService-Info.plist into the
  /// Xcode project via add_files_to_xcode.rb.
  /// [withPushEntitlements] signs the archive with Runner.entitlements so
  /// the APNs (push) capability is embedded in the IPA.
  ///
  /// [withSentry] passes the DSN to the build and uploads its symbols: the
  /// app reads the DSN at build time, so a build without it reports nothing.
  /// [withMixpanel] passes the Mixpanel token the same way.
  /// [flavors] adds the choice of flavor and builds that flavor's scheme,
  /// with that flavor's secrets.
  ///
  /// The app is compiled once: `flutter build ios --config-only` writes the
  /// Xcode configuration (build number, obfuscation) and installs the pods,
  /// and `xcodebuild archive` does the only build. A macOS runner costs ten
  /// times a Linux one, so a second compile is the expensive part to avoid.
  static String buildIOS({
    bool withFirebase = false,
    bool withPushEntitlements = false,
    bool withSentry = false,
    bool withMixpanel = false,
    List<String> flavors = const [],
  }) {
    final hasFlavors = flavors.isNotEmpty;
    final sentryCheck = withSentry ? _sentryCheck : '';
    final buildEnv = [
      if (withSentry) r'SENTRY_DSN: ${{ secrets.SENTRY_DSN }}',
      if (withMixpanel) r'MIXPANEL_TOKEN: ${{ secrets.MIXPANEL_TOKEN }}',
      if (hasFlavors) _flavorEnv,
    ];
    final buildEnvBlock = buildEnv.isEmpty
        ? ''
        : '              env:\n${buildEnv.map((line) => '                  $line\n').join()}';
    final buildFlags = [
      if (hasFlavors) r'--flavor "$FLAVOR"',
      if (withSentry) r'--dart-define=SENTRY_DSN="$SENTRY_DSN"',
      if (withMixpanel) r'--dart-define=MIXPANEL_TOKEN="$MIXPANEL_TOKEN"',
    ].map((flag) => '                    $flag \\\n').join();
    final firebaseStep = withFirebase
        ? '''${hasFlavors ? _flavorFirebaseStep : ''}            - name: Install xcodeproj gem
              run: gem install xcodeproj -v 1.29.1

            - name: Register files in Xcode
              run: ruby add_files_to_xcode.rb

'''
        : '';

    final entitlementsArg = withPushEntitlements
        ? '\n                    CODE_SIGN_ENTITLEMENTS="Runner/Runner.entitlements" \\'
        : '';

    const head = r'''
# Builds a signed IPA on demand; docs/STEPS_FOR_WORKFLOW.md lists and produces its secrets.

name: Build IOS IPA

on:
    workflow_dispatch:
        inputs:
            export_method:
                description: development (your devices), ad-hoc (registered testers) or app-store (TestFlight)
                type: choice
                options: [development, ad-hoc, app-store]
                default: development
{{flavor_input}}
permissions:
    contents: read

concurrency:
    group: build-ipa-${{ github.ref }}
    cancel-in-progress: true

jobs:
    check-ios-secrets:
        runs-on: ubuntu-latest
        outputs:
            has_secrets: ${{ steps.check.outputs.has_secrets }}
            has_app_store_key: ${{ steps.check.outputs.has_app_store_key }}
{{sentry_output}}        steps:
            - name: Check required secrets
              id: check
              run: |
                  if [ -n "${{ secrets.IOS_P12_BASE64 }}" ] && \
                     [ -n "${{ secrets.IOS_P12_PASSWORD }}" ] && \
                     [ -n "${{ secrets.IOS_PROVISIONING_PROFILE_BASE64 }}" ] && \
                     [ -n "${{ secrets.IOS_TEAM_ID }}" ]; then
                    echo "has_secrets=true" >> "$GITHUB_OUTPUT"
                  else
                    echo "has_secrets=false" >> "$GITHUB_OUTPUT"
                    echo "⚠️ iOS signing secrets not fully configured — iOS build will be skipped."
                  fi
                  if [ -n "${{ secrets.APP_STORE_CONNECT_KEY_ID }}" ] && \
                     [ -n "${{ secrets.APP_STORE_CONNECT_ISSUER_ID }}" ] && \
                     [ -n "${{ secrets.APP_STORE_CONNECT_KEY_BASE64 }}" ]; then
                    echo "has_app_store_key=true" >> "$GITHUB_OUTPUT"
                  else
                    echo "has_app_store_key=false" >> "$GITHUB_OUTPUT"
                  fi
{{sentry_check}}
    build-ios:
        runs-on: macos-latest
        timeout-minutes: 45
        needs: [check-ios-secrets]
        if: needs.check-ios-secrets.outputs.has_secrets == 'true'
        steps:
            - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
              with:
                  persist-credentials: false
            # App Store Connect requires Xcode 26 (since April 28, 2026), which the runner's default may not be.
            - uses: maxim-lobanov/setup-xcode@ed7a3b1fda3918c0306d1b724322adc0b8cc0a90 # v1.7.0
              with:
                  xcode-version: latest-stable
            - uses: subosito/flutter-action@65e5822761c45b7f5db6a348c78e39e77e3ff2dc # v2.24.0
              with:
                  flutter-version-file: .fvmrc
                  cache: true
            - name: Install dependencies
              run: flutter pub get

            - name: Create .env & generate env code
              run: |
                  cat <<EOF > .env
                  BASE_URL={{base_url}}
                  EOF
                  dart run build_runner build

            - name: Import signing certificate
              env:
                  P12_BASE64: ${{ secrets.IOS_P12_BASE64 }}
                  P12_PASSWORD: ${{ secrets.IOS_P12_PASSWORD }}
                  KEYCHAIN_PASSWORD: ${{ secrets.IOS_P12_PASSWORD }}
              run: |
                  echo "$P12_BASE64" | base64 --decode > certificate.p12
                  security create-keychain -p "$KEYCHAIN_PASSWORD" build.keychain
                  security default-keychain -s build.keychain
                  security unlock-keychain -p "$KEYCHAIN_PASSWORD" build.keychain
                  security set-keychain-settings -t 3600 -u build.keychain
                  security list-keychains -d user -s build.keychain login.keychain
                  security import certificate.p12 -k build.keychain -P "$P12_PASSWORD" -T /usr/bin/codesign -T /usr/bin/security
                  security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$KEYCHAIN_PASSWORD" build.keychain

            - name: Install provisioning profile
              env:
                  PROFILE_BASE64: {{profile}}
              run: |
                  mkdir -p ~/Library/MobileDevice/Provisioning\ Profiles
                  echo "$PROFILE_BASE64" | base64 --decode > ~/Library/MobileDevice/Provisioning\ Profiles/profile.mobileprovision

            - name: Extract provisioning profile info
              id: profile_info
              run: |
                  PROFILE_PATH="$HOME/Library/MobileDevice/Provisioning Profiles/profile.mobileprovision"
                  PROFILE_NAME=$(security cms -D -i "$PROFILE_PATH" | plutil -extract Name xml1 -o - - | sed -n 's/.*<string>\(.*\)<\/string>.*/\1/p')
                  BUNDLE_ID=$(security cms -D -i "$PROFILE_PATH" | plutil -extract Entitlements.application-identifier xml1 -o - - | sed -n 's/.*<string>[A-Z0-9]*\.\(.*\)<\/string>.*/\1/p')
                  echo "profile_name=$PROFILE_NAME" >> "$GITHUB_OUTPUT"
                  echo "bundle_id=$BUNDLE_ID" >> "$GITHUB_OUTPUT"
                  echo "Profile name: $PROFILE_NAME"
                  echo "Bundle ID: $BUNDLE_ID"

''';

    const mid = r'''            - name: Configure the Xcode project
{{build_env}}              run: |
                  flutter build ios --config-only --release \
{{build_flags}}                    --obfuscate --split-debug-info=${{ github.workspace }}/build/debug-info/ios

            - name: Archive and export IPA
              env:
                  TEAM_ID: ${{ secrets.IOS_TEAM_ID }}
                  PROFILE_NAME: ${{ steps.profile_info.outputs.profile_name }}
                  BUNDLE_ID: ${{ steps.profile_info.outputs.bundle_id }}
                  METHOD: ${{ inputs.export_method }}
{{flavor_env}}              run: |
                  case "$METHOD" in
                    development) IDENTITY="Apple Development";  EXPORT_METHOD=debugging ;;
                    ad-hoc)      IDENTITY="Apple Distribution"; EXPORT_METHOD=release-testing ;;
                    *)           IDENTITY="Apple Distribution"; EXPORT_METHOD=app-store-connect ;;
                  esac

                  cd ios
                  xcodebuild -workspace Runner.xcworkspace \
                    -scheme {{scheme}} \
                    -sdk iphoneos \
                    -configuration {{configuration}} \
                    -archivePath build/Runner.xcarchive \
                    archive \
                    CODE_SIGN_STYLE=Manual \
                    DEVELOPMENT_TEAM="$TEAM_ID" \
                    PROVISIONING_PROFILE_SPECIFIER="$PROFILE_NAME" \''';

    const tail = r'''                    CODE_SIGN_IDENTITY="$IDENTITY"

                  cat > ExportOptions.plist << EOF
                  <?xml version="1.0" encoding="UTF-8"?>
                  <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
                  <plist version="1.0">
                  <dict>
                      <key>method</key>
                      <string>$EXPORT_METHOD</string>
                      <key>teamID</key>
                      <string>$TEAM_ID</string>
                      <key>signingStyle</key>
                      <string>manual</string>
                      <key>provisioningProfiles</key>
                      <dict>
                          <key>$BUNDLE_ID</key>
                          <string>$PROFILE_NAME</string>
                      </dict>
                  </dict>
                  </plist>
                  EOF

                  xcodebuild -exportArchive \
                    -archivePath build/Runner.xcarchive \
                    -exportPath build/ipa \
                    -exportOptionsPlist ExportOptions.plist

            - name: Upload IPA artifact
              uses: actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9 # v7.0.2
              with:
                  name: release-ipa-{{artifact_flavor}}${{ inputs.export_method }}-${{ github.run_number }}
                  path: ios/build/ipa/*.ipa
                  retention-days: 30

            # Without this build's symbols its crash traces stay unreadable, and they cannot be made later.
            - name: Upload debug symbols
              uses: actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9 # v7.0.2
              with:
                  name: debug-info-ios-${{ github.run_number }}
                  path: build/debug-info/ios/
                  retention-days: 90

            - name: Upload to TestFlight
              if: inputs.export_method == 'app-store' && needs.check-ios-secrets.outputs.has_app_store_key == 'true'
              env:
                  KEY_ID: ${{ secrets.APP_STORE_CONNECT_KEY_ID }}
                  ISSUER_ID: ${{ secrets.APP_STORE_CONNECT_ISSUER_ID }}
                  KEY_BASE64: ${{ secrets.APP_STORE_CONNECT_KEY_BASE64 }}
              run: |
                  mkdir -p ~/.appstoreconnect/private_keys
                  echo "$KEY_BASE64" | base64 --decode > ~/.appstoreconnect/private_keys/AuthKey_$KEY_ID.p8
                  IPA=$(ls ios/build/ipa/*.ipa | head -n 1)
                  xcrun altool --upload-app --type ios --file "$IPA" \
                    --apiKey "$KEY_ID" --apiIssuer "$ISSUER_ID"
                  VERSION=$(grep '^version:' pubspec.yaml | awk '{print $2}')
                  echo "Uploaded $VERSION — it shows in TestFlight once Apple has processed it." >> $GITHUB_STEP_SUMMARY

{{sentry_upload}}            - name: Cleanup keychain
              if: always()
              run: |
                  rm -f certificate.p12
                  rm -rf ~/.appstoreconnect/private_keys
                  security delete-keychain build.keychain || true
''';

    // Dart eats the newline right after an opening ''', so tail supplies its
    // own indentation and the \n before it lives here instead.
    return '$head$firebaseStep$mid$entitlementsArg\n$tail'
        .replaceFirst('{{flavor_input}}', _flavorInput(flavors))
        .replaceFirst('{{sentry_output}}', withSentry ? _sentryOutput : '')
        .replaceFirst('{{sentry_check}}', sentryCheck)
        .replaceFirst('{{base_url}}', _secret('BASE_URL', hasFlavors))
        .replaceFirst(
          '{{profile}}',
          _secret('IOS_PROVISIONING_PROFILE_BASE64', hasFlavors),
        )
        .replaceFirst('{{build_env}}', buildEnvBlock)
        .replaceFirst('{{build_flags}}', buildFlags)
        .replaceFirst(
          '{{flavor_env}}',
          hasFlavors ? '                  $_flavorEnv\n' : '',
        )
        .replaceFirst('{{scheme}}', hasFlavors ? r'"$FLAVOR"' : 'Runner')
        .replaceFirst(
          '{{configuration}}',
          hasFlavors ? r'"Release-$FLAVOR"' : 'Release',
        )
        .replaceFirst(
          '{{artifact_flavor}}',
          hasFlavors ? r'${{ inputs.flavor }}-' : '',
        )
        .replaceFirst('{{sentry_upload}}', withSentry ? _sentryUpload : '');
  }

  /// BUILD ANDROID WORKFLOW
  ///
  /// Builds the signed app bundle and uploads it to Google Play's internal
  /// track. [packageNames] maps each flavor to its application id, under the
  /// empty string when there are no [flavors]: Play's API asks for the id.
  static String buildAndroid({
    Map<String, String> packageNames = const {'': 'com.example.app'},
    bool withSentry = false,
    bool withMixpanel = false,
    List<String> flavors = const [],
  }) {
    final hasFlavors = flavors.isNotEmpty;
    final buildEnv = [
      if (withSentry) r'SENTRY_DSN: ${{ secrets.SENTRY_DSN }}',
      if (withMixpanel) r'MIXPANEL_TOKEN: ${{ secrets.MIXPANEL_TOKEN }}',
      if (hasFlavors) _flavorEnv,
    ].map((line) => '                  $line\n').join();
    final buildFlags = [
      if (hasFlavors) r'--flavor "$FLAVOR"',
      if (withSentry) r'--dart-define=SENTRY_DSN="$SENTRY_DSN"',
      if (withMixpanel) r'--dart-define=MIXPANEL_TOKEN="$MIXPANEL_TOKEN"',
    ].map((flag) => '                    $flag \\\n').join();
    final packageStep = hasFlavors
        ? '''
            - name: Application id of the flavor
              id: app
              env:
                  $_flavorEnv
              run: |
                  case "\$FLAVOR" in
${[for (final flavor in flavors) '                    $flavor) echo "package=${packageNames[flavor]}" >> "\$GITHUB_OUTPUT" ;;'].join('\n')}
                  esac

'''
        : '';

    return _buildAndroid
        .replaceFirst('{{prepare}}', _androidPrepare)
        .replaceFirst('{{flavor_input}}', _flavorInput(flavors))
        .replaceFirst('{{sentry_output}}', withSentry ? _sentryOutput : '')
        .replaceFirst('{{sentry_check}}', withSentry ? _sentryCheck : '')
        .replaceFirst('{{base_url}}', _secret('BASE_URL', hasFlavors))
        .replaceFirst(
          '{{build_env}}',
          buildEnv.isEmpty ? '' : '              env:\n$buildEnv',
        )
        .replaceFirst('{{build_flags}}', buildFlags)
        .replaceAll(
          '{{artifact_flavor}}',
          hasFlavors ? r'${{ inputs.flavor }}-' : '',
        )
        .replaceFirst('{{package_step}}', packageStep)
        .replaceFirst(
          '{{package}}',
          hasFlavors
              ? r'${{ steps.app.outputs.package }}'
              : packageNames[''] ?? 'com.example.app',
        )
        .replaceFirst(
          '{{sentry_upload}}',
          withSentry ? _sentryUploadAndroid : '',
        );
  }

  static const String _buildAndroid = r'''
# Builds a signed app bundle on demand and sends it to Google Play's internal track; docs/STEPS_FOR_WORKFLOW.md lists its secrets.

name: Build Android App Bundle

on:
    workflow_dispatch:
        inputs:
            release_status:
                description: completed (testers get it now) or draft (publish it by hand; the only one Play takes before the app's first release)
                type: choice
                options: [completed, draft]
                default: completed
{{flavor_input}}
permissions:
    contents: read

concurrency:
    group: build-aab-${{ github.ref }}
    cancel-in-progress: true

jobs:
    check-android-secrets:
        runs-on: ubuntu-latest
        outputs:
            has_secrets: ${{ steps.check.outputs.has_secrets }}
            has_play_account: ${{ steps.check.outputs.has_play_account }}
{{sentry_output}}        steps:
            - name: Check required secrets
              id: check
              run: |
                  if [ -n "${{ secrets.ANDROID_KEYSTORE_BASE64 }}" ] && \
                     [ -n "${{ secrets.ANDROID_KEYSTORE_PASSWORD }}" ] && \
                     [ -n "${{ secrets.ANDROID_KEY_PASSWORD }}" ] && \
                     [ -n "${{ secrets.ANDROID_KEY_ALIAS }}" ]; then
                    echo "has_secrets=true" >> "$GITHUB_OUTPUT"
                  else
                    echo "has_secrets=false" >> "$GITHUB_OUTPUT"
                    echo "::warning::Android signing secrets not fully configured — the build is skipped."
                  fi
                  if [ "${{ secrets.PLAY_SERVICE_ACCOUNT_JSON != '' }}" = "true" ]; then
                    echo "has_play_account=true" >> "$GITHUB_OUTPUT"
                  else
                    echo "has_play_account=false" >> "$GITHUB_OUTPUT"
                    echo "::warning::PLAY_SERVICE_ACCOUNT_JSON is not set — the bundle is kept as an artifact, not uploaded to Google Play."
                  fi
{{sentry_check}}
    build-android:
        runs-on: ubuntu-latest
        timeout-minutes: 45
        needs: [check-android-secrets]
        if: needs.check-android-secrets.outputs.has_secrets == 'true'
        steps:
{{prepare}}            - name: Build the app bundle
{{build_env}}              run: |
                  flutter build appbundle --release \
{{build_flags}}                    --obfuscate --split-debug-info=build/debug-info/android

            - name: Upload the app bundle artifact
              uses: actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9 # v7.0.2
              with:
                  name: release-aab-{{artifact_flavor}}${{ github.run_number }}
                  path: build/app/outputs/bundle/**/*.aab
                  if-no-files-found: error
                  retention-days: 30

            # Without this build's symbols its crash traces stay unreadable, and they cannot be made later.
            - name: Upload debug symbols
              uses: actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9 # v7.0.2
              with:
                  name: debug-info-android-{{artifact_flavor}}${{ github.run_number }}
                  path: build/debug-info/android/
                  retention-days: 90
{{package_step}}
            - name: Upload to Google Play (internal track)
              if: needs.check-android-secrets.outputs.has_play_account == 'true'
              uses: r0adkll/upload-google-play@e738b9dd8f2476ea806d921b64aacd24f34515a5 # v1.1.5
              with:
                  serviceAccountJsonPlainText: ${{ secrets.PLAY_SERVICE_ACCOUNT_JSON }}
                  packageName: {{package}}
                  releaseFiles: build/app/outputs/bundle/**/*.aab
                  track: internal
                  status: ${{ inputs.release_status }}

{{sentry_upload}}            - name: Remove the signing files
              if: always()
              run: rm -f android/app/upload-keystore.jks android/key.properties
''';

  /// From the checkout to the signing files: what every Android build needs.
  static const String _androidPrepare = r'''
            - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
              with:
                  persist-credentials: false

            - uses: actions/setup-java@d1374f8ac74474200d16ef8ecee22c7ae7a51880 # v6.3.0
              with:
                  distribution: temurin
                  java-version: '17'
                  cache: gradle

            - uses: subosito/flutter-action@65e5822761c45b7f5db6a348c78e39e77e3ff2dc # v2.24.0
              with:
                  flutter-version-file: .fvmrc
                  cache: true

            - name: Install dependencies
              run: flutter pub get

            - name: Create .env & generate env code
              run: |
                  cat <<EOF > .env
                  BASE_URL={{base_url}}
                  EOF
                  dart run build_runner build

            # Without the signing config Gradle signs with the debug key, which Play refuses only after the upload.
            - name: Check Gradle reads key.properties
              run: |
                  if ! grep -q "key.properties" android/app/build.gradle*; then
                    echo "::error::android/app/build.gradle.kts has no release signing config — see docs/GENERATE_JKS_FILE.md."
                    exit 1
                  fi

            - name: Write the signing files
              env:
                  KEYSTORE_BASE64: ${{ secrets.ANDROID_KEYSTORE_BASE64 }}
                  KEYSTORE_PASSWORD: ${{ secrets.ANDROID_KEYSTORE_PASSWORD }}
                  KEY_PASSWORD: ${{ secrets.ANDROID_KEY_PASSWORD }}
                  KEY_ALIAS: ${{ secrets.ANDROID_KEY_ALIAS }}
              run: |
                  echo "$KEYSTORE_BASE64" | base64 --decode > android/app/upload-keystore.jks
                  {
                    echo "storePassword=$KEYSTORE_PASSWORD"
                    echo "keyPassword=$KEY_PASSWORD"
                    echo "keyAlias=$KEY_ALIAS"
                    echo "storeFile=upload-keystore.jks"
                  } > android/key.properties

''';

  /// SHOREBIRD WORKFLOW
  ///
  /// Releases an Android build Shorebird can patch, or patches one. It is not
  /// obfuscated, and it signs with the secrets [buildAndroid] uses.
  static String shorebird({
    bool withSentry = false,
    bool withMixpanel = false,
    List<String> flavors = const [],
  }) {
    final hasFlavors = flavors.isNotEmpty;
    final arguments = [
      if (hasFlavors) r'--flavor=${{ inputs.flavor }}',
      if (withSentry) r'--dart-define=SENTRY_DSN=${{ secrets.SENTRY_DSN }}',
      if (withMixpanel)
        r'--dart-define=MIXPANEL_TOKEN=${{ secrets.MIXPANEL_TOKEN }}',
    ].join(' ');
    return _shorebird
        .replaceFirst('{{prepare}}', _androidPrepare)
        .replaceFirst('{{flavor_input}}', _flavorInput(flavors))
        .replaceFirst('{{base_url}}', _secret('BASE_URL', hasFlavors))
        .replaceAll(
          '{{args}}',
          arguments.isEmpty ? '' : '                  args: $arguments\n',
        )
        .replaceAll(
          '{{artifact_flavor}}',
          hasFlavors ? r'${{ inputs.flavor }}-' : '',
        );
  }

  static const String _shorebird = r'''
# Releases an Android build that can be patched, or patches one already out; see docs/CODE_PUSH.md.

name: Shorebird (Android)

on:
    workflow_dispatch:
        inputs:
            action:
                description: release (a new build for Google Play) or patch (Dart changes for a build already out)
                type: choice
                options: [release, patch]
                default: release
            release_version:
                description: The release to patch, such as 1.4.2+37, or latest
                default: latest
            track:
                description: Who gets the patch
                type: choice
                options: [staging, stable]
                default: staging
{{flavor_input}}
permissions:
    contents: read

concurrency:
    group: shorebird
    cancel-in-progress: false

jobs:
    shorebird-android:
        runs-on: ubuntu-latest
        timeout-minutes: 45
        env:
            SHOREBIRD_TOKEN: ${{ secrets.SHOREBIRD_TOKEN }}

        steps:
            - name: Check the secrets
              env:
                  KEYSTORE_BASE64: ${{ secrets.ANDROID_KEYSTORE_BASE64 }}
              run: |
                  if [ -z "$SHOREBIRD_TOKEN" ] || [ -z "$KEYSTORE_BASE64" ]; then
                    echo "::error::Set SHOREBIRD_TOKEN and the ANDROID_* signing secrets first — see docs/CODE_PUSH.md."
                    exit 1
                  fi

{{prepare}}            - name: Check shorebird.yaml
              run: |
                  if [ ! -f shorebird.yaml ]; then
                    echo "::error::No shorebird.yaml — run 'shorebird init' and commit it."
                    exit 1
                  fi

            - uses: shorebirdtech/setup-shorebird@2735756df02d15fa193960618e941c3d2f22d867 # v1.5.0
              with:
                  cache: true

            - name: Read the Flutter version
              id: flutter
              run: echo "version=$(jq -r .flutter .fvmrc)" >> "$GITHUB_OUTPUT"

            - name: Release
              if: inputs.action == 'release'
              uses: shorebirdtech/shorebird-release@a1cf9110be72c8488ed82e4e16bbb07fc5940158 # v1.0.2
              with:
                  platform: android
                  flutter-version: ${{ steps.flutter.outputs.version }}
{{args}}
            - name: Upload the app bundle artifact
              if: inputs.action == 'release'
              uses: actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9 # v7.0.2
              with:
                  name: shorebird-aab-{{artifact_flavor}}${{ github.run_number }}
                  path: build/app/outputs/bundle/**/*.aab
                  if-no-files-found: error
                  retention-days: 30

            - name: Patch
              if: inputs.action == 'patch'
              uses: shorebirdtech/shorebird-patch@5926a7550cbe6e024e6d6be074d2ab712aa62ba9 # v1.1.1
              with:
                  platform: android
                  release-version: ${{ inputs.release_version }}
                  track: ${{ inputs.track }}
{{args}}
            - name: Remove the signing files
              if: always()
              run: rm -f android/app/upload-keystore.jks android/key.properties
''';

  static String _flavorInput(List<String> flavors) => flavors.isEmpty
      ? ''
      : '''            flavor:
                description: The flavor to build
                type: choice
                options: [${flavors.join(', ')}]
                default: ${FlavorTemplates.defaultOf(flavors)}
''';

  /// The secret [name], or `<name>_<FLAVOR>` when that one is set.
  static String _secret(String name, bool hasFlavors) => hasFlavors
      ? "\${{ secrets[format('${name}_{0}', inputs.flavor)] || secrets.$name }}"
      : '\${{ secrets.$name }}';

  static const String _flavorEnv = r'FLAVOR: ${{ inputs.flavor }}';

  /// The build phase flutterfire added to the Xcode project calls
  /// `flutterfire` to copy the flavor's plist; the copy into `Runner/` is
  /// what `add_files_to_xcode.rb` links.
  static const String _flavorFirebaseStep = r'''
            - name: Use the flavor's Firebase config
              env:
                  FLAVOR: ${{ inputs.flavor }}
              run: |
                  dart pub global activate flutterfire_cli 1.5.0
                  echo "$HOME/.pub-cache/bin" >> "$GITHUB_PATH"
                  if [ -f "ios/config/$FLAVOR/GoogleService-Info.plist" ]; then
                    cp "ios/config/$FLAVOR/GoogleService-Info.plist" ios/Runner/GoogleService-Info.plist
                  fi

''';

  /// Makes the obfuscated Dart traces of this build readable.
  static const String _sentryUploadAndroid = r'''
            - name: Upload debug symbols to Sentry
              if: needs.check-android-secrets.outputs.has_sentry_token == 'true'
              env:
                  SENTRY_AUTH_TOKEN: ${{ secrets.SENTRY_AUTH_TOKEN }}
                  SENTRY_ORG: ${{ secrets.SENTRY_ORG }}
                  SENTRY_PROJECT: ${{ secrets.SENTRY_PROJECT }}
              run: |
                  npx --yes @sentry/cli@4.9.0 debug-files upload build/debug-info/android

''';

  static const String _sentryOutput =
      '            has_sentry_token: '
      r'${{ steps.check.outputs.has_sentry_token }}'
      '\n';

  static const String _sentryCheck = r'''
                  if [ -z "${{ secrets.SENTRY_DSN }}" ]; then
                    echo "::warning::SENTRY_DSN is not set — this build will report no errors to Sentry."
                  fi
                  if [ -n "${{ secrets.SENTRY_AUTH_TOKEN }}" ] && \
                     [ -n "${{ secrets.SENTRY_ORG }}" ] && \
                     [ -n "${{ secrets.SENTRY_PROJECT }}" ]; then
                    echo "has_sentry_token=true" >> "$GITHUB_OUTPUT"
                  else
                    echo "has_sentry_token=false" >> "$GITHUB_OUTPUT"
                  fi
''';

  /// After the TestFlight upload, so a Sentry outage does not hold a build
  /// back: the symbols are also kept as an artifact.
  static const String _sentryUpload = r'''
            - name: Upload debug symbols to Sentry
              if: needs.check-ios-secrets.outputs.has_sentry_token == 'true'
              env:
                  SENTRY_AUTH_TOKEN: ${{ secrets.SENTRY_AUTH_TOKEN }}
                  SENTRY_ORG: ${{ secrets.SENTRY_ORG }}
                  SENTRY_PROJECT: ${{ secrets.SENTRY_PROJECT }}
              run: |
                  npx --yes @sentry/cli@4.9.0 debug-files upload \
                    ios/build/Runner.xcarchive/dSYMs build/debug-info/ios

''';

  /// `.github/dependabot.yml`: the workflows name each action by commit, which
  /// only changes when something proposes the next one.
  static String dependabot() => '''
version: 2
updates:
    - package-ecosystem: github-actions
      directory: /
      schedule:
          interval: monthly
      cooldown:
          default-days: 7
      groups:
          actions:
              patterns: ['*']
''';

  /// Returns the supply chain analysis (reporting) workflow.
  static String csaWorkflow() => r'''
# Non-blocking SBOM and license report, on release tags and by hand; CVE checks live in unified_workflow.yml.

name: CSA

on:
    push:
        tags:
            - 'v*'
    workflow_dispatch: {}

permissions:
    contents: read

jobs:
    sbom:
        runs-on: ubuntu-latest

        steps:
            - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
              with:
                  persist-credentials: false

            - uses: subosito/flutter-action@65e5822761c45b7f5db6a348c78e39e77e3ff2dc # v2.24.0
              with:
                  flutter-version-file: .fvmrc
                  cache: true

            - name: Install dependencies
              run: flutter pub get

            - name: Setup Node (for cdxgen)
              uses: actions/setup-node@8fccf151e3ba8038c300f83b40c8fd1e94f9c5ce # v7.2.0
              with:
                  node-version: '24'

            - name: Generate SBOM (CycloneDX JSON via cdxgen)
              run: |
                  npx --yes @cyclonedx/cdxgen@12.9.5 -t dart -o sbom.json .

            - name: Upload SBOM
              uses: actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9 # v7.0.2
              with:
                  name: sbom-cyclonedx
                  path: sbom.json
                  retention-days: 90

    license-compliance:
        runs-on: ubuntu-latest

        steps:
            - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
              with:
                  persist-credentials: false

            - uses: subosito/flutter-action@65e5822761c45b7f5db6a348c78e39e77e3ff2dc # v2.24.0
              with:
                  flutter-version-file: .fvmrc
                  cache: true

            - name: Install dependencies
              run: flutter pub get

            # pana compiles the package, so the gitignored env code must exist.
            - name: Create .env & generate env code
              run: |
                  cat <<EOF > .env
                  BASE_URL=${{ secrets.BASE_URL }}
                  EOF
                  dart run build_runner build

            - name: Run pana license/health report
              run: |
                  dart pub global activate pana
                  export PATH="$PATH":"$HOME/.pub-cache/bin"
                  pana --json . > pana-report.json || true

            - name: Upload license report
              uses: actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9 # v7.0.2
              with:
                  name: license-report
                  path: pana-report.json
                  retention-days: 90

    summary:
        runs-on: ubuntu-latest
        needs: [sbom, license-compliance]
        if: always()

        steps:
            - name: Download all reports
              uses: actions/download-artifact@9000827ccba6bdab643e8b6fd33ac0654aef8333 # v8.0.2
              with:
                  path: reports

            - name: Write summary
              run: |
                  echo "## Supply Chain Analysis — $(date -u +%Y-%m-%d)" >> $GITHUB_STEP_SUMMARY
                  echo "- SBOM (CycloneDX) and license/health report generated." >> $GITHUB_STEP_SUMMARY
                  echo "- CVE checks run on every push in unified_workflow.yml (OSV-Scanner)." >> $GITHUB_STEP_SUMMARY
                  echo "" >> $GITHUB_STEP_SUMMARY
                  echo "### Artifacts" >> $GITHUB_STEP_SUMMARY
                  find reports -type f >> $GITHUB_STEP_SUMMARY

''';
}
