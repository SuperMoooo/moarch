import 'android_templates.dart';

/// Generates release-checklist markdown templates.
class DocsTemplates {
  DocsTemplates._();

  /// Returns the generated prodChecklist template.
  static String prodChecklist() => r'''
# Production Checklist

## In short

This is the list to go through before you give the app to other people, like the
one a pilot reads before take-off. You have done most of it before. The list is
there for the one thing you forget.

**How to use it**

- **Already ticked**: `moarch init` did it. Nothing for you to do.
- **Not ticked**: yours. Do it, then tick it.
- **About something this app does not have**? Skip it.

**An example of why it matters.** You lose the Android signing key. The app keeps
working, but you can never update it on Google Play again. One line below is about
keeping that key safe. It takes a minute today, and cannot be fixed afterwards.

Start a few days before the release, since some items wait on other people.

---

## Flavors

`moarch create flavors` sets `dev` / `staging` / `prod` up for both platforms
through **flutter_flavorizr**, and keeps one `main.dart` — yours, untouched. It
gives non-production flavors suffixed ids so the builds install side by side,
an `.env.<flavor>` each, and `AppFlavor` to read in code. `docs/FLAVORS.md`.

- [ ] Flavors set up, if this project needs them (`moarch create flavors`)
- [ ] The release was built with production's values: `moarch env prod` before
      a local build, `BASE_URL_PROD` or `BASE_URL` in GitHub for CI
- [ ] With Firebase: one app per flavor, `moarch create firebase-apps
      <firebase-project-id>`

---

## The stores

`docs/STORE_RELEASE.md` is the order that works for a first release.

- [ ] `lib/core/constants/app_info.dart` filled in: the support email, the
      privacy policy and terms addresses, the store ids
- [ ] The privacy policy is public, and says what the app really collects
- [ ] App Privacy (Apple) and Data safety (Google) answered, SDKs included
- [ ] A demo account for the reviewers, if users sign in
- [ ] A personal Google account from after November 2023: the closed test with
      12 testers for 14 days is started

---

## Updates

- **Asking users to update**: the update gate option (`moarch create widget
  update-gate`) reads `min_version`, which blocks, and `latest_version`, which
  only suggests, from your backend.
- **Dart fixes without a store review**: [Shorebird](https://docs.shorebird.dev),
  the code push option in `moarch init`.

---

## Android

- [x] `android/app/proguard-rules.pro` written, covering the Flutter engine,
      Firebase, OkHttp and coroutines
- [x] `android/key.properties`, `*.jks` and `*.keystore` are in `.gitignore` —
      the keystore cannot be committed by accident
- [ ] R8 actually turned on for the release build type — the rules above do
      nothing until it is. The gradle block is in
      `SECURITY_BEFORE_DEPLOYMENT.md`
- [ ] Correct `applicationId` in `android/app/build.gradle.kts` — not
      `com.example.*`, which Play refuses. `moarch package-name <id>` sets it
      on every platform
- [ ] Correct `versionName` / `versionCode` (or a `version:` in `pubspec.yaml`
      that produces them)
- [ ] `targetSdk` meets the current Play requirement
- [ ] If users sign in: the app opens signed in after a move to a new phone.
      Google Play requires it from April 2027, except of permanently private
      apps — `docs/AUTH.md`, "Zero-tap sign-in on a new phone"
- [ ] Release keystore created, and stored where you will not lose it — losing
      it means never updating the app on Play again. `GENERATE_JKS_FILE.md`
- [ ] Signing config reading `key.properties` — `GENERATE_JKS_FILE.md`
- [ ] `android:debuggable` not set in the manifest
- [ ] Built as an **app bundle** for Play (`fvm flutter build appbundle
      --release`), or by `build_aab.yml` — an APK is for testing and direct
      distribution, not for the store
- [ ] Tested on a physical device

## iOS

- [x] Usage descriptions in `Info.plist` for the options you selected — camera,
      photo library, microphone, Face ID, the push background mode
- [x] `Runner.entitlements` / `RunnerProfile.entitlements`, if you selected
      Firebase push
- [ ] Usage descriptions for any permission you added yourself (location,
      contacts, …) — `init` only writes the ones for its own options
- [ ] Correct Bundle ID in Xcode, and `PRODUCT_BUNDLE_IDENTIFIER` right per
      scheme
- [ ] Signing certificate and provisioning profile configured
- [ ] Icons and launch screen generated — `assets/brand/launcher/icon.png` (1024x1024,
      no transparency) and `fvm dart run flutter_launcher_icons` for the
      icon, `flutter_native_splash.yaml` and `fvm dart run
      flutter_native_splash:create` for the splash
- [ ] Push: capability on the App ID, APNs key uploaded to Firebase, and the
      provisioning profile regenerated **after** enabling the capability
- [ ] Tested on a physical device

## General

- [x] `debugShowCheckedModeBanner: false` in the generated app
- [x] Failures reach the UI as an `AppException` through the view's shell
      (`AppAsyncView` on Riverpod, `AppStatusView` on bloc) — no raw exception
      or stack trace is shown to a user
- [x] `flutter analyze` and `flutter test` gate every push, if you took the
      workflows
- [ ] The wording of those error messages reviewed — the generated defaults are
      deliberately generic
- [ ] `.env` filled in for production (`BASE_URL`, …), and the matching GitHub
      secrets set for CI
- [ ] `fvm dart run build_runner build` run wherever
      you build — `config/env/app_env.g.dart` is gitignored by design, so it
      does not travel with a clone
- [ ] All `TODO` comments resolved — the REST datasources ship with them where
      your endpoints go
- [ ] Unused dependencies removed from `pubspec.yaml`
- [ ] App version and build number bumped
- [ ] `flutter build` runs without warnings
- [ ] Tested on both Android and iOS
- [ ] Crash reporting configured — the Crashlytics option wires it into the
      error handlers and the logger; without it nothing reports
- [ ] `.moarch.yaml` committed, so `moarch update` can still tell your edits
      from untouched generated files
- [ ] If you took the maintenance gate: the flag exists on the backend and
      reads `false`, and you have tried it once against a real build. A gate
      nobody has tested is one you will not trust on the day you need it
''';

  /// Returns the generated securityChecklist template.
  ///
  /// The ProGuard block is rendered from [AndroidTemplates.proguardRules] —
  /// the same string `init` writes to `android/app/proguard-rules.pro`, so the
  /// doc can never drift from the file the project actually builds with.
  static String securityChecklist() =>
      '$_securityChecklistHead'
      '${AndroidTemplates.proguardRules()}'
      '$_securityChecklistTail';

