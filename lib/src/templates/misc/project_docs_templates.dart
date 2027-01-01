import '../../utils/service_options.dart';
import '../../utils/state_management.dart';
import 'code_push_templates.dart';
import 'native_docs_templates.dart';
import 'readme_templates.dart';
import 'screenshot_templates.dart';
import 'store_release_templates.dart';
import 'zero_tap_docs_templates.dart';

/// What the generated project's documentation varies with: the stack and
/// every option that adds files a guide would describe.
///
/// `init` fills it from its checklist; the catalog fills it from
/// `ScaffoldContext`, so `moarch update` re-renders a guide for the project as
/// it is now.
class DocsOptions {
  /// Creates the options. Everything but the name and the stack is off.
  const DocsOptions({
    required this.projectName,
    required this.stateManagement,
    this.flavors = const [],
    this.withDio = false,
    this.withRouter = false,
    this.withAuthFeature = false,
    this.withFirebaseAuthFeature = false,
    this.withFirebase = false,
    this.withFirestore = false,
    this.withCrashlytics = false,
    this.withSentry = false,
    this.withRequestId = false,
    this.withAnalytics = false,
    this.withFirebaseNotifications = false,
    this.withNotifications = false,
    this.withLocalization = false,
    this.withEasyLocalization = false,
    this.withBiometric = false,
    this.withLlm = false,
    this.services = const {},
    this.withDarkTheme = false,
    this.withThemeMode = false,
    this.withMoAdapt = false,
    this.withWorkflows = false,
    this.withLocalCache = false,
    this.withSync = false,
    this.withOfflineGate = false,
    this.withDeepLinks = false,
    this.withMaintenanceGate = false,
    this.withUpdateGate = false,
    this.withMediaService = false,
    this.withUrlService = false,
    this.withDebouncer = false,
    this.withAppLifecycle = false,
    this.withPreferences = false,
    this.withAppleSignIn = false,
    this.withZeroTapSignIn = false,
    this.withApiClient = false,
    this.withMixpanel = false,
    this.withAppInfo = false,
    this.withAndroidWorkflow = false,
    this.withLandingSite = false,
    this.withStoreScreenshots = false,
    this.withCodePush = false,
  });

  /// Analytics events also go to Mixpanel.
  final bool withMixpanel;

  /// `app_info.dart` holds the app's name, addresses and store ids.
  final bool withAppInfo;

  /// The workflow that builds the app bundle for Google Play.
  final bool withAndroidWorkflow;

  /// `site/`: the landing page, the privacy policy and the terms.
  final bool withLandingSite;

  /// The Maestro flow and Fastlane lanes for store screenshots.
  final bool withStoreScreenshots;

  /// The Shorebird workflow.
  final bool withCodePush;

  /// The API client is generated from the API spec into `lib/core/api/`
  /// (`moarch api generate`).
  final bool withApiClient;

  /// The project's package name.
  final String projectName;

  /// Riverpod or bloc.
  final StateManagement stateManagement;

  /// The flavors in `flavorizr.yaml`; empty until `moarch create flavors`.
  final List<String> flavors;

  /// The project talks to a REST API through Dio.
  final bool withDio;

  /// GoRouter is set up.
  final bool withRouter;

  /// The auth feature was generated, against either backend.
  final bool withAuthFeature;

  /// The auth feature is the Firebase one (email/password and Google).
  final bool withFirebaseAuthFeature;

  /// Any Firebase product is installed.
  final bool withFirebase;

  /// Cloud Firestore is installed.
  final bool withFirestore;

  /// Crashlytics is installed.
  final bool withCrashlytics;

  /// Sentry is installed.
  final bool withSentry;

  /// Dio calls carry an `X-Request-ID` (`request_id.dart` exists).
  final bool withRequestId;

  /// `AnalyticsService` on Firebase Analytics was generated.
  final bool withAnalytics;

  /// FCM push notifications.
  final bool withFirebaseNotifications;

  /// Local notifications.
  final bool withNotifications;

  /// flutter_localizations with `.arb` files.
  final bool withLocalization;

  /// easy_localization with JSON files.
  final bool withEasyLocalization;

  /// Face ID / fingerprint unlock.
  final bool withBiometric;

  /// An on-device language model (`LlmService`).
  final bool withLlm;

  /// The `ServiceOptions` the project has, by catalog name.
  final Set<String> services;

  /// The palette has a dark half.
  final bool withDarkTheme;

  /// The light / dark / system choice is saved.
  final bool withThemeMode;

  /// The app scales with MoAdapt.
  final bool withMoAdapt;

  /// The GitHub Actions workflows.
  final bool withWorkflows;

  /// The offline-first cache.
  final bool withLocalCache;

  /// The offline write queue.
  final bool withSync;

  /// The offline screen over the app.
  final bool withOfflineGate;

  /// App Links and Universal Links.
  final bool withDeepLinks;

  /// The backend kill switch.
  final bool withMaintenanceGate;

  /// The backend minimum version.
  final bool withUpdateGate;

  /// Image and file pickers.
  final bool withMediaService;

  /// External links.
  final bool withUrlService;

  /// The debouncer.
  final bool withDebouncer;

  /// Foreground / background as streams.
  final bool withAppLifecycle;

  /// shared_preferences, loaded before runApp.
  final bool withPreferences;

  /// Sign in with Apple: always with Firebase auth, opt-in with REST.
  final bool withAppleSignIn;

  /// The REST auth feature restores the session on a new Android phone.
  final bool withZeroTapSignIn;

  /// Whether another service knows the app by its signing certificate.
  bool get withRegisteredFingerprint =>
      withDeepLinks || withFirebaseAuthFeature || withZeroTapSignIn;

  /// Whether the project is on bloc.
  bool get bloc => stateManagement.isBloc;

  /// Whether the project has any localization.
  bool get withAnyLocalization => withLocalization || withEasyLocalization;
}

/// One guide under `docs/`: where it is, what it answers, which projects get
/// it and, for the ones this file writes, how.
class ProjectDoc {
  /// Creates a guide entry.
  const ProjectDoc({
    required this.slug,
    required this.file,
    required this.title,
    required this.answers,
    required this.applies,
    this.render,
  });

  /// The catalog slug: `moarch update <slug>`.
  final String slug;

  /// The file name under `docs/`.
  final String file;

  /// The guide's title.
  final String title;

  /// One line for the README's guides table: what the guide answers.
  final String answers;

  /// Whether a project with these options has the guide.
  final bool Function(DocsOptions options) applies;

  /// The guide's source, or null for one another template writes (the
  /// checklists, the UI kit, the setup guides): those are only listed.
  final String Function(DocsOptions options)? render;

  /// Project-relative path.
  String get path => 'docs/$file';
}

