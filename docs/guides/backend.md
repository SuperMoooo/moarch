# Backend

REST, Firebase, the API client, errors and input validation.

## Dio or Firebase

The backend you pick in the first checklist decides what the data layer is made
of. Nothing else about the architecture moves: the same layers, the same class
names, the same `AppException` reaching the same `AppAsyncView`.

| | Dio | Firebase |
| --- | --- | --- |
| datasource holds | `final Dio _dio;` | `final FirebaseFirestore _firestore;` |
| calls go through | `safeApiCall` | `safeFirebaseCall` / `safeFirebaseStream` |
| model `id` | `int` | `String` — a document id |
| model shape | freezed + json_serializable | plus `fromDoc`, an id kept out of the body, and dates stored as `Timestamp` |
| errors mapped by | `AppException.fromDioError` | `fromFirebaseError` + `fromFirebaseAuthError` |
| auth feature | tokens in secure storage, refresh interceptor, the user from `GET /auth/me`; Sign in with Apple opt-in | Firebase Auth, email/password, Google and Apple |

`moarch create feature <name>` follows the same choice. In a Firestore project
the datasource comes out with `fetchAll` / `fetchOne` / `watchAll` /
`create` / `save` / `delete` over one collection; in a project with **both**
backends installed, the layer checklist asks which one this feature talks to.

**A Firestore feature is live end to end.** `watchAll` is not left on the
datasource for you to wire up: the repository exposes it, the notifier
subscribes to it in `build()` and the view draws the state — so the screen
redraws whenever the collection changes, on this device or another, with no
pull-to-refresh and no `invalidate` anywhere. One subscription serves both the
first frame and every change after it (taking `.first` for the initial load and
then listening would register the query twice — twice the billed reads), and
Riverpod cancels it with the provider. Writes don't touch the list either:
Firestore applies them to the local cache before the server confirms, and the
subscription re-emits. The REST feature is unchanged — a `Future`, and a `TODO`
where the fetch goes.

Both auth features come with **password reset** and **email verification**: a
forgot-password screen (Firebase emails a link to its page; REST emails a code
to `POST /auth/password/forgot`, then sets the new password at
`/auth/password/reset`), and a verify-email screen the router holds a signed-in
user on until the address is verified (REST reads `email_verified` off
`GET /auth/me`, true when the API sends none). Login, register and both of these are finished screens, each in
its own folder under `presentation/`.

**Sign in with Apple** is in the Firebase auth feature always — App Store review
requires it in an app that offers Google sign-in — through FirebaseAuth's
`AppleAuthProvider`, and deleting the account revokes the Apple grant, which
review also requires. The REST feature gets it from the **Sign in with Apple**
checklist option: `sign_in_with_apple` returns Apple's identity token and
`POST /auth/apple` trades it for a session; your backend verifies the token.
Either way `Runner.entitlements` declares the capability.

**Sign in with Google** for the REST feature is the **Sign in with Google**
checklist option: `google_sign_in` returns Google's ID token and
`POST /auth/google` `{id_token}` trades it for a session; your backend checks
it was issued to one of your client ids. Set `kGoogleServerClientId` (the web
client id) and `kGoogleIosClientId` in `auth_remote_datasource.dart`; `init`
adds `GIDClientID` and the URL scheme to `Info.plist` as placeholders, which
`moarch doctor --fix` finishes. A project gets it later by adding
`google_sign_in` to the pubspec and running `moarch update auth`.