  static const _securityChecklistHead = r'''

# Flutter App Store Security Checklist
> Based on [OWASP Mobile Top 10 (2024)](https://owasp.org/www-project-mobile-top-10/)

## In short

These are the ten most common ways a phone app gets broken into, and what to check
for each one. OWASP, a group of security experts, keeps the list.

**One idea explains most of it: the phone is not yours.** Anybody can take the app
apart, read what is inside and change it.

**An example: a discount code.**

- The app checks the code and tells the server "give 50% off". Someone changes
  the app, and every order is half price.
- The app sends the code, and the *server* checks it. Changing the app gets them
  nothing.

So keep secrets out of the app, and let the server decide whatever matters.

**How to use the list**

- **Already ticked**: the generated code does it, if this project has that option.
- **Not ticked**: yours to do or to check.

Go through it before the first release, and again after a big change.

---

## M1 — Improper Credential Usage

Secrets and credentials must never be hardcoded or bundled in the binary.

- [x] Secrets are read through `envied`, not hardcoded — `config/env/app_env.dart`
- [x] `.env` and the generated `config/env/app_env.g.dart` are both in
      `.gitignore`
- [x] The environment is injected at CI time — every generated workflow writes
      `.env` from `secrets.BASE_URL` and runs `build_runner` before it builds
- [x] Leaked secrets are scanned for on every push — the `secrets` job in
      `unified_workflow.yml`, which reads the whole git history
- [ ] `.env.example` committed and up to date, with blank values, so a fresh
      clone can see which keys it needs
- [ ] `google-services.json` / `GoogleService-Info.plist` handled on purpose.
      They are deliberately *not* in the generated `.gitignore`: they hold
      client identifiers rather than server secrets, and most projects commit
      them. Decide, rather than defaulting
- [ ] Anything genuinely sensitive fetched from your backend at runtime instead
      of being compiled in at all — `obfuscate: true` raises the cost of
      pulling a value out of the binary, it does not make it impossible

**What the scaffold generates — `lib/config/env/app_env.dart`:**

`envied` reads `.env` at code-generation time and bakes obfuscated values into
the binary, so no `.env` file is bundled or shipped.

```dart
import 'package:envied/envied.dart';

part 'app_env.g.dart';

@Envied(path: '.env', obfuscate: true)
abstract final class AppEnv {
  @EnviedField(varName: 'BASE_URL', obfuscate: true)
  static final String baseUrl = _AppEnv.baseUrl;

  // Copy this pattern for additional environment values.
}
```

```bash
# Regenerate app_env.g.dart after every .env change
fvm dart run build_runner build
```

> ⚠️ `app_env.g.dart` holds the compiled values and is gitignored, so it does
> not travel with a clone. That is why every generated workflow recreates `.env`
> from GitHub secrets and re-runs `build_runner` before `flutter build`.

**Packages:** [`envied`](https://pub.dev/packages/envied), [`envied_generator`](https://pub.dev/packages/envied_generator), [`build_runner`](https://pub.dev/packages/build_runner)

---

## M2 — Inadequate Supply Chain Security

Third-party packages can introduce vulnerabilities into your app.

- [x] Known CVEs fail the build — OSV-Scanner checks `pubspec.lock` on every
      push and pull request (`unified_workflow.yml`)
- [x] An SBOM (CycloneDX) and a `pana` license/health report are produced
      on every `v*` tag and by hand (`csa.yml`)
- [x] GitHub Actions are pinned to a commit, since a tag can be moved to other
      code by whoever controls the action; Dependabot proposes the next ones
      every month (`.github/dependabot.yml`)
- [ ] `pubspec.lock` committed, so every machine and every CI run resolves the
      same versions
- [ ] New dependencies reviewed before adding — pub.dev score, publisher, last
      publish date
- [ ] `flutter pub outdated` run **and acted on** before each release; the CI
      jobs report, they do not upgrade
- [ ] No unused or abandoned packages left in `pubspec.yaml`
- [ ] Native dependencies (CocoaPods, Gradle) reviewed too — the scanners above
      only see the Dart graph

**Example — audit dependencies:**
```bash
flutter pub outdated
flutter pub upgrade --major-versions  # review breaking changes manually
```

---

## M3 — Insecure Authentication & Authorization

Authentication logic must be robust and not bypassable on the client side.

- [x] Biometrics go through the OS API — `core/security/biometric_service.dart`
      wraps `local_auth`, and `AppButton` gates a press on it through
      `beforePressed` (biometric option)
- [x] Tokens are refreshed rather than re-prompted — the Dio interceptor
      refreshes on a 401, replays the original request once, and signs the user
      out if the refresh itself fails (REST auth feature)
- [x] The session token goes only to `BASE_URL` — a request made with a full
      URL to another server leaves without it (`core/network/dio_client.dart`)
- [x] Logout clears the stored session — `TokenStorage.clearSession()` drops the
      access and refresh tokens; the user comes from `GET /auth/me`, never
      decoded out of the token
- [ ] The **server** invalidates the refresh token on logout too — clearing it
      on the device only stops that device from using it
- [ ] Authentication enforced server-side, never only on the client
- [ ] Access tokens genuinely short-lived; no client can make a long-lived
      token safe
- [ ] Role/permission checks on the backend, not in the Flutter UI — a hidden
      widget is not a permission check

**Example — the generated biometric gate:**
```dart
// Returns false and shows a snackbar on failure, so callers only need the bool.
final ok = await getIt<BiometricService>().verifyUserLocalAuth(context);
if (!ok) return;
```

**Packages:** [`local_auth`](https://pub.dev/packages/local_auth), [`firebase_auth`](https://pub.dev/packages/firebase_auth)

---

## M4 — Insufficient Input & Output Validation

All input entering or leaving the app must be validated and sanitised.

- [x] Form fields are validated client-side — `ValidationService` checks a
      value against an `InputType` and returns the cleaned form; `AppInput`
      calls it for you
- [x] Control characters, markup in free text, path traversal in file paths and
      non-http(s) URLs are rejected by that service rather than by each form
- [ ] The same rules enforced server-side. Client validation is UX; the server
      is the boundary
- [ ] No user input interpolated into SQL or shell commands — use parameterised
      queries. `ValidationService` deliberately does **not** blocklist SQL
      keywords: `O'Brien` is a name
- [ ] Deep link / URL parameters validated before use — routes are entry points
      an attacker controls
- [ ] Data from APIs, QR codes and NFC sanitised before it is rendered
- [ ] Anything rendered into a WebView escaped with
      `ValidationService.escapeHtml` — at the point you build the HTML, never
      on the way into storage

**Example — validating outside a form:**
```dart
final result = ValidationService.validate(raw, inputType: InputType.email);
if (!result.isValid) return showError(result.error!);
final email = result.sanitizedValue;
```

---

## M5 — Insecure Communication

All network traffic must be encrypted and verified.

- [x] Self-signed certificates are not accepted in production — the generated
      `dio_client.dart` installs its `badCertificateCallback` override inside an
      `if (kDebugMode)`, so a release build keeps full chain verification
- [ ] `BASE_URL` is `https://` in the production `.env` — nothing in the
      scaffold enforces the scheme for you
- [ ] Certificate pinning for sensitive endpoints — the `init` option
      **Certificate pinning** does it; see below to add it by hand
- [ ] Cleartext traffic disabled on Android (not generated — two steps below)
- [ ] iOS `NSAppTransportSecurity` does not allow arbitrary loads. `init` does
      not add the key, and ATS is on by default — only check this if you or a
      plugin added `NSAllowsArbitraryLoads`

**Example — certificate pinning, in the generated client:**
```dart
// core/network/dio_client.dart — replace the body of _configureHttpClient
import 'dart:io';

import 'package:dio/io.dart';

// Trust ONLY your server's certificate (bundle the .pem as an asset):
final context = SecurityContext(withTrustedRoots: false)
  ..setTrustedCertificatesBytes(certBytes);

dio.httpClientAdapter = IOHttpClientAdapter(
  createHttpClient: () => HttpClient(context: context),
);
```

> Pinning breaks the app the day the certificate rotates. Pin to the CA or to a
> backup key you control, and ship a way to turn it off.

**Packages:** [`dio`](https://pub.dev/packages/dio), [`http_certificate_pinning`](https://pub.dev/packages/http_certificate_pinning)

**Android — disabling cleartext traffic.** `init` does not write this; add both
halves or neither, since the attribute alone is ignored on newer API levels.

1. `android/app/src/main/res/xml/network_security_config.xml`:

```xml
<?xml version="1.0" encoding="utf-8"?>
<network-security-config>
  <base-config cleartextTrafficPermitted="false" />
</network-security-config>
```

2. Point the manifest at it, in `android/app/src/main/AndroidManifest.xml`:

```xml
<application
    android:usesCleartextTraffic="false"
    android:networkSecurityConfig="@xml/network_security_config"
    ... >
```

> Do this last. It also blocks a local `http://10.0.2.2` dev backend, so keep a
> debug-only override (`res/xml/network_security_config_debug.xml` referenced
> from a debug manifest) if you have one.

---

## M6 — Inadequate Privacy Controls

Apps must handle personal data with care and comply with GDPR / App Store privacy requirements.

- [x] Personal data is not logged in release builds — the generated logger
      drops debug/trace below `Level.warning` and redacts credentials at the
      sink
- [x] Permissions are requested at runtime, not assumed —
      `core/services/permission_service.dart`, with the media service asking
      only when it actually needs the camera or the library
- [x] Only the permissions your options need are compiled in — under Swift
      Package Manager `permission_handler` compiles exactly the groups whose
      usage description is in `Info.plist` (a project still on a `Podfile`
      has the same narrowing in its `post_install` block), instead of every
      group and their usage-description requirements
- [ ] `ITSAppUsesNonExemptEncryption` set in `Info.plist` (`false` when the
      app only uses HTTPS and the OS keychain), so every TestFlight upload
      stops asking about export compliance
- [ ] The manifest and `Info.plist` reviewed for permissions a *plugin* pulled
      in that you do not actually use
- [ ] Analytics and crash reporting configured not to collect PII — Crashlytics
      records what you pass it
- [ ] Privacy policy linked both in the store listing and inside the app
- [ ] Account deletion reachable from the UI (required by both stores). The
      generated auth feature has it on its account screen
      (`AppRoutes.account`): link to that screen from your settings
- [ ] Data Safety (Play) and the privacy nutrition label (App Store) filled in
      to match what the app really collects

**Example — what the generated `core/utils/app_logger.dart` already does:**
```dart
// Debug and trace records are stripped from release builds; warnings and
// errors survive so a crash report has context. Level.off silences release
// builds completely.
level: kReleaseMode ? Level.warning : Level.trace,
```

Credentials are redacted at the sink, so no call site has to remember to strip
them — `password`, `token`, `accessToken`, `refreshToken` and `Bearer …` values
are replaced with `***REDACTED***` on the way out. Add your own keys to
`_sensitiveKeyPattern` in that file when your API introduces them.

**Packages:** [`permission_handler`](https://pub.dev/packages/permission_handler), [`logger`](https://pub.dev/packages/logger)

---

## M7 — Insufficient Binary Protections

The compiled binary should be hardened against reverse engineering.

- [x] R8 keep rules configured for Android — `android/app/proguard-rules.pro`,
      written by `init` and reproduced below
- [ ] The Android release build obfuscates the Dart code — build it with
      `--obfuscate --split-debug-info=build/debug-info/android` (below)
- [ ] R8 itself turned on. Writing the rules is not enabling them: without the
      gradle block below, the Java/Kotlin side is neither shrunk nor renamed
- [x] The iOS CI build obfuscates the Dart code — `build_ipa.yml` configures
      the project with `flutter build ios --config-only --obfuscate`, which the
      archive's build phase reads, and uploads the symbols as an artifact
- [ ] Symbols kept for every release — the CI artifacts expire after 90 days,
      and a local build's `build/debug-info/` lives only on the machine that
      built it — see below
- [ ] App integrity / tamper detection, for high-risk apps

### Obfuscation

**Local release builds:**
```bash
# Android
flutter build appbundle --release \
  --obfuscate \
  --split-debug-info=build/debug-info/android

# iOS
flutter build ipa --release \
  --obfuscate \
  --split-debug-info=build/debug-info/ios
```

> ⚠️ Store the `build/debug-info/` folder, one copy per released build. Without
> the symbols for *that exact build*, its crash stack traces stay unreadable in
> Crashlytics and in both store consoles — and you cannot regenerate them
> afterwards.

**Keeping the symbols.** `build_ipa.yml` and `build_aab.yml` upload the symbols
as the `debug-info-ios-<run number>` and `debug-info-android-<run number>`
artifacts. For a build made on your machine, keep its `build/debug-info/`.

> 90 days is an artifact retention limit, not a crash-report lifetime. For
> anything you actually shipped, move the folder somewhere permanent, and
> upload it to the crash reporter you use.

**Uploading an Android build's symbols**, right after building it:

```bash
# Crashlytics: the Android app id from the Firebase console, not the package name
firebase crashlytics:symbols:upload --app=<firebase-android-app-id> build/debug-info/android

# Sentry: reads SENTRY_AUTH_TOKEN, SENTRY_ORG and SENTRY_PROJECT
npx @sentry/cli@4 debug-files upload build/debug-info/android
```

Both build workflows upload them to Sentry when its secrets are set. For
Crashlytics, `flutterfire configure` adds an Xcode build phase that does it.

**How the iOS CI build obfuscates.** `xcodebuild archive` runs the Flutter
tool again through the Xcode build phase, so flags given to a separate
`flutter build ios` would not reach it. The workflow runs
`flutter build ios --config-only --obfuscate --split-debug-info=…` instead,
which writes the flags into `ios/Flutter/Generated.xcconfig`, where the build
phase reads them. Verify it once before trusting it: a stack trace from that
build should need `flutter symbolize` to read.

**`android/app/build.gradle.kts` — enable R8:**
```kotlin
buildTypes {
    release {
        isMinifyEnabled = true      // enables R8 (shrink + obfuscate)
        isShrinkResources = true    // removes unused resources
        proguardFiles(
            getDefaultProguardFile("proguard-android-optimize.txt"),
            "proguard-rules.pro",
        )
        signingConfig = signingConfigs.getByName("release")
        isDebuggable = false
    }
}
```

> Turn this on early in a release cycle, not the night before. R8 breaks
> reflective lookups the rules below do not cover, and it only shows up in a
> release build.

---

### ProGuard Rules — `android/app/proguard-rules.pro`

`moarch init` already writes this file — it sits there doing nothing until the
R8 block above turns minification on.

```proguard
''';