/// The project's guides, and the topic guides this file writes.
abstract final class ProjectDocsTemplates {
  /// Every guide a generated project can have, in the order the README lists
  /// them. The ones with a `render` are written from here; the rest have their
  /// own catalog entries and are listed so the README links every guide.
  static final List<ProjectDoc> all = [
    ProjectDoc(
      slug: 'architecture-doc',
      file: 'ARCHITECTURE.md',
      title: 'Architecture',
      answers:
          'How a feature is put together, how the locator wires it, how errors '
          'reach the UI, and how to add one',
      applies: (_) => true,
      render: ReadmeTemplates.architectureDoc,
    ),
    ProjectDoc(
      slug: 'state-doc',
      file: 'STATE_MANAGEMENT.md',
      title: 'State management',
      answers: 'How a screen holds its state, step by step',
      applies: (_) => true,
      render: ReadmeTemplates.stateManagementDoc,
    ),
    ProjectDoc(
      slug: 'networking-doc',
      file: 'NETWORKING.md',
      title: 'Networking',
      answers:
          'The Dio client, endpoints, errors, the token refresh, retries and '
          'pagination',
      applies: (o) => o.withDio,
      render: networking,
    ),
    ProjectDoc(
      slug: 'auth-doc',
      file: 'AUTH.md',
      title: 'Authentication',
      answers: 'Sign-in, the session, its refresh, sign-out and the redirect',
      applies: (o) => o.withAuthFeature,
      render: auth,
    ),
    ProjectDoc(
      slug: 'routing-doc',
      file: 'ROUTING.md',
      title: 'Routing',
      answers: 'Routes, navigation, the auth redirect and adding a screen',
      applies: (o) => o.withRouter,
      render: routing,
    ),
    const ProjectDoc(
      slug: 'offline-doc',
      file: 'OFFLINE_FIRST.md',
      title: 'Offline-first',
      answers:
          'The cache, each feature\'s table, the read and write paths, and '
          'migrations',
      applies: _hasLocalCache,
    ),
    const ProjectDoc(
      slug: 'sync-setup',
      file: 'SYNC_SETUP.md',
      title: 'Offline sync setup',
      answers: 'How the write queue behaves, and the iOS background setup',
      applies: _hasSync,
    ),
    ProjectDoc(
      slug: 'theme-doc',
      file: 'THEME.md',
      title: 'Theme & UI',
      answers:
          'The palette, spacing and type, the theme, dark mode and the UI kit',
      applies: (_) => true,
      render: theme,
    ),
    ProjectDoc(
      slug: 'localization-doc',
      file: 'LOCALIZATION.md',
      title: 'Localization',
      answers: 'Where strings live, adding a key or a language',
      applies: (o) => o.withAnyLocalization,
      render: localization,
    ),
    ProjectDoc(
      slug: 'notifications-doc',
      file: 'NOTIFICATIONS.md',
      title: 'Notifications',
      answers: 'Local notifications and push: permissions, scheduling, topics',
      applies: (o) => o.withNotifications || o.withFirebaseNotifications,
      render: notifications,
    ),
    ProjectDoc(
      slug: 'services-doc',
      file: 'SERVICES.md',
      title: 'Services',
      answers: 'Every service under `lib/core/` and when to reach for it',
      applies: (_) => true,
      render: services,
    ),
    const ProjectDoc(
      slug: 'firebase-doc',
      file: 'FIREBASE_SETUP.md',
      title: 'Firebase setup',
      answers: 'The console and platform steps the Firebase code depends on',
      applies: _hasFirebase,
    ),
    const ProjectDoc(
      slug: 'deep-links-doc',
      file: 'DEEP_LINKS.md',
      title: 'Deep links',
      answers: 'The domain files and checks that make https links open the app',
      applies: _hasDeepLinks,
    ),
    const ProjectDoc(
      slug: 'native-doc',
      file: 'NATIVE.md',
      title: 'Native code',
      answers:
          'Calling Kotlin, Swift or a platform SDK: which tool, and an example '
          'of each',
      applies: _always,
      render: NativeDocsTemplates.guide,
    ),
    ProjectDoc(
      slug: 'testing-doc',
      file: 'TESTING.md',
      title: 'Testing',
      answers: 'What to test, generating tests, mocks and running them',
      applies: (_) => true,
      render: testing,
    ),
    ProjectDoc(
      slug: 'flavors-doc',
      file: 'FLAVORS.md',
      title: 'Flavors & environments',
      answers: 'Several builds of one app, and how they differ from `.env`',
      applies: (_) => true,
      render: ReadmeTemplates.flavorsDoc,
    ),
    ProjectDoc(
      slug: 'release-doc',
      file: 'BUILD_AND_RELEASE.md',
      title: 'Build & release',
      answers: 'Building each platform, CI/CD and the GitHub secrets',
      applies: (_) => true,
      render: ReadmeTemplates.buildAndReleaseDoc,
    ),
    ProjectDoc(
      slug: 'store-doc',
      file: 'STORE_RELEASE.md',
      title: 'Publishing to the stores',
      answers:
          'App Store Connect and Google Play, from the first upload to '
          'production',
      applies: (_) => true,
      render: StoreReleaseTemplates.doc,
    ),
    ProjectDoc(
      slug: 'screenshots-doc',
      file: 'SCREENSHOTS.md',
      title: 'Store screenshots',
      answers: 'Taking the store screenshots with Maestro and uploading them',
      applies: (o) => o.withStoreScreenshots,
      render: ScreenshotTemplates.doc,
    ),
    ProjectDoc(
      slug: 'code-push-doc',
      file: 'CODE_PUSH.md',
      title: 'Code push',
      answers: 'Sending a Dart fix without a store review, with Shorebird',
      applies: (o) => o.withCodePush,
      render: CodePushTemplates.doc,
    ),
    ProjectDoc(
      slug: 'standards-doc',
      file: 'CODE_STANDARDS.md',
      title: 'Code standards',
      answers: 'Naming, widgets, errors, and what to run before a commit',
      applies: (_) => true,
      render: ReadmeTemplates.codeStandardsDoc,
    ),
    const ProjectDoc(
      slug: 'ui-kit',
      file: 'UI_KIT.md',
      title: 'UI kit',
      answers: 'Every shared widget, what it takes and what it looks like',
      applies: _always,
    ),
    const ProjectDoc(
      slug: 'deploy-checklist',
      file: 'CHECKLIST_BEFORE_DEPLOYMENT.md',
      title: 'Deployment checklist',
      answers: 'What still needs doing before a release',
      applies: _always,
    ),
    const ProjectDoc(
      slug: 'security-checklist',
      file: 'SECURITY_BEFORE_DEPLOYMENT.md',
      title: 'Security checklist',
      answers: 'The security review, mapped to the OWASP Mobile Top 10',
      applies: _always,
    ),
    const ProjectDoc(
      slug: 'jks-doc',
      file: 'GENERATE_JKS_FILE.md',
      title: 'Android keystore',
      answers: 'Creating the Android signing keystore, and its base64',
      applies: _always,
    ),
    const ProjectDoc(
      slug: 'workflow-doc',
      file: 'STEPS_FOR_WORKFLOW.md',
      title: 'Workflow secrets',
      answers: 'Every GitHub secret the workflows need, produced step by step',
      applies: _always,
    ),
  ];

  /// The guides this file writes: what `init` and the catalog generate.
  static Iterable<ProjectDoc> get written =>
      all.where((doc) => doc.render != null);

  static bool _always(DocsOptions _) => true;
  static bool _hasLocalCache(DocsOptions o) => o.withLocalCache;
  static bool _hasSync(DocsOptions o) => o.withSync;
  static bool _hasFirebase(DocsOptions o) => o.withFirebase;
  static bool _hasDeepLinks(DocsOptions o) => o.withDeepLinks;

  /// The top of every guide: its title, the line pointing back at the README,
  /// and [inShort], the plain-words part for someone new to the topic (an
  /// everyday example, under 200 words). The technical part follows the rule.
  static String header(String title, String purpose, String inShort) =>
      '''
# $title

> Part of the [project guide](../README.md). $purpose

## In short

${inShort.trim()}

---
''';