**Zero-tap sign-in on a new Android phone** is a checklist option for the REST
feature, on by default. From April 2027
[Google Play requires it](https://support.google.com/googleplay/android-developer/answer/17492799)
of every app with sign-in, except permanently private ones. The app keeps a
**restore key** (Android's Restore Credentials, in a small Kotlin class under
`android/`) that moves to the user's next phone and signs them in there on the
first launch. Your backend needs four endpoints, which `docs/AUTH.md`
describes; until it has them, sign-in works as before. Firebase Authentication is due to get
the same built in, so that feature only needs an upgrade.

**Errors from the API** reach the app as an `AppException` with the server's
`message` and its `code` (`account_locked`, `invalid_credentials`,
`weak_password`…), read from `{"error": {"code", "message"}}` (the
[moarch-py](https://pypi.org/project/moarch-py/) shape) or a flat
`{"message", "code"}`. Branch on `code`, never on the wording; 401, 403 and 423
arrive as an `AuthException`. The paths and bodies of the auth feature and of
the integrity, report & block, purchases and realtime services match what a
moarch-py backend serves.

Selecting **Firebase Auth** together with the auth feature generates it against
Firebase instead of REST: email/password, Google and Apple sign-in, password
reset, email verification, account deletion, and a session restored from
`authStateChanges()` rather than from a stored refresh token. With Firestore also selected it keeps a `users/{uid}`
profile document in step with the account. Dio is not pulled in for it, and no
tokens are stored — Firebase persists the session itself.

Google sign-in needs work outside Dart that nothing in the build will remind you
about, so `init` writes **`docs/FIREBASE_SETUP.md`** with all of it: enabling the
providers, the Android SHA-1/SHA-256 fingerprints, and the two iOS `Info.plist`
keys (`GIDClientID` and the `REVERSED_CLIENT_ID` URL scheme). Those two are
written into `Info.plist` for you when `GoogleService-Info.plist` already exists;
otherwise placeholders go in and `moarch doctor --fix` copies the real values
across once `flutterfire configure` has run.

## An API client from the backend's spec

A backend that publishes an OpenAPI spec — a [moarch-py](https://pypi.org/project/moarch-py/)
or any FastAPI app serves one at `/openapi.json` — does not need its calls
written by hand. In a Dio project, download the spec and pass the file:

```bash
curl -o openapi.json http://localhost:8000/openapi.json
moarch api generate --from openapi.json
```

copies the spec to `api/openapi.json` and builds the **API client** in
`lib/core/api/` with [swagger_parser](https://pub.dev/packages/swagger_parser):
one client class per tag of the spec, one method per endpoint, and every
payload as a freezed **API model** with the spec's own JSON keys. `Api` holds
the clients and is registered over the app's one `Dio`, so the calls get its
auth header, retries and request IDs. Run `moarch api generate` again whenever
the backend changes; with no `--from` it rebuilds from the spec in `api/`.

The first run sets the project up: `swagger_parser.yaml`, swagger_parser as a
dev dependency, a `build.yaml` target that keeps the app's snake_case renaming
away from the API models, `Api` in `data_module.dart`, and — where moarch wrote
them and nobody edited them — the networking guide, `AGENTS.md`, the Claude
Code settings, the CI workflow and a `moarch-api` skill. An edited file is
left alone, with the `moarch update <name> --diff` that shows the change.

`moarch create feature orders` then writes the feature over the spec's
`orders` tag (`--tag` picks another): a remote datasource with one method per
endpoint, each the client's own call inside `safeApiCall`, and a repository
whose `fetchAll()` loads the tag's list. The feature has no `data/models/`: the
API models are its models, with no copy and no mapping. Later runs of
`api generate` never touch a feature; they list the endpoints its datasource
does not call yet.

`lib/core/api/` is rewritten on every run, so it is never edited: commit it
with the spec, and CI's `dart run swagger_parser --check` fails when the two
differ. Offline-first features, the REST auth feature and integration tests
from `create tests` stay on hand-written Dio calls for now. Why the client is
one shared folder rather than split into features is
[ADR 0002](../adr/0002-api-client-in-one-shared-folder.md).

## Input validation

`core/security/validation_service.dart` checks a value against an `InputType`
(email, url, phone, password, username, number, creditCard, cardExpiry, cvv,
filePath, text) and hands back the cleaned form. It is what `AppInput` calls, and
what `AppInputFormat` maps onto.

It deliberately does **not** blocklist SQL keywords and does **not** HTML-escape
what it returns: `O'Brien` is a name, `Create the report` is a note, and escaping
on the way in is how `Tom & Jerry` ends up stored as `Tom &amp; Jerry`. Injection
belongs to parameterised queries on the server; escaping belongs to
`ValidationService.escapeHtml` at the point you build HTML. What it does enforce
is scoped: shape per type, control characters stripped everywhere, markup in free
text, path traversal in a file path, and an http/https allowlist on a URL.

The password rule is one assignment at startup:

```dart
ValidationService.passwordPolicy = PasswordPolicy.lengthOnly;      // 12+ chars
ValidationService.passwordPolicy = const PasswordPolicy(minLength: 8);
```

## Request IDs and error reporting

With Dio, every call carries an `X-Request-ID`
(`lib/core/network/request_id.dart`), set once so that a call's retries share
it. A [moarch-py](https://pypi.org/project/moarch-py/) backend logs every line
of the request under that ID and returns it; a failed call's `AppException`
holds it as `requestId`, and its log line shows it.

Tick **Error reporting (Sentry)** and errors go to Sentry from release builds,
when the DSN is given at build time (`--dart-define=SENTRY_DSN=https://…`; an
empty DSN turns it off). No Firebase needed. The two error handlers in
`main.dart` and every `AppException` report to it, a Dio failure tagged with
its `request_id`; `AppLogger` records become breadcrumbs; and with Dio,
`sentry_dio` makes each call a span whose trace headers the backend continues.
It can sit beside Crashlytics. A project that adds `sentry_flutter` (and
`sentry_dio`) later gets it with `moarch update main exception logger dio-client`.

## Models

A feature has one data type, and it is a **freezed** class: the model. There is
no separate entity — `data/models/<x>_model.dart` is freezed + json_serializable,
the repository hands it to the state layer as it is, and the screens draw it.
Every field is declared once. Run `fvm dart run build_runner build` after
editing one.

There is no domain layer either. A feature is `data/` (datasources, models,
repository) and `presentation/`, and the dependencies point one way:
`presentation → data`. The repository is one concrete class,
`data/repositories/<x>_repository.dart`, with no interface in front of it and
no `_impl` behind it — a test mocks the class itself, which mocktail does as
readily as an interface. The trade is that a change to a payload's shape
reaches the screens that read it, where an entity layer would have absorbed it
in a mapping.

A model shared by several features — an address, a money amount — belongs in
`lib/core/`, not in whichever feature happened to need it first.

Equality is freezed's, which covers every field. The hand-written `==` this
replaced was keyed on `id` alone, and a multi-step create form builds drafts
that all share an empty id — so every draft compared equal, `Bloc.emit`
short-circuited, and the form quietly lost what had been typed into it.
`copyWith` improves too: freezed's can set a nullable field back to `null`,
which `?? this.x` cannot.

`.empty()` is not something freezed writes, so moarch still does.

## From a JSON sample

Hand `create model` a sample of the payload the API actually returns and the
fields are inferred instead of left as TODOs:

```bash
moarch create model orders order --from-json sample.json
```

```dart
// from {"id": 7, "customer_name": "Ana", "total": 12.5,
//       "created_at": "2026-08-01T10:30:00Z", "tags": ["vip"]}
required int id,
@JsonKey(name: 'customer_name') required String customerName,
required double total,
@JsonKey(name: 'created_at') required DateTime createdAt,
required List<String> tags,     // homogeneous lists keep their element type
```

A key that differs from the Dart name is stated once as a `@JsonKey`, and
json_serializable owns both directions. A top-level JSON *list* is sampled at
its first element — the common shape of a list endpoint's response. A `null` in
the sample can only type as `dynamic` (a null says nothing about its type), and
the command calls those fields out so you can tighten them.

On a Firestore project, add `--doc` when the sample is a document:

```bash
moarch create model works fatura --from-json doc-sample.json --doc
```

That adds `fromDoc` and a `String id` — **including one the sample does not
have**, since a document's id is its name rather than a field of its data. An
`id` the sample typed as something other than `String` is retyped, because
`doc.id` always is one. Without `--doc` you get the nested-value shape, for a
map that lives inside someone else's document.

`--doc` marks a Firestore document root on a `--from-json` model. It
adds `fromDoc` and keeps the id out of the body, since `add()` assigns it after
the write. Leave it off for a value object nested inside a document: one can
carry an `id` of its own and still be a plain map. Either way, on a Firestore
project every `DateTime` gets a `@TimestampConverter()`, because a nested map
lives inside a document just the same — so dates stay sortable and queryable
server-side instead of being stored as ISO text.