  static const _securityChecklistTail = r'''```

> Add rules incrementally — only suppress warnings (`-dontwarn`) for libraries you actually use. Run `./gradlew assembleRelease` and check the output for new warnings after each addition.

---

### App Integrity Verification

App integrity detects if your app has been tampered with, repackaged, or is running on an untrusted device. Use the **Play Integrity API** on Android and **DeviceCheck / App Attest** on iOS.

`moarch init`'s "Device integrity" option writes `DeviceIntegrityService`
(`core/security/device_integrity_service.dart`) for both, on
[`app_attest`](https://pub.dev/packages/app_attest). By hand:

```dart
// 1. A single-use challenge from YOUR backend.
final challenge = await backend.fetchChallenge();

// 2. The platform signs it.
final token = await AppAttest.requestClassicPlayIntegrityToken( // Android
  nonce: challenge,
  cloudProjectNumber: googleCloudProjectNumber,
);
final attestation = await AppAttest.attestKey( // iOS
  keyId: await AppAttest.generateKey(),
  challenge: challenge,
);

// 3. YOUR backend verifies it. A check in the app can be patched out.
```

#### Android — Play Integrity API

**What the backend verdict contains:**
```json
{
  "requestDetails": { "nonce": "...", "packageName": "com.example.app" },
  "appIntegrity": {
    "appRecognitionVerdict": "PLAY_RECOGNIZED", // or UNRECOGNIZED_VERSION / UNEVALUATED
    "certificateSha256Digest": ["..."]
  },
  "deviceIntegrity": {
    "deviceRecognitionVerdict": ["MEETS_DEVICE_INTEGRITY"] // or MEETS_STRONG_INTEGRITY
  },
  "accountDetails": {
    "appLicensingVerdict": "LICENSED" // verifies user purchased the app
  }
}
```

> ⚠️ Always verify the token server-side using the [Play Integrity API](https://developer.android.com/google/play/integrity/verdict). A client-side check can be bypassed.

---

#### iOS — App Attest (DeviceCheck)

Needs iOS 14+ and the **App Attest** capability on the Runner target in Xcode.

**Flow summary:**
1. Backend generates a one-time challenge
2. App calls `DCAppAttestService.attestKey()` with a hash of the challenge
3. Apple's servers return a signed attestation object
4. Your backend verifies the attestation with Apple and stores the `keyId`
5. On subsequent requests, use `generateAssertion()` with the stored `keyId`

> ℹ️ App Attest has a rate limit in development — use the `DCAppAttestService.shared.isSupported` check and degrade gracefully on simulators.

**References:** [Apple App Attest docs](https://developer.apple.com/documentation/devicecheck/establishing_your_app_s_integrity), [Human-readable guide](https://nshipster.com/app-attest/)

---

## M8 — Security Misconfiguration

Build configuration and platform settings must be reviewed before release.

- [x] Debug-only behaviour is guarded by build mode, not by a flag someone can
      forget to flip — the logger's level and the Dio certificate override are
      both behind `kReleaseMode` / `kDebugMode`
- [x] Users never see a stack trace — every failure surfaces as an
      `AppException` with a message, rendered by `AppAsyncView` (Riverpod) or
      `AppStatusView` (bloc)
- [ ] `isDebuggable = false` in the Android release build type
- [ ] The `AppException` messages reviewed. They are generic by design, but the
      ones you add per feature are where internal detail leaks back in
- [ ] Feature flags / Remote Config used for presentation only — a flag the
      client evaluates is a flag the client can flip
- [ ] `minSdk` and the iOS deployment target above the EOL versions
- [ ] Store builds produced by `flutter build`, never a debug binary

**Example — guard debug-only code:**
```dart
import 'package:flutter/foundation.dart';

if (kDebugMode) {
  // only runs in debug builds
  print('Debug info: $sensitiveData');
}
```

> The generated `app_logger.dart` is the better habit: it is already
> mode-aware, and it redacts credentials at the sink so no call site has to
> remember to.

---

## M9 — Insecure Data Storage

Sensitive data at rest must be protected appropriately.

- [x] Tokens live in the platform keychain/keystore, not `SharedPreferences` —
      `core/security/secure_storage.dart` wraps `flutter_secure_storage`
- [x] One owner for the session, so there is one place that clears it —
      `TokenStorage`, used by both the Dio client and the auth repository
- [ ] Nothing sensitive written to plain files, logs or the app cache by code
      you added
- [ ] Database contents encrypted if they hold personal or financial data — the
      `init` option **Encrypted local database** encrypts the offline cache
- [ ] Clipboard cleared after copying sensitive data, or copying disabled
- [ ] Screenshots disabled on sensitive screens — the `init` option
      **Screenshot block**, or the snippet below

**Example — the generated session store:**
```dart
// core/security/secure_storage.dart
final storage = getIt<TokenStorage>();

await storage.saveSession(accessToken: access, refreshToken: refresh);
final token = await storage.accessToken;
await storage.clearSession(); // on logout
```

**Example — disable screenshots on Android, by hand.** It
blocks the whole activity, including screens where a screenshot is legitimate,
so scope it to the routes that need it rather than setting it once at startup:

```kotlin
// MainActivity.kt — note moarch may already have made this a
// FlutterFragmentActivity for local_auth; keep whichever base class is there.
window.setFlags(
  WindowManager.LayoutParams.FLAG_SECURE,
  WindowManager.LayoutParams.FLAG_SECURE
)
```

> iOS has no equivalent flag. The usual approach is covering the window in
> `applicationWillResignActive` so the app-switcher snapshot shows a blank view.

**Packages:** [`flutter_secure_storage`](https://pub.dev/packages/flutter_secure_storage). The encrypted database uses [SQLite3MultipleCiphers](https://pub.dev/packages/sqlite3).

---

## M10 — Insufficient Cryptography

Cryptographic implementations must follow current best practices.

Nothing in the scaffold does its own cryptography — it stores tokens through
the platform keystore and talks TLS through the platform stack. Every item here
applies to code you add.

- [ ] No custom/homebrew cryptographic algorithms
- [ ] Weak algorithms (MD5, SHA-1, DES) are not used for sensitive operations
- [ ] Encryption keys are not hardcoded in the source, and not in `.env` either
      — `envied` obfuscates a value, it does not protect a key
- [ ] IVs (Initialization Vectors) are random and unique per encryption operation
- [ ] TLS version is 1.2 or higher (1.3 preferred)

**Example — AES-GCM encryption:**
```dart
// encrypt: ^5.x
import 'package:encrypt/encrypt.dart';

final key = Key.fromSecureRandom(32); // 256-bit key — store in secure storage
final iv = IV.fromSecureRandom(16);   // random IV per operation

final encrypter = Encrypter(AES(key, mode: AESMode.gcm));
final encrypted = encrypter.encrypt(plainText, iv: iv);
final decrypted = encrypter.decrypt(encrypted, iv: iv);
```

**Packages:** [`encrypt`](https://pub.dev/packages/encrypt), [`pointycastle`](https://pub.dev/packages/pointycastle)

---

## Pre-Release Final Checks

- [x] `flutter analyze` and `flutter test` run on every push, if you took the
      workflows — the unit and integration suites are separate jobs
- [x] The CI pipeline reads credentials from GitHub secrets, never from the
      repository — `.env` is recreated per job and never committed
- [ ] Release build verified on a **physical** device, not only an emulator —
      obfuscation, R8 and signing all behave differently there
- [ ] The permissions in the final binary reviewed, not the ones you meant to
      request — check the merged manifest and the built `Info.plist`
- [ ] A crash from the release build symbolicated end to end, proving the
      archived symbols match what you shipped
- [ ] Privacy policy URL live and linked in both store listings
- [ ] GDPR / LGPD obligations met if you handle EU or BR user data
- [ ] `moarch doctor` clean, and `.moarch.yaml` committed

---

## References

- [OWASP Mobile Top 10 2024](https://owasp.org/www-project-mobile-top-10/)
- [Flutter Security Best Practices](https://docs.flutter.dev/security)
- [Android Security Checklist](https://developer.android.com/topic/security/best-practices)
- [Apple App Store Review Guidelines — Privacy](https://developer.apple.com/app-store/review/guidelines/#privacy)
- [Google Play Data Safety](https://support.google.com/googleplay/android-developer/answer/10787469)

''';