  /// `docs/NETWORKING.md` — the REST stack, from the endpoint constant to the
  /// error the screen shows.
  static String networking(DocsOptions o) {
    final holder = o.bloc ? 'bloc' : 'notifier';
    final requestIds =
        '''
## Request IDs

Every call carries an `X-Request-ID`, shared by its retries. A moarch-py backend
logs every line of that request under it. When a call fails,
`AppException.requestId` holds it, and the error's log line shows it${o.withSentry ? ', as does its Sentry report (the `request_id` tag)' : ''}.

To find a failure on the server, search its logs for that ID.

''';
    final refresh = o.withAuthFeature && !o.withFirebaseAuthFeature
        ? '''
## The token refresh

Every request but the sign-in routes gets `Authorization: Bearer <access
token>`, read from `TokenStorage` (`core/security/secure_storage.dart`) as
the request leaves. When one comes back **401**:

1. the client calls `AuthRepository.refresh()`, which trades the stored
   refresh token for a new session;
2. it replays the original request once, with the new token;
3. if the server refuses the refresh token (a 4xx), the repository clears the
   session and says so on `sessionChanges` — the router then sends the user to
   sign in. A server that is down or a lost connection keeps the session.

Concurrent 401s share one refresh, so the refresh token is spent once. The
routes that never get a token or a retry are listed in `_kPublicEndpoints`
in `dio_client.dart`: add your API's other public routes there.
'''
        : '''
## Public routes and the Authorization header

`dio_client.dart` attaches the access token in `TokenStorage` to every
request except the routes listed in `_kPublicEndpoints`. Add your API's
sign-in routes there. There is no refresh flow without the auth feature: a
401 is a 401.
''';
    final paging =
        '''
## Lists that page

A repository returns `Paginated<T>` (`core/network/paginated.dart`): the items
and the key of the next page. Only the datasource knows if that key is a page
number, an offset or a cursor, so changing it touches one file.

```dart
Future<Paginated<OrderModel>> fetchOrders({Object? next}) => safeApiCall(
  apiCall: () async {
    final response = await _dio.get(
      ApiConstants.orders,
      queryParameters: {'page': next ?? 1, 'limit': 20},
    );
    return Paginated.fromPageJson(
      response.data as Map<String, dynamic>,
      (e) => OrderModel.fromJson(e! as Map<String, dynamic>),
    );
  },
);
```

`Paginated.fromPageJson`, `fromOffsetJson` and `fromCursorJson` read the usual
envelopes; edit their default keys to match yours. The state holds a
`PagedList<T>` (`core/utils/paged_list.dart`) and loads past the first page
through ${o.bloc ? '`PagedBlocMixin`' : '`PagedNotifierMixin`'}; the view draws it with
`AppPagedList`, `AppPagedGrid` or `AppPagedSliver`.
''';
    final apiClient = o.withApiClient
        ? '''
## The API client

The backend's endpoints are generated, not written: `lib/core/api/` is the
API client, built from the API spec in `api/` by

```bash
moarch api generate                      # from the spec already in api/
moarch api generate --from <path>        # copy a downloaded spec in first
```

Each tag of the spec becomes a client class (`OrdersClient`), each endpoint a
method, and each payload a freezed model. `Api` holds every client, over the one
`Dio`, so the calls get the same headers, retries and logging.

A feature on the API client uses those models directly, with no `data/models/`.
Its remote datasource wraps each call in `safeApiCall`:

```dart
Future<Order> getOrder({required int orderId}) {
  return safeApiCall(apiCall: () => _client.getOrder(orderId: orderId));
}
```

`moarch create feature orders` writes that datasource with one method per
endpoint of the `orders` tag (`--tag` picks another). When the backend changes,
regenerate: the command lists the endpoints you do not call yet, and the analyzer
points at calls that no longer match.

**Never edit `lib/core/api/`**: every run rewrites it. Commit the spec and the
client together; CI's `dart run swagger_parser --check` fails when they
differ. The paths of these calls live in the client, so `ApiConstants` only
holds the calls the spec does not describe.

'''
        : '';
    final offline = o.withLocalCache
        ? '''
## Offline

`ConnectivityService` (`core/services/connectivity_service.dart`) reports
online only when the API answers a `HEAD` to `BASE_URL` within 3 seconds, with
any status. Wifi behind a login page reads as offline. Requests still handle
`NetworkException`, since the connection can drop after the check. How the cache
answers while offline is `docs/OFFLINE_FIRST.md`.
'''
        : '''
## Offline

`ConnectivityService` (`core/services/connectivity_service.dart`), when the
project has it, reports online only when the API answers a `HEAD` to
`BASE_URL`, not merely when a network interface is up. A request made offline
fails with `NetworkException`; show its message.
''';
    return '''
${header('Networking', 'How the app talks to its REST API.', _networkingInShort(o))}
## The pieces

| File | What it does |
|---|---|
| `lib/config/env/app_env.dart` | `AppEnv.baseUrl`, compiled in from `BASE_URL` in `.env` |
| `lib/core/constants/api_constants.dart` | Every endpoint path, and the timeouts |
| `lib/core/network/dio_client.dart` | The one `Dio`: base URL, timeouts, the auth header, retries, logging |
${o.withRequestId ? '| `lib/core/network/request_id.dart` | The `X-Request-ID` each call carries |\n' : ''}| `lib/core/network/safe_api_call.dart` | Turns any failure into an `AppException` |
| `lib/core/errors/app_exception.dart` | The one error type the UI sees |
| `lib/core/network/paginated.dart` | A page of items and the key of the next one |

The client is registered once in `lib/config/di/external_module.dart` and
handed to each remote datasource, so nothing else builds a `Dio`.

## A request, start to finish

```dart
// data/datasources/order_remote_datasource.dart
Future<List<OrderModel>> fetchAll() => safeApiCall(
  apiCall: () async {
    final response = await _dio.get(ApiConstants.orders);
    return (response.data as List)
        .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
        .toList();
  },
);
```

1. **The path is a constant** in `ApiConstants`, never a string here.
   `moarch create feature` adds it above the `// moarch:endpoints` comment: keep
   that line.
2. **The datasource makes the call** and parses the JSON into the model.
3. **`safeApiCall` translates a failure**: no connection is a
   `NetworkException`, a 404 a `NotFoundException`, another status a
   `ServerException` with the server's `message`. Nothing above sees a
   `DioException`.
4. **The repository** passes the model up; the $holder shows
   `AppException.message` when it throws.

$apiClient${o.withRequestId ? requestIds : ''}## Retries and timeouts

- **A GET is sent again** by `dio_smart_retry`: twice after a 408, 429 or 5xx, once
  after a dropped connection.
- **A POST, PUT, PATCH or DELETE never is**: the server may have done the work, and
  a second one would be a second order. To retry one, have the backend accept an
  idempotency key first.
- **Timeouts** are `ApiConstants.connectTimeout` / `receiveTimeout`.

$refresh
$paging
$offline
## Adding an endpoint

1. Add the path to `ApiConstants`.
2. Add the call to the feature's remote datasource, wrapped in `safeApiCall`.
3. Add the method to the repository that the $holder calls.
4. Change `BASE_URL` per environment in `.env`, never in code. CI reads it
   from the `BASE_URL` GitHub secret.

In debug builds every request and response is logged through `AppLogger`;
release builds log nothing.
''';
  }