  /// Returns the Android release-signing (JKS) guide.
  static String generateJKS() => r'''
# Android Release Signing (JKS)

## In short

Android asks every app for a signature, like a wax seal on a letter. It proves
that an update comes from the same person as the first version.

The seal is a file you make once, the **keystore** (`.jks`), with a password.

**An example.** You publish version 1, sealed with your key. Somebody makes a fake
version 2. Phones refuse it, because the seal is not yours.

It works the other way too. If *you* lose the key, your own version 2 is refused.

So, before anything else:

1. Make the file (step 1).
2. Put a copy of it, and its passwords, in a password manager.
3. Never commit it, and never send it in a chat.

Steps 2 and 3 tell your project where the file is. Step 4 reads its
**fingerprint**, a short code that services such as Google sign-in ask for.

---

## 1. Generate the keystore

```bash
keytool -genkeypair -v -keystore my-release-key.jks -alias my-key-alias -keyalg RSA -keysize 2048 -validity 10000
```

> ⚠️ Never commit the `.jks` file (`.gitignore` covers `*.jks` and
> `android/key.properties`). Losing it means you can never update the app on
> Google Play again.

Place the keystore in `android/app/` so `storeFile` can be a plain filename.

## 2. Create `android/key.properties`

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=my-key-alias
storeFile=my-release-key.jks
```

## 3. Wire it into `android/app/build.gradle.kts`

The `Properties`/`FileInputStream` imports at the top are required:

```kotlin
import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // Only add this line if the project uses Firebase:
    // id("com.google.gms.google-services")
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    // ...existing config...

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as? String
            keyPassword = keystoreProperties["keyPassword"] as? String
            storeFile = (keystoreProperties["storeFile"] as? String)?.let { file(it) }
            storePassword = keystoreProperties["storePassword"] as? String
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}
```

## 4. Get the certificate SHA fingerprints

Needed for Firebase, Google Sign-In, deep links, etc.:

```bash
keytool -keystore my-release-key.jks -list -v 
```
''';