  /// `docs/AUTH.md` — the session, for whichever backend the auth feature
  /// was generated against.
  static String auth(DocsOptions o) {
    final holder = o.bloc ? 'AuthBloc' : 'AuthNotifier';
    final holderPath = o.bloc
        ? 'presentation/shared/auth_bloc.dart'
        : 'presentation/shared/auth_notifier.dart';
    final call = o.bloc
        ? 'context.read<AuthBloc>().add(const AuthLogoutRequested());'
        : 'ref.read(authNotifierProvider.notifier).logout();';
    final screenHolder = o.bloc ? 'bloc' : 'notifier';
    final cache = o.withLocalCache
        ? '\nStarting or ending a session also empties the offline cache '
              '(`LocalCache.clearAll()`), so the next account never sees the '
              'last one\'s data. Anything else that switches accounts calls it '
              'too.\n'
        : '';
    final redirect = o.withRouter
        ? '''
## The redirect

`authRedirect` (`lib/config/router/auth_redirect.dart`) runs on every
navigation and whenever the session changes. It is one function of the session
and the location, tested in `test/unit/config/router/`:

- signed out, on a route that is not in `AppRoutes.publicRoutes` → the login
  screen, with `?from=` carrying where the user was going;
- signed in, on the login or register screen → `from`, or home;
- signed in with an address not verified yet → the verify-email screen, until
  it is;
- while the session is still being restored → the splash screen.

So a screen never checks the session itself, and signing out from anywhere
lands on the login screen. Add a route that needs no account to
`AppRoutes.publicRoutes`.
'''
        : '';
    final backend = o.withFirebaseAuthFeature
        ? '''
## How it works — Firebase

| File | What it does |
|---|---|
| `data/datasources/auth_remote_datasource.dart` | FirebaseAuth: email/password, Google and Apple sign-in, password reset and change, verification, email change, sign-out, delete |
| `data/models/auth_user_model.dart` | The signed-in user, plus the Firestore profile document |
| `data/repositories/auth_repository.dart` | What the state holder calls |
| `$holderPath` | The session: who is signed in, logout, delete account |
| `presentation/{login,register,forgot_password,verify_email,account,change_password,change_email}/` | One folder per screen, with its own state and $screenHolder |

Firebase owns the session: it persists the user across launches and refreshes
its token on its own, so there is no token storage to manage. The session
follows `userChanges()`, which is why signing in on one screen updates every
other one.

Google and Apple sign-in need the console and platform steps in
`docs/FIREBASE_SETUP.md` (the SHA fingerprints, the iOS URL scheme, the Apple
provider and capability), and fail at runtime, not at build time, when one
is missing.

**Sign in with Apple** is there because App Store review requires it in an
app that offers Google sign-in. On iOS and macOS it is the native sheet; on
Android Firebase opens Apple's web flow. Deleting an account revokes the
Apple grant too (also an App Store requirement), which asks the user to
confirm with Apple once more.

**Password reset** — Firebase emails a link to its own reset page; the
forgot-password screen only asks for the address.

**Email verification** — a new account is sent the email at sign-up, and the
router holds it on the verify-email screen until the link is followed. The
verification happens in the browser and raises no auth event, so the screen's
"I've verified it" reloads the user to see it. Google and Apple accounts are
verified already.

**The account screen** — renames the user, opens the change-password and
change-email screens, signs out and deletes the account. Both changes ask for
the current password, so an account that only signed in with Google or Apple
(`hasPassword` is false) is not offered them. Firebase emails the new address a
link; opening it moves the account and ends the session, so the user signs in
again. Firebase has no "sign out everywhere" for an app to call: it takes the
Admin SDK (`revokeRefreshTokens`), so the screen does not show it.
'''
        : '''
## How it works — REST

| File | What it does |
|---|---|
| `data/datasources/auth_remote_datasource.dart` | `POST /auth/login`, `/auth/register`, `/auth/refresh`, `/auth/logout`, `/auth/logout/all`, `/auth/password/forgot`, `/auth/password/reset`, `/auth/password/change`, `/auth/email/verify`, `/auth/email/resend`, `/auth/email/change`, `/auth/email/change/confirm`${o.withAppleSignIn ? ', `/auth/apple`' : ''}, `GET`, `PATCH` and `DELETE /auth/me` |
| `data/models/auth_tokens_model.dart` | The access/refresh token pair, as the API sends it |
| `data/models/user_model.dart` | The signed-in user, as `GET /auth/me` returns it |
| `data/repositories/auth_repository.dart` | The session: tokens saved, refreshed and cleared |
| `$holderPath` | The session: who is signed in, logout, delete account |
| `presentation/{login,register,forgot_password,verify_email,account,change_password,change_email}/` | One folder per screen, with its own state and $screenHolder |
| `core/security/secure_storage.dart` | `TokenStorage`: the tokens, in the Keychain / Keystore |

The paths are in `ApiConstants` (`authLogin`, `authRegister`, `authRefresh`,
`authLogout`, `authLogoutAll`, `authAccount`, `authPasswordForgot`,
`authPasswordReset`, `authPasswordChange`, `authEmailVerify`,
`authEmailResend`, `authEmailChange`, `authEmailChangeConfirm`${o.withAppleSignIn ? ', `authApple`' : ''}). Change them, and the payload keys in the
datasource and the fields of `UserModel`, to match your API.

### The session

- **Sign in / register** — the API returns a token pair; the repository saves
  it in `TokenStorage`, then loads the user from `GET /auth/me`. If that call
  fails the tokens are removed again, so a half-started session never stays.
- **App start** — `isLoggedIn()` restores the session when a refresh token is
  stored and can still be exchanged for an access token.
- **Every request** — the Dio client attaches the access token and, on a 401,
  refreshes once and replays the request (`docs/NETWORKING.md`).
- **Sign out** — revokes the session on the backend (best effort) and always
  clears it locally, online or not.
- **Sign out everywhere** — `POST /auth/logout/all`, then clears the session.
  If the call fails the user stays signed in and is told, since their other
  devices still are.
- **Delete account** — `DELETE /auth/me`, then clears the session.
- **Rename** — `PATCH /auth/me` `{name}` returns the user.
- **Change password** — `POST /auth/password/change`
  `{current_password, new_password}`. The API ends the user's other sessions
  and keeps this one.
- **Change email** — `POST /auth/email/change` `{new_email, password}` emails a
  code to the new address, and `POST /auth/email/change/confirm` `{code}` moves
  the account to it.
- **No password** — `UserModel.hasPassword` is the API's `has_password`, true
  when it sends none. When it is false (Google or Apple only) the account
  screen offers neither change.
- **A wrong password or code** is a 400, never a 401: the Dio client answers a
  401 by refreshing the session.
- **Password reset** — `POST /auth/password/forgot` emails a code; the
  forgot-password screen then sends `{email, code, password}` to
  `/auth/password/reset`. The API should answer the first the same whether
  or not the address has an account.
- **Emailed codes** have `ApiConstants.emailCodeLength` digits (6), the same
  number as your API sends (`EMAIL_CODE_LENGTH` in moarch-py). So few digits
  can be guessed: the API has to limit the tries and expire each code.
- **Email verification** — `UserModel.emailVerified` is the API's
  `email_verified`, true when it sends none. A user whose address is not
  verified is held on the verify-email screen, which sends the emailed code to
  `POST /auth/email/verify` `{code}` and reads the user again.
  `POST /auth/email/resend` sends another code.${o.withAppleSignIn ? '''
- **Sign in with Apple** — the Apple sheet returns an identity token, which
  `POST /auth/apple` trades for a session like a login. **Your API verifies
  the token** against Apple's public keys
  (`https://appleid.apple.com/auth/keys`), checks its audience is your bundle
  id, and on the first sign-in stores the name, which Apple sends only then.
  On account deletion it has to revoke the Apple token too
  (`https://appleid.apple.com/auth/revoke`), as App Store review requires.
  iOS needs the Sign in with Apple capability (Xcode → Signing &
  Capabilities). Android has no native sheet: set `kAppleWebAuthentication`
  in the datasource to a Services ID and a redirect URL your backend serves.''' : ''}

Tokens only ever live in `TokenStorage`, never in `SharedPreferences` or in
state.
''';
    final zeroTap = o.withFirebaseAuthFeature
        ? ZeroTapDocsTemplates.firebase()
        : o.withZeroTapSignIn
        ? ZeroTapDocsTemplates.rest()
        : ZeroTapDocsTemplates.notGenerated();
    return '''
${header('Authentication', 'How a user signs in, and how the session is kept.', _authInShort(o))}
The auth feature lives in `lib/features/auth/`, built like any other feature
(`docs/ARCHITECTURE.md`). The login's $screenHolder calls the repository, the
repository announces the session on `sessionChanges`, and `$holder` follows
it${o.withRouter ? ', with the router behind it' : ''}. Ending the session goes through `$holder`:

```dart
$call
```
$backend$cache$redirect$zeroTap
## Changing it

- **A field on the user** → add it to the model, run `build_runner`.
- **Another sign-in method** → a datasource call, a repository method that
  starts the session the same way, and a ${o.bloc ? 'bloc event' : 'notifier method'} on the login screen through
  `runAction`.
- **Who may see a screen** → the redirect${o.withRouter ? ' and `AppRoutes.publicRoutes`' : ''}, never a check
  in the screen.
''';
  }

  /// `docs/ROUTING.md` — GoRouter as the project sets it up.
  static String routing(DocsOptions o) {
    final accountScreens = o.withAuthFeature
        ? '''

## The account screens

`AppRoutes.forgotPassword` is public, so it opens signed out.
`AppRoutes.verifyEmail` is where the redirect holds a signed-in user whose
address is not verified, and it leaves by itself once it is.
`AppRoutes.account` is the signed-in user's own screen, and opens
`AppRoutes.changePassword` and `AppRoutes.changeEmail`: push it from your
profile or settings. None needs a check in the screen.
'''
        : '';
    final target = o.bloc
        ? 'the screen\'s **page** (`<x>_page.dart`), which provides its bloc'
        : 'the screen\'s **view** (`<x>_view.dart`)';
    final router = o.bloc
        ? '`appRouter`, built once, with `rootNavigatorKey`'
        : '`routerProvider`, with `rootNavigatorKey`';
    final noContext = o.bloc
        ? '`appRouter.go(...)`'
        : '`ref.read(routerProvider).go(...)`';
    final auth = o.withAuthFeature
        ? '''
## The auth redirect

`authRedirect` runs on every navigation and whenever the session changes:
one `switch` over the session, tested in `test/unit/config/router/`. Signed out
on a route outside `AppRoutes.publicRoutes` sends the user to the login
screen with `?from=` set; signing in sends them back there. A screen never
checks the session itself. `docs/AUTH.md` has the full rules.
'''
        : '';
    final links = o.withDeepLinks
        ? '''
## Deep links

Any route can be opened from an https link, on a cold start. So a screen
loads from its path and query (`/orders/42`), never from `extra` or from
state the previous screen left behind. The platform setup is
`docs/DEEP_LINKS.md`.
'''
        : '''
## Passing data to a screen

Pass an id in the path (`/orders/:id`) and let the screen load the rest, rather
than a whole object through `extra`. Every screen then opens from its URL alone,
which a deep link, and the OS restoring the app, both need.
''';
    return '''
${header('Routing', 'How screens are reached and how navigation works.', _routingInShort(o))}
Routing is [go_router](https://pub.dev/packages/go_router):

| File | What it holds |
|---|---|
| `config/router/app_routes.dart` | `AppRoutes`: every path as a constant${o.withAuthFeature ? ', and `publicRoutes`' : ''} |
| `config/router/app_router.dart` | $router: the setup, and each feature's list put together |
${o.withAuthFeature ? '| `config/router/auth_redirect.dart` | `authRedirect`: who may see which route |\n' : ''}| `features/<f>/presentation/<f>_routes.dart` | The `GoRoute` of each screen of that feature |

## Navigating

```dart
context.go(AppRoutes.orders);            // replace the stack: tabs, after sign-in
context.push(AppRoutes.ordersCreate);    // on top: a detail, a form
context.pop();                           // back
```

Always use the `AppRoutes` constant, never a string. Outside the widget tree
(a notification tap, a service), navigate with $noContext.
$accountScreens
## Adding a screen

`moarch create feature orders` adds `AppRoutes.orders` and `ordersRoutes`;
`moarch create screen orders create` adds `AppRoutes.ordersCreate` and its
`GoRoute` to that list. Both write above the `// moarch:routes` comment in
each file: keep those lines. By hand:

1. Add the path to `AppRoutes`.
2. Add a `GoRoute` to the feature's routes, pointing at $target.

## A path with a parameter

The constant is the pattern the router matches. A helper beside it builds the
location, so no screen puts the string together:

```dart
// AppRoutes
static const ordersDetail = '/orders/:id';
static String ordersDetailOf(String id) => '/orders/\$id';

// ordersRoutes, below any fixed path such as /orders/create
GoRoute(
  path: AppRoutes.ordersDetail,
  builder: (context, state) =>
      OrdersDetail${o.bloc ? 'Page' : 'View'}(id: state.pathParameters['id']!),
),

// a tap
context.push(AppRoutes.ordersDetailOf(order.id));
```
$auth$links''';
  }

  /// `docs/THEME.md` — the palette, the theme built from it, and the kit.
  static String theme(DocsOptions o) {
    final dark = o.withDarkTheme
        ? '''
## Dark mode

`AppDesign` has a dark half of every role, and `AppTheme` builds a dark
`ThemeData` from it. A literal `Color` in a widget is a bug in one of the two
themes, so colors always come from the theme.${o.withThemeMode ? '''

Light / dark / system is the user's choice, saved across launches in
`core/services/theme_mode_service.dart`:

```dart
${o.bloc ? 'context.read<ThemeModeCubit>().setMode(ThemeMode.dark);' : 'ref.read(themeModeProvider.notifier).setMode(ThemeMode.dark);'}
```

Never set `themeMode` on `MaterialApp` by hand.''' : ''}
'''
        : '''
## Dark mode

This project has one theme. Add the dark half later with:

```bash
moarch create theme --dark
```
''';
    final adapt = o.withMoAdapt
        ? '''
## Scaling: MoAdapt

`MoAdapt` (`shared/widgets/mo_adapt.dart`) wraps the app and scales every size to
the screen, so a layout looks the same on a small phone and a large one. Write
the sizes from the design: there are no `.w` / `.h` / `.sp` helpers. The
reference size, and what it scales by, are set in `main.dart`.
'''
        : '';
    return '''
${header('Theme & UI', 'Where the look of the app is defined, and how screens use it.', _themeInShort)}
## Three layers

| Layer | Holds | Change it to |
|---|---|---|
| `AppDesign` | Raw values: palette, spacing, radii, opacities, motion | Re-skin the app |
| `AppTheme` | What Material and the theme extensions draw with | Change how a role is used |
| A widget's options | `variant`, `type`, `shape`, `size` | Change one place on one screen |

## One source for every value

`lib/core/constants/app_design.dart` (`AppDesign`) holds the design
tokens:

- **Color roles** — `primary`, `secondary`, `surface`, `onSurface`,
  `outline`, `error` and the surface containers. Set them to the brand
  palette; every widget reads the roles, never a hex value.
- **Spacing and padding** — `space4` … `space48`, `padding16`,
  `paddingPage`.
- **Radii, icon sizes, durations and curves** — `borderRadius12`,
  `iconMedium`, `duration300`, `curveStandard`.
- **Opacities** — `disabledOpacity`, `tonalOpacity` (the tint behind a tonal
  widget), `borderOpacity`.
- **Typography** — `displayFont` and `bodyFont`, and the text sizes.

`lib/config/theme/app_theme.dart` (`AppTheme`) builds the `ThemeData` from
those values: the `ColorScheme`, the text theme and every component theme
(buttons, inputs, cards, dialogs). Change a value in `AppDesign` and the
whole app follows.

## Fonts

Two families from Google Fonts come with the app, in `assets/fonts/`:
**Familjen Grotesk** (`AppDesign.displayFont`) for the display, headline and
large title roles, and **Figtree** (`AppDesign.bodyFont`) for all other text.
Each is one variable font file, so every `FontWeight` between its lightest and
boldest works. A character they lack falls back to the platform's font.

To change one: download the family from fonts.google.com, put its variable
`.ttf` and license in `assets/fonts/`, declare it under `flutter: fonts:` in
`pubspec.yaml`, and set its family name in `AppDesign`. For the
platform's own font, declare it as `static const String? bodyFont = null;`.

## Corners

One line in `AppDesign` sets how round the whole app is:

```dart
static const AppCorners corners = AppCorners.rounded;   // or .soft, or .square
```

The theme and every widget of the kit follow it. True circles stay round:
avatars, radios, and anything given `shape: …circle` on purpose. A single widget
overrides it with `shape: AppShape.square`.

## Rules for screens

- **No magic numbers.** Spacing, radii, durations come from `AppDesign`;
  text sizes from `Theme.of(context).textTheme` roles (`bodyMedium`,
  `titleLarge`), never a `fontSize`.
- **No hard-coded colors.** Read `Theme.of(context).colorScheme`.
- **One accent.** `primary` marks the screen's main action and selected or
  focused states — nothing decorative. Other actions use the secondary
  (tonal) or tertiary (outlined) button variants.

## Status colors and shadows

Success, warning, info and the shadows have no slot in `ColorScheme`, so they
are `ThemeExtension`s beside the theme (`app_status_colors.dart`,
`app_shadows.dart`) and follow it:

```dart
final color = context.statusColors.success;
final shadow = context.shadows.card; // or .overlay, for what covers the screen
```

## The kit's shared options

`lib/shared/widgets/app_variants.dart` holds the words every widget uses:

| Option | Values | What it sets |
|---|---|---|
| `AppVariant` | `primary`, `secondary`, `tertiary`, `danger` | The color role |
| `AppShape` | `square`, `rounded`, `pill` | The corners of one widget |
| `AppSize` | `small`, `medium`, `large` | Its scale |

`AppAccent.of(context, variant)` turns a variant into its theme color. A
widget whose third shape is a circle (`AppIconButtonShape`,
`AppLeadingIconShape`) keeps an enum of its own. How inputs behave — where the
label goes, the required marker, the default look of a field — is
`AppInputConfig.defaults`, and it touches nothing but inputs.

$dark
## The UI kit

`lib/shared/widgets/` is the kit: `AppButton`, `AppInput`, `AppAppBar`,
`AppToast`, `ErrorView`, `EmptyView` and the rest, all drawn from the theme.
Build screens from it before reaching for raw Material widgets.
`docs/UI_KIT.md` lists every widget; one the list has and the project does
not is added with:

```bash
moarch create widget <name>
```

A loading state is the screen itself, skeletonized: each screen has a
`<x>_skeleton.dart` drawing the same rows over placeholder data, and
`skeletonizer` turns it into bones.
$adapt''';
  }