  /// Returns the Firebase setup guide, with only the sections the project's
  /// selected options need.
  ///
  /// The generated Dart compiles immediately but nothing *runs* until the
  /// platform side is done, and each missed step fails without naming itself.
  static String firebaseSetup({
    bool withAuth = false,
    bool withGoogleSignIn = false,
    bool withFirestore = false,
    bool withCrashlytics = false,
    bool withMessaging = false,
  }) {
    final services = [
      if (withAuth) 'Authentication',
      if (withFirestore) 'Cloud Firestore',
      if (withCrashlytics) 'Crashlytics',
      if (withMessaging) 'Cloud Messaging',
    ].join(', ');

    final buffer = StringBuffer()
      ..writeln('# Firebase Setup')
      ..writeln()
      ..writeln(
        'What this project needs on the Firebase and platform side '
        'before the generated',
      )
      ..writeln('code runs. Services in use: $services.')
      ..writeln()
      ..write(_firebaseInShort)
      ..writeln('---')
      ..writeln()
      ..writeln('## 1. Connect the project')
      ..writeln()
      ..writeln('```bash')
      ..writeln('dart pub global activate flutterfire_cli')
      ..writeln('flutterfire configure')
      ..writeln('```')
      ..writeln()
      ..writeln(
        'This writes `lib/firebase_options.dart`, '
        '`android/app/google-services.json` and',
      )
      ..writeln(
        '`ios/Runner/GoogleService-Info.plist`, and adds the Gradle '
        'plugins Android needs.',
      )
      ..writeln()
      ..writeln(
        '**With flavors**, run this instead: one Firebase project, one app '
        'per flavor in it.',
      )
      ..writeln()
      ..writeln('```bash')
      ..writeln('moarch create firebase-apps <firebase-project-id>')
      ..writeln('```')
      ..writeln()
      ..writeln(
        'Each flavor then reads its own config file, so leave '
        '`Firebase.initializeApp()` as',
      )
      ..writeln('it is and skip the rest of this section.')
      ..writeln()
      ..writeln('Then pass the generated options in `lib/main.dart`:')
      ..writeln()
      ..writeln('```dart')
      ..writeln("import 'firebase_options.dart';")
      ..writeln()
      ..writeln('await Firebase.initializeApp(')
      ..writeln('  options: DefaultFirebaseOptions.currentPlatform,')
      ..writeln(');')
      ..writeln('```')
      ..writeln()
      ..writeln(
        '> The config files carry no secret — the security boundary '
        'is your Firestore/Storage',
      )
      ..writeln(
        '> rules, not the file. Still, keep them out of a public repo '
        'to avoid quota abuse.',
      )
      ..writeln();

    if (withAuth) {
      buffer
        ..writeln('---')
        ..writeln()
        ..writeln('## 2. Enable the sign-in methods')
        ..writeln()
        ..writeln('Firebase console → Authentication → Sign-in method:')
        ..writeln()
        ..writeln('- **Email/Password** — enable it.');
      if (withGoogleSignIn) {
        buffer
          ..writeln(
            '- **Google** — enable it. If sign-in says "Google returned no '
            'ID token", set',
          )
          ..writeln(
            '  `kGoogleServerClientId` in `auth_remote_datasource.dart` to '
            'the *Web SDK',
          )
          ..writeln('  configuration* client id shown there.')
          ..writeln(
            '- **Apple** — enable it. Required by App Store review in an '
            'app that offers Google;',
          )
          ..writeln('  section 5 has the Apple side.')
          ..writeln()
          ..writeln(
            'Anything Firebase rejects arrives as an `AppException` '
            'with a message written for',
          )
          ..writeln('the user (`AppException.fromFirebaseAuthError`).');
      }
      buffer.writeln();
    }

    if (withGoogleSignIn) {
      buffer
        ..writeln('---')
        ..writeln()
        ..writeln('## 3. Google sign-in — Android')
        ..writeln()
        ..writeln(
          'Google checks the signing certificate of the APK, so every '
          'certificate that ever',
        )
        ..writeln(
          'signs a build needs its fingerprint registered: your debug '
          'keystore, your release',
        )
        ..writeln(
          'keystore, and Play App Signing if you use it (Play Console '
          '→ Setup → App signing).',
        )
        ..writeln()
        ..writeln('```bash')
        ..writeln('# debug')
        ..writeln(r'keytool -list -v -alias androiddebugkey \')
        ..writeln(r'  -keystore ~/.android/debug.keystore \')
        ..writeln('  -storepass android -keypass android')
        ..writeln()
        ..writeln('# release')
        ..writeln(
          'keytool -list -v -keystore my-release-key.jks '
          '-alias my-key-alias',
        )
        ..writeln('```')
        ..writeln()
        ..writeln(
          'Paste **SHA-1 and SHA-256** into Firebase console → '
          'Project settings → your Android',
        )
        ..writeln(
          'app, then **re-download `google-services.json`** — it '
          'changes when you add them.',
        )
        ..writeln()
        ..writeln(
          'Symptom of a missing fingerprint: the account picker '
          'opens, and sign-in fails',
        )
        ..writeln('immediately afterwards with no visible reason.')
        ..writeln()
        ..writeln('---')
        ..writeln()
        ..writeln('## 4. Google sign-in — iOS')
        ..writeln()
        ..writeln(
          'The plugin does **not** read `GoogleService-Info.plist`. '
          'Two values have to be',
        )
        ..writeln(
          'copied out of it into `ios/Runner/Info.plist` — '
          '`moarch init` puts them there when',
        )
        ..writeln(
          'the file already exists, and `moarch doctor --fix` fills '
          'them in afterwards.',
        )
        ..writeln()
        ..writeln('| GoogleService-Info.plist | Info.plist |')
        ..writeln('|---|---|')
        ..writeln('| `CLIENT_ID` | `GIDClientID` |')
        ..writeln('| `REVERSED_CLIENT_ID` | a `CFBundleURLSchemes` entry |')
        ..writeln()
        ..writeln('```xml')
        ..writeln('<key>GIDClientID</key>')
        ..writeln('<string>YOUR_CLIENT_ID.apps.googleusercontent.com</string>')
        ..writeln('<key>CFBundleURLTypes</key>')
        ..writeln('<array>')
        ..writeln('  <dict>')
        ..writeln('    <key>CFBundleTypeRole</key>')
        ..writeln('    <string>Editor</string>')
        ..writeln('    <key>CFBundleURLSchemes</key>')
        ..writeln('    <array>')
        ..writeln(
          '      <string>com.googleusercontent.apps.YOUR_REVERSED_CLIENT_ID</string>',
        )
        ..writeln('    </array>')
        ..writeln('  </dict>')
        ..writeln('</array>')
        ..writeln('```')
        ..writeln()
        ..writeln(
          'Symptom of a missing URL scheme: the sign-in sheet opens '
          'and never returns.',
        )
        ..writeln()
        ..write(_appleSignInSetup);
    }

    if (withFirestore) {
      buffer
        ..writeln('---')
        ..writeln()
        ..writeln('## Firestore rules')
        ..writeln()
        ..writeln(
          'A new database starts in test mode, which stops working '
          'after 30 days and lets',
        )
        ..writeln(
          'anyone read everything until it does. Start from the '
          'user-scoped shape instead:',
        )
        ..writeln()
        ..writeln('```')
        ..writeln('rules_version = "2";')
        ..writeln('service cloud.firestore {')
        ..writeln('  match /databases/{database}/documents {')
        ..writeln('    match /users/{userId} {')
        ..writeln('      allow read, write: if request.auth != null')
        ..writeln('                         && request.auth.uid == userId;')
        ..writeln('    }')
        ..writeln(
          '    // TODO: one rule per collection. Nothing is readable '
          'by default.',
        )
        ..writeln('  }')
        ..writeln('}')
        ..writeln('```')
        ..writeln()
        ..writeln(
          'Deleting an account deletes its `users/{userId}` document and '
          'nothing below it or',
        )
        ..writeln(
          'elsewhere: remove the rest (subcollections such as `blocked`, '
          '`reports`, uploads)',
        )
        ..writeln(
          'in a Cloud Function, for example the *Delete User Data* '
          'extension.',
        )
        ..writeln()
        ..writeln(
          'A rejected read arrives as an `AuthException` '
          '("You don\'t have',
        )
        ..writeln(
          'access to this data") — if you see that in development, '
          'it is the rules.',
        )
        ..writeln();
    }

    buffer
      ..writeln('---')
      ..writeln()
      ..writeln('## Check the wiring')
      ..writeln()
      ..writeln('```bash')
      ..writeln('moarch doctor        # reports what is missing')
      ..writeln('moarch doctor --fix  # applies what can be applied')
      ..writeln('```');

    return buffer.toString();
  }

  static const String _firebaseInShort = '''
## In short

The app's code for Firebase is ready. But Firebase does not know your app yet, and
your app does not know which Firebase project is yours. This page introduces them
to each other.

**An example.** You start the app and tap "Sign in with Google". The list of
accounts opens, you pick one, and nothing happens. The code is fine. Firebase did
not recognise the app, because one registration step was missed.

That is why this page is worth doing in order, once:

1. Make a project in the [Firebase console](https://console.firebase.google.com).
2. Run `flutterfire configure`. It connects the two and writes the config files.
3. Turn on the services you use in the console.
4. Run `moarch doctor`. It tells you what is still missing.

Each section below is for one service.

''';

  static const String _appleSignInSetup = '''
---

## 5. Sign in with Apple

The datasource uses FirebaseAuth's `AppleAuthProvider`: the native sheet on
iOS and macOS, Apple's web flow on Android.

1. **developer.apple.com → Identifiers →** your App ID → enable
   **Sign in with Apple**, then regenerate the provisioning profiles — a
   profile made before the capability fails codesigning.
2. **Xcode → Runner → Signing & Capabilities → + Capability → Sign in with
   Apple.** `ios/Runner/Runner.entitlements` already declares it; this links
   the file to the target.
3. **Android** — Apple's web flow returns through Firebase: in
   developer.apple.com create a **Services ID**, enable Sign in with Apple
   on it with the return URL Firebase console shows under the Apple
   provider, and paste the Services ID, your Team ID and a **key** (Keys →
   + → Sign in with Apple) into the provider's settings.

Deleting an account revokes the Apple grant as App Store review requires;
that step asks the user to confirm with Apple once more.

''';

  /// Returns the CI/CD secrets setup guide for the build workflows.
  ///
  /// [withSentry] adds the secrets that turn error reports on in the builds
  /// and upload their symbols, and [withMixpanel] the token events go to.
  static String stepsForWorkflow({
    bool withSentry = false,
    bool withMixpanel = false,
  }) => _stepsForWorkflow
      .replaceFirst(
        '{{sentry_secrets}}',
        '${withSentry ? _sentrySecrets : ''}'
            '${withMixpanel ? _mixpanelSecret : ''}',
      )
      .replaceFirst('{{sentry_steps}}', withSentry ? _sentrySteps : '');

  static const String _mixpanelSecret =
      '| `MIXPANEL_TOKEN` | build_ipa, build_aab | Mixpanel → Settings → '
      'Project Settings → Project Token; without it events only reach '
      'Firebase |\n';

  static const String _sentrySecrets = '''
| `SENTRY_DSN` | build_ipa, build_aab | where the app reports errors; without it the build reports nothing |
| `SENTRY_AUTH_TOKEN` | build_ipa, build_aab (symbols) | an organization token |
| `SENTRY_ORG` | build_ipa, build_aab (symbols) | the organization's slug |
| `SENTRY_PROJECT` | build_ipa, build_aab (symbols) | the project's slug |
''';

  static const String _sentrySteps = r'''

## Sentry

1. Sentry → **Settings → Projects → your project → Client Keys (DSN)**: copy
   the DSN into `SENTRY_DSN`. The app reads it at build time, so a build made
   without it sends nothing. The workflow warns when it is missing.
2. **Settings → Auth Tokens → Create New Token** (an organization token):
   `SENTRY_AUTH_TOKEN`. The slugs in the project's URL are `SENTRY_ORG` and
   `SENTRY_PROJECT`. With the three set, the workflow uploads the build's
   symbols, which is what makes an obfuscated stack trace readable.

A build made on your own machine needs the DSN too:

```bash
fvm flutter build appbundle --release --dart-define=SENTRY_DSN=<dsn> \
  --obfuscate --split-debug-info=build/debug-info/android
```
''';

  static const String _stepsForWorkflow = r'''
# CI/CD Workflow Setup

Steps to produce every GitHub secret the generated workflows need
(Settings → Secrets and variables → Actions).

## In short

GitHub can build your app for you, on its own computers. To do that it needs your
keys and passwords. You do not put those in the code, where everybody could read
them. You put them in GitHub's **secrets**: a safe that only the build can open.

**An example: the Android build needs your signing key.**

1. The key is a file, and a secret can only hold text.
2. You turn the file into a long line of text (this is called **base64**).
3. You paste that text into a secret called `ANDROID_KEYSTORE_BASE64`.
4. When a build runs, it turns the text back into the file, signs the app and
   throws the file away.

You do not need all the secrets at once. Testing needs only `BASE_URL`. Add the
Android ones when you build for Android, and the iOS ones when you build for
iPhone. Until they are there, that build is skipped.

---

## Secrets overview

| Secret | Used by | Value |
|---|---|---|
| `BASE_URL` | all workflows | your API base URL |
| `IOS_P12_BASE64` | build_ipa | base64 of your `.p12` (cert + key) |
| `IOS_P12_PASSWORD` | build_ipa | password you set when exporting the `.p12` |
| `IOS_PROVISIONING_PROFILE_BASE64` | build_ipa | base64 of your `.mobileprovision` |
| `IOS_TEAM_ID` | build_ipa | Apple Developer Team ID |
| `APP_STORE_CONNECT_KEY_ID` | build_ipa (TestFlight) | the App Store Connect API key's id |
| `APP_STORE_CONNECT_ISSUER_ID` | build_ipa (TestFlight) | the API key's issuer id |
| `APP_STORE_CONNECT_KEY_BASE64` | build_ipa (TestFlight) | base64 of the key's `AuthKey_<id>.p8` |
| `ANDROID_KEYSTORE_BASE64` | build_aab | base64 of your `.jks` |
| `ANDROID_KEYSTORE_PASSWORD` | build_aab | `storePassword` in `android/key.properties` |
| `ANDROID_KEY_PASSWORD` | build_aab | `keyPassword` |
| `ANDROID_KEY_ALIAS` | build_aab | `keyAlias` |
| `PLAY_SERVICE_ACCOUNT_JSON` | build_aab (Google Play) | the service account's JSON key, as it is |
{{sentry_secrets}}
**With flavors**, `BASE_URL` and `IOS_PROVISIONING_PROFILE_BASE64` can also be
set per flavor by adding its name in capitals: `BASE_URL_DEV`,
`BASE_URL_STAGING`. A flavor without its own uses the plain one.

---

## Android — signing

1. Create the keystore and wire it into Gradle: `docs/GENERATE_JKS_FILE.md`.
   The workflow stops if `android/app/build.gradle.kts` does not read
   `key.properties`.
2. Base64 the keystore into `ANDROID_KEYSTORE_BASE64`:

   ```powershell
   [Convert]::ToBase64String([IO.File]::ReadAllBytes("android\app\my-release-key.jks")) | Out-File jks-base64.txt -NoNewline
   ```

   ```bash
   base64 -i android/app/my-release-key.jks | tr -d '\n' > jks-base64.txt
   ```

3. Copy the two passwords and the alias from `android/key.properties`.
4. Delete the text file.

## Android — Google Play upload (optional)

Without `PLAY_SERVICE_ACCOUNT_JSON` the workflow keeps the bundle as an
artifact, to upload by hand. With it, the bundle goes to the **internal
testing** track.

1. Upload the first bundle by hand (`docs/STORE_RELEASE.md`): the API answers
   "Package not found" for an app that has none.
2. [Google Cloud console](https://console.cloud.google.com) → a project →
   enable the **Google Play Android Developer API** → **IAM & Admin → Service
   Accounts → Create**. It needs no Cloud role.
3. On the account: **Keys → Add key → JSON**. The file's whole content is
   `PLAY_SERVICE_ACCOUNT_JSON`.
4. Play Console → **Users and permissions → Invite new user**: the service
   account's email, with this app and the permission to release to testing
   tracks. It can take a day to work.
5. Until the app has been published once, run the workflow with
   `release_status: draft`: Play refuses a completed release from it.

---

## iOS — signing certificate (.p12) without a Mac

Requires OpenSSL (e.g. installed at `C:\openssl` on Windows).

```bash
cd C:\openssl\<temp folder to store the output>

# 1. Private key
openssl genrsa -out <name_key>.key 2048

# 2. Certificate signing request (upload the .certSigningRequest at
#    developer.apple.com → Certificates → +)
openssl req -new -key <name_key>.key -out <name_app>.certSigningRequest -subj "/emailAddress=YOUR_EMAIL/CN=YOUR_NAME/C=YOUR_COUNTRY_CODE" -config C:\openssl\openssl.cnf

# (verify the CSR)
openssl req -in <name_app>.certSigningRequest -noout -subject

# 3. Download the issued .cer from Apple, convert it to PEM
openssl x509 -in <name>.cer -inform DER -out <name>.pem -outform PEM

# 4. Bundle key + cert into a .p12
openssl pkcs12 -export -inkey <key_name>.key -in <name>.pem -out <name>.p12 -password pass:YOUR_CHOSEN_PASSWORD

# ...or, if the runner rejects the p12, use legacy encryption:
openssl pkcs12 -export -inkey <key_name>.key -in <name>.pem -out <name>.p12 -password pass:YOUR_CHOSEN_PASSWORD -legacy

# (verify the p12)
openssl pkcs12 -info -in <p12file>.p12 -noout -password pass:YourExactPassword
```

Create the provisioning profile at developer.apple.com → Profiles, using the
same certificate and your app's bundle ID, then download it.

Base64-encode both files (PowerShell):

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("C:\path\to\<name>.p12")) | Out-File p12_base64.txt -NoNewline
[Convert]::ToBase64String([IO.File]::ReadAllBytes("C:\path\to\YourProfile.mobileprovision")) | Out-File profile_base64.txt -NoNewline
```

## iOS — extra steps for Firebase push (FCM)

Only needed when the project uses Firebase push notifications:

1. In developer.apple.com → Identifiers, enable the **Push Notifications**
   capability on the app's App ID, then regenerate the provisioning profile
   (a profile created before the capability was enabled won't include the
   `aps-environment` entitlement and codesigning will fail).
2. Upload your **APNs key** (.p8) in Firebase console → Project settings →
   Cloud Messaging.
3. `ios/Runner/Runner.entitlements` and `RunnerProfile.entitlements` are
   generated by moarch; the build_ipa workflow signs the archive with them.
4. Run `flutterfire configure` so `ios/Runner/GoogleService-Info.plist`
   exists — the workflow's "Register files in Xcode" step
   (`add_files_to_xcode.rb`) links it into the Xcode project.

---

## iOS — which certificate and profile for which build

`build_ipa.yml` asks for an export method when you run it. The `.p12` and the
`.mobileprovision` in the secrets have to match it:

| Export method | Certificate | Provisioning profile | Installs on |
|---|---|---|---|
| `development` | Apple Development | iOS App Development | the devices listed in the profile |
| `ad-hoc` | Apple Distribution | Ad Hoc | the devices listed in the profile, no Xcode needed |
| `app-store` | Apple Distribution | App Store Connect | TestFlight, then the App Store |

The steps above produce whichever certificate you pick on
developer.apple.com — choose **Apple Distribution** there for the last two.
One set of secrets holds one pair, so switching method means switching
secrets.

## iOS — TestFlight upload (optional)

With `app-store` and these three secrets, the workflow uploads the IPA to
TestFlight itself. Without them it only keeps the IPA as an artifact, to
upload with Transporter.

1. App Store Connect → **Users and Access → Integrations → App Store Connect
   API** → generate a key with the **App Manager** role.
2. Note its **Key ID** and the **Issuer ID** above the list:
   `APP_STORE_CONNECT_KEY_ID`, `APP_STORE_CONNECT_ISSUER_ID`.
3. Download `AuthKey_<id>.p8` (only once — Apple never shows it again) and
   base64 it into `APP_STORE_CONNECT_KEY_BASE64`:

   ```powershell
   [Convert]::ToBase64String([IO.File]::ReadAllBytes("AuthKey_<id>.p8")) | Out-File asc-key-base64.txt
   ```

The version and the build number come from `version:` in `pubspec.yaml`
(`1.2.0+14`). App Store Connect refuses a build number it has seen, so raise
it before every upload:

```bash
moarch release bump build    # 1.2.0+14 → 1.2.0+15, same version
moarch release bump patch    # 1.2.0+14 → 1.2.1+15
```

Commit the bump, then run the workflow.
{{sentry_steps}}''';
}