  /// `docs/LOCALIZATION.md` — whichever of the two localization setups the
  /// project has.
  static String localization(DocsOptions o) {
    final language = o.bloc
        ? "context.read<LanguageCubit>().changeLanguage('pt');"
        : "ref.read(languageProvider.notifier).changeLanguage('pt');";
    final body = o.withEasyLocalization
        ? '''
## Where strings live

User-facing text lives in `assets/translations/<language>.json`
([easy_localization](https://pub.dev/packages/easy_localization)), one file
per language, and is read by key:

```dart
Text('login.title'.tr())
Text('orders.count'.plural(count))
Text('greeting'.tr(namedArgs: {'name': user.name}))
```

## Adding a key

Add it to **every** language file, with the same nesting. A key missing from
one file shows the raw key in that language — easy to miss in review.

## Adding a language

1. Add `assets/translations/<code>.json` with every key.
2. Add the `Locale` to `supportedLocales` in `main.dart`.
3. On iOS, add the language to `CFBundleLocalizations` in `Info.plist`.
4. Translate `AppTexts` too, as below.
'''
        : '''
## Where strings live

User-facing text lives in `lib/l10n/app_<language>.arb`
([flutter_localizations](https://docs.flutter.dev/ui/accessibility-and-internationalization/internationalization)),
one file per language. Flutter generates `AppLocalizations` from them:

```dart
final l10n = AppLocalizations.of(context)!;
Text(l10n.loginTitle);
Text(l10n.ordersCount(count));   // plurals and placeholders are declared in the .arb
```

## Adding a key

1. Add it to **every** `.arb` file (the English one carries the `@key`
   description and placeholders).
2. Regenerate the accessors:

   ```bash
   fvm flutter gen-l10n
   ```

A key missing from one file falls back to the template language, which is
easy to miss in review.

## Adding a language

1. Add `lib/l10n/app_<code>.arb` with every key.
2. Run `fvm flutter gen-l10n`; `supportedLocales` picks it up.
3. On iOS, add the language to `CFBundleLocalizations` in `Info.plist`.
4. Translate `AppTexts` too, as below.
''';
    return '''
${header('Localization', 'How the app is translated.', _localizationInShort)}
$body
## What the app says by itself

The words of the shared widgets, the validators and the errors ("Try again",
"This field is required", "No internet connection") are in
`lib/core/constants/app_texts.dart`, so `moarch update` can add one without
touching your translations. A widget reads `AppTexts.of(context)`, other code
`AppTexts.current`.

For another language, add a class like `PortugueseTexts` and its case in
`_in`. A text the class does not override stays in English.

## Moving hard-coded strings

```bash
moarch l10n extract --dry-run   # what would move
moarch l10n extract
```

It finds the strings in your screens, adds a key for each to every translation
file, and rewrites the screen to read it. The other languages get the same text,
for you to translate. A string it cannot move safely, such as one with a value
inside, is listed instead. The UI kit is left alone.${o.withLocalization ? ' Run `fvm flutter gen-l10n` afterwards.' : ''}

## Switching language

The selected locale is held by `core/services/language_service.dart` and
survives a restart:

```dart
$language
```

Dates, numbers and currencies go through `intl` with the current locale,
never a hand-written format.
''';
  }

  static const _foregroundShown = '''
- **Foreground messages** are shown through the local `NotificationService`:
  with the app open, Android shows no system notification at all, and iOS
  only for a message with a `notification` block.''';

  static const _foregroundLogged = '''
- **Foreground messages** are only logged: with the app open, Android shows
  no system notification. Show one yourself with
  `flutter_local_notifications` if foreground messages matter.''';

  /// `docs/NOTIFICATIONS.md` — local notifications, push, or both.
  static String notifications(DocsOptions o) {
    final local = o.withNotifications
        ? '''
## Local notifications

`NotificationService` (`core/services/notifications_service.dart`) wraps
`flutter_local_notifications`: the Android channels, the permission prompt
and scheduling.

```dart
final notifications = getIt<NotificationService>();
await notifications.requestPermissions();          // once, at a sensible moment
await notifications.show(id: 1, title: 'Saved', body: 'Your order is in.');
await notifications.scheduleAt(id: 2, title: 'Reminder', body: '…', scheduledDate: when);
await notifications.scheduleDailyAt(id: 3, title: '…', body: '…', hour: 9, minute: 0);
await notifications.cancel(2);
```

`init()` runs at startup in `main.dart`. Scheduled times are time-zone aware
(`timezone`), so a reminder at 09:00 stays at 09:00 across a daylight-saving
change. Give every notification a stable `id`: it is how one is replaced or
cancelled.

Ask for the permission when the user does something that needs it, and not on
first launch, where it is most often refused.
'''
        : '';
    final push = o.withFirebaseNotifications
        ? '''
## Push notifications (FCM)

`FirebaseNotificationsService`
(`core/services/firebase_notifications_service.dart`) wraps
`firebase_messaging`:

- **The device's address** — `getDeviceToken()` returns its Firebase
  Installation ID (FID), which replaced the FCM registration token. Send it to
  your backend after sign-in and every time `onRegistered` fires, even
  unchanged, so a lost record comes back.
- **The backend** puts it in the `fid` field of the HTTP v1 message, or
  `fids` in a recent Firebase Admin SDK. Keep tokens saved by an older version
  of the app in `token`: `fid` rejects them
  ([migration guide](https://firebase.google.com/docs/cloud-messaging/migrate/tokens-to-fids)).
- **The opt-in** for this is `firebase_messaging_installation_id_enabled` in
  `AndroidManifest.xml` and `FirebaseMessagingInstallationIdEnabled` in
  `Info.plist`; without them `register()` fails.
- **Signing out** must take the FID off the user, or the next person on that
  phone gets their notifications. With Firebase Auth the repository calls
  `unregister()` and removes it from the profile (`fcmTokens`); with a REST
  API the backend does it when it ends the session. On a bad
  connection the app gives up after five seconds, so also drop an FID from
  every other profile in your backend when a user registers it.
${o.withNotifications ? _foregroundShown : _foregroundLogged}
- **Background and terminated messages** go to a top-level handler
  (`FirebaseMessaging.onBackgroundMessage`). It runs in its own isolate, with
  none of the app's state: keep it to logging or a local write.
- **A tap that opens the app** arrives in `_onMessageOpened`, also for a cold
  start (`getInitialMessage`).
- **Topics** — `subscribeToTopic('news')` / `unsubscribeFromTopic`.

The console and platform side — the APNs key, the Push Notifications
capability, `Runner.entitlements` — is `docs/FIREBASE_SETUP.md`. Enable the
capability on the App ID **before** generating the provisioning profile, or
codesigning fails on a missing `aps-environment` entitlement.

When a notification tap opens the app, route to the screen by its path
(`docs/ROUTING.md`), so it works from a cold start.
'''
        : '';
    return '''
${header('Notifications', 'How the app notifies the user.', _notificationsInShort(o))}
${[local, push].where((part) => part.isNotEmpty).map((part) => '$part\n').join()}## Testing them

- Android: a notification needs the POST_NOTIFICATIONS permission from
  Android 13; deny it once and the app has to send the user to the settings.
- iOS: push does not reach the simulator from FCM — use a device. Local
  notifications work on both.
''';
  }

  /// `docs/SERVICES.md` — every service the project has, one row each.
  static String services(DocsOptions o) {
    final rows = <String>[
      '| `TokenStorage` | `core/security/secure_storage.dart` | The auth tokens, in the Keychain / Keystore. Never put a token anywhere else. |',
      '| `ValidationService` | `core/security/validation_service.dart` | Checks a value against an `InputType` (email, phone, password…) and returns it cleaned up. `AppInput` calls it. |',
      '| `PermissionService` | `core/services/permission_service.dart` | A permission as granted, denied or **blocked** — blocked being the one only the system settings can grant (`openSettings()`). |',
      if (o.withLocalCache || o.withOfflineGate || o.withSync || o.withDio)
        '| `ConnectivityService` | `core/services/connectivity_service.dart` | Online / offline as a stream${o.withDio ? ', checked against the API' : ''}, and `onReconnect` for what runs when the connection is back. |',
      if (o.withPreferences)
        '| `PreferencesService` | `core/services/preferences_service.dart` | Small non-secret settings (shared_preferences), loaded before `runApp` so they read synchronously. |',
      if (o.withThemeMode)
        '| Theme mode | `core/services/theme_mode_service.dart` | The saved light / dark / system choice (`docs/THEME.md`). |',
      if (o.withAnyLocalization)
        '| Language | `core/services/language_service.dart` | The selected locale (`docs/LOCALIZATION.md`). |',
      if (o.withMediaService)
        '| `MediaService` | `core/services/media_service.dart` | `pickImage`, `pickMultiImage`, `pickVideo`, `pickFiles`, with the permission handling around them. |',
      if (o.withUrlService)
        '| `UrlLauncherService` | `core/services/url_launcher_service.dart` | Opens a link externally or in an in-app web view. |',
      if (o.withDebouncer)
        '| `DebouncerService` | `core/services/debouncer_service.dart` | `run(action)` fires only once input pauses — a search field, a slider. Dispose it with the screen. |',
      if (o.withAppLifecycle)
        '| `AppLifecycleService` | `core/services/app_lifecycle_service.dart` | Foreground / background as streams. `resumed` carries how long the app was away, for refreshing stale data on return. |',
      if (o.withBiometric)
        '| `BiometricService` | `core/security/biometric_service.dart` | Face ID / fingerprint: `canAuthenticate()`, then `authenticate()`. |',
      for (final option in ServiceOptions.all)
        if (o.services.contains(option.name))
          '| `${option.title}` | `${option.path.substring('lib/'.length)}` | ${option.docs} |',
      if (o.withAnalytics)
        '| `AnalyticsService` | `core/services/analytics_service.dart` | `logEvent`, `setUser` and screen views, to Firebase${o.withMixpanel ? ' and Mixpanel (`MIXPANEL_TOKEN` at build time)' : ''}. `AnalyticsConsent` holds the user\'s answer. |',
      if (o.withAppInfo)
        '| `AppInfo` | `core/constants/app_info.dart` | The support email, the privacy and terms addresses, the store ids: `getIt<AppInfo>()`. Fill it in before a release. |',
      if (o.withLlm)
        '| `LlmService` | `core/services/llm_service.dart` | An on-device model (Gemma 4 E2B): `isInstalled()`, `install(onProgress:)` once (~2.6 GB), then `openChat()` and `reply(chat, text)`. Android API 30+, arm64; iOS needs the `com.apple.developer.kernel.increased-memory-limit` entitlement. |',
      if (o.withNotifications)
        '| `NotificationService` | `core/services/notifications_service.dart` | Local notifications (`docs/NOTIFICATIONS.md`). |',
      if (o.withFirebaseNotifications)
        '| `FirebaseNotificationsService` | `core/services/firebase_notifications_service.dart` | Push notifications (`docs/NOTIFICATIONS.md`). |',
    ];
    final gates = [
      if (o.withOfflineGate)
        '- **Offline screen** — `OfflineGate` (`shared/widgets/offline_gate.dart`) '
            'covers the app while there is no connection and keeps it mounted '
            'underneath, so nothing reloads when it comes back. Screens never '
            'check the connection to show one themselves.',
      if (o.withMaintenanceGate)
        '- **Maintenance gate** — `MaintenanceGate` replaces the app with a '
            'maintenance screen while the backend says so${o.withDio
                ? ' (`ApiConstants.configMaintenance`)'
                : o.withFirestore
                ? ' (a Firestore document, live)'
                : ''}. '
            'The message comes from the backend, so whoever turns the app off '
            'can say why without a release.',
      if (o.withUpdateGate)
        '- **Update gate** — `UpdateGate` compares the installed version with '
            'the backend\'s `min_version`, at launch and on every return to '
            'the foreground, and points at the store when it is too old. '
            'Below `latest_version` it only suggests the update, once per '
            'version.',
      if (o.withAnalytics)
        '- **Analytics consent** — `AnalyticsConsentGate` asks once, over the '
            'app. Nothing is collected before a yes. Put '
            '`AnalyticsConsentSwitch` in the settings screen, so the answer '
            'can change.',
    ];
    return '''
${header('Services', 'The shared services under `lib/core/` and when to use each.', _servicesInShort)}
Services live under `lib/core/`, hold no screen state, and are registered in
`lib/config/di/core_module.dart`. ${o.bloc ? 'A bloc gets it through its constructor, from `presentation_module.dart`.' : 'A notifier reads it in `build()`.'}

| Service | File | What it is for |
|---|---|---|
${rows.join('\n')}
${gates.isEmpty ? '' : '\n## App-wide gates\n\nWrapped around the app in `main.dart`:\n\n${gates.join('\n')}\n'}
## Adding a service

1. Write it in `lib/core/services/` (or `core/security/` for anything
   holding a secret). No Flutter widgets, no feature imports.
2. Register it in `core_module.dart` with `registerLazySingleton`.
3. Read it with `getIt<YourService>()`. A test replaces it with a mock in
   the locator.

Logging goes through `AppLogger` (`core/utils/app_logger.dart`)${o.withCrashlytics ? ', which also\nforwards errors to Crashlytics' : ''}${o.withSentry ? '${o.withCrashlytics ? ' and' : ', which also\nforwards'} its records to Sentry as breadcrumbs' : ''}; never `print`.
${o.withSentry ? '''

Sentry can also collect **feedback from users**: show `SentryFeedbackForm`, a
screen of the SDK, from the settings
([docs](https://docs.sentry.io/platforms/dart/guides/flutter/user-feedback/)).
''' : ''}''';
  }

  /// `docs/TESTING.md` — what is tested, and how to generate the bulk of it.
  static String testing(DocsOptions o) {
    final holder = o.bloc ? 'bloc' : 'notifier';
    final unitExample = o.bloc
        ? '''
```dart
blocTest<OrdersBloc, OrdersState>(
  'loads the orders',
  build: () {
    when(() => repository.fetchAll()).thenAnswer((_) async => [order]);
    return OrdersBloc(repository);
  },
  act: (bloc) => bloc.add(const OrdersStarted()),
  expect: () => [
    isA<OrdersState>().having((s) => s.status, 'status', AppStatus.loading),
    isA<OrdersState>().having((s) => s.items, 'items', [order]),
  ],
);
```
'''
        : '''
```dart
test('loads the orders', () async {
  when(() => repository.fetchAll()).thenAnswer((_) async => [order]);
  getIt.registerSingleton<OrderRepository>(repository);

  final container = ProviderContainer();
  addTearDown(container.dispose);

  final state = await container.read(ordersNotifierProvider.future);
  expect(state.items, [order]);
});
```
''';
    return '''
${header('Testing', 'What is tested, and how to write and run the tests.', _testingInShort(o))}
## Running them

```bash
fvm flutter test                       # everything
fvm flutter test test/unit             # the fast ones
fvm flutter test --coverage            # writes coverage/lcov.info
```

## What to test

| Layer | Test | Mocks |
|---|---|---|
| The $holder | Every action: the loading state, the success state, the `AppException` path | the repository |
| The repository | The decisions it makes${o.withLocalCache ? ' — remote or cache, what it saves' : ''} | the datasources |
| A remote datasource | Integration: the real endpoint answers with what the model parses | nothing |
| A widget | What it draws for each state | the $holder's state |

Mocks are [mocktail](https://pub.dev/packages/mocktail), with no code generation.

## Generating them

Once a feature has real methods:

```bash
moarch create tests            # every feature
moarch create tests orders     # one feature
```

This reads the code and writes:

- a unit test per $holder under `test/unit/features/` — every dependency
  mocked, a success and an error test per ${o.bloc ? 'event' : 'method'};
- an integration test per GET endpoint a remote datasource calls, under
  `test/integration/features/`, against the real API (`BASE_URL` in `.env`).

Re-run it as the code grows. A generated file starts with a
`GENERATED BY moarch` line; delete that line and the generator leaves the file
to you.

## A unit test by hand
$unitExample${o.withLocalCache ? '''
## The database

Drift runs in memory in a test, so a local datasource is tested against the
real SQL:

```dart
final db = AppDatabase(NativeDatabase.memory());   // package:drift/native.dart
addTearDown(db.close);
```

`fvm dart run drift_dev make-migrations` also writes a test per schema
version under `test/drift/`, checking each migration step
(`docs/OFFLINE_FIRST.md`).
''' : ''}
${o.withWorkflows ? '''## In CI

The CI workflow (`.github/workflows/unified_workflow.yml`) runs every test
outside `test/integration/` on every push and pull request and fails the
build on a failure. The integration tests run after it, against the API in the
`BASE_URL` secret, and are allowed to fail (`continue-on-error`), since a
flaky backend should not block a merge. Remove that line once the API is
reliable enough to gate on.
''' : '''## In CI

There are no workflows in this project yet. When you add one, run every test
outside `test/integration/` as a gate and the integration tests separately, against a
reachable `BASE_URL`.
'''}''';
  }

  static String _networkingInShort(DocsOptions o) => '''
The data of this app lives on a server. Networking is the code that asks the
server for it, and copes when the answer is bad or never comes.

**An example: loading the orders.**

1. The app asks the server: "GET /orders".
2. One client, `Dio`, sends every question. It adds the server's address and the
   user's pass, and tries again if a question like this one gets lost.
3. The server answers with text, which becomes a list of `OrderModel`.
4. In a tunnel, no answer comes. That becomes one clear error, `AppException`,
   with a message the screen can show.

So the screens never deal with the network. They get a list, or a message.

The server's address is `BASE_URL` in `.env`. It is the first thing to check when
nothing loads.
''';

  static String _authInShort(DocsOptions o) =>
      '''
Signing in is like getting a wristband at a festival. You prove who you are once,
at the entrance. After that, you show the wristband.

**An example: Ana signs in.**

1. Ana types an email and a password. ${o.withFirebaseAuthFeature ? 'Firebase' : 'The server'} checks them.
2. The app gets a wristband, a **token**, and keeps it in the phone's safe
   (Keychain / Keystore). It never keeps the password.
3. Every request shows the token, so the server knows it is Ana.
4. A token stops working after a while. The app swaps it for a new one by itself,
   and Ana notices nothing.
5. Ana signs out. The token is thrown away${o.withLocalCache ? ', and so is the data kept on the phone' : ''}.

"Somebody is signed in, and it is Ana" is called the **session**. Screens do not
check it themselves${o.withRouter ? ': the router sends anyone without a session to the login' : ''}.
''';

  static String _routingInShort(DocsOptions o) =>
      '''
Every screen has an address, like a page on a website: `/orders` is the list,
`/orders/42` is one order. The router is the map from addresses to screens.

**An example: opening an order.**

1. The user taps order 42. The app goes to `/orders/42`.
2. The router finds the screen for that address and opens it on top.
3. That screen reads the 42 from its address and loads the order.
4. The user taps back, and the list is still there.

Two ways to move:

- **push** puts a screen on top, and back returns. For a detail or a form.
- **go** replaces what was there. For tabs${o.withAuthFeature ? ', and after signing in' : ''}.

`moarch create screen orders create` adds a screen and its address for you.
''';

  static const _themeInShort = '''
The look of the whole app comes from one file, `app_design.dart`: its colors,
corners, spacing and fonts.

**An example: making the app yours.**

1. Change `primary` to your brand's color. Every main button, selected tab and
   progress bar changes with it.
2. Set `corners` to `square`. Cards, inputs and dialogs follow.
3. One button must look dangerous. Give that one button
   `variant: AppVariant.danger`, and nothing else moves.

So do not write a color or a size inside a screen. Take it from the theme. If you
type `Color(0xFF…)` in a screen, that spot stays behind the next time the look
changes.

The ready-made buttons, inputs and cards are called the **kit**. Look there
before you build your own: `docs/UI_KIT.md`.
''';

  static const _localizationInShort = '''
The app speaks more than one language. To do that, screens do not hold the words
themselves. They hold a name for each text, and a file per language holds the
words.

**An example: a "Sign in" button.**

| | English file | Portuguese file |
|---|---|---|
| `loginTitle` | Sign in | Entrar |

The button asks for `loginTitle`. On a Portuguese phone it reads "Entrar".

- **A new text?** Add its name and its words to **every** language file.
- **A new language?** Copy one file and translate it.
- **Already wrote the words inside the screens?** `moarch l10n extract` moves
  them out for you.
''';

  static String _notificationsInShort(DocsOptions o) {
    final kinds = [
      if (o.withNotifications)
        '- **Local**: the phone reminds the user by itself. *"Take your pill at '
            '9:00."* No\n  internet needed.',
      if (o.withFirebaseNotifications)
        '- **Push**: your server sends it, through Google and Apple. *"Your '
            'order is on its\n  way."*',
    ];
    final example = o.withFirebaseNotifications
        ? '''

**An example: an order is shipped.**

1. After Ana signs in, the app tells your server the address of this phone.
2. The order ships. The server sends the message to that address.
3. Ana taps it, and the app opens on the order.
4. Ana signs out. The address is removed, so the next person on this phone does
   not get Ana's messages.
'''
        : '';
    return '''
A notification is the message that appears on the phone while the app is closed.
${kinds.length == 2 ? 'This app can show two kinds:' : 'This app shows this kind:'}
${kinds.isEmpty ? '' : '\n${kinds.join('\n')}\n'}
${kinds.length == 2 ? 'Both need' : 'It needs'} the user's permission. Ask when it makes sense to them, such as when
they set their first reminder. Someone asked on the first launch often says no,
and then only the phone's settings can change it.
$example''';
  }

  static const _servicesInShort = '''
A service does one job that many screens need, so the job is written once.

**An example: picking a photo.**

The profile screen and the chat both let the user choose a photo. That means
asking for permission, opening the gallery and coping with a "no". Instead of
writing it twice, both call the same service. If the phone's rules change, you
fix it in one place.

To use one, ask for it by name:

```dart
final permissions = getIt<PermissionService>();
```

`getIt` is the app's reception desk. You say what you need, and it hands you the
one everybody shares.

Before you write something like "check the connection" or "save a setting", look
in the table below. It may be there already.
''';

  static String _testingInShort(DocsOptions o) =>
      '''
A test is a small program that uses your code and checks the result. It tells you
within seconds when a change broke something that worked yesterday.

**An example: testing the orders screen without a server.**

1. The test makes a pretend repository, a **mock**, that always answers with one
   order.
2. It asks the ${o.bloc ? 'bloc' : 'notifier'} to load.
3. It checks that the state now holds that one order.
4. Then the pretend repository fails, and the test checks that an error message
   appears.

There are two kinds here:

- **Unit tests** use mocks. They are fast, so run them all the time.
- **Integration tests** call the real server, to check that it still answers.

You do not start from nothing: `moarch create tests orders` writes both kinds
from your code.
''';
}
