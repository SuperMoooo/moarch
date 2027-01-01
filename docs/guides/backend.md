# Backend

## In short

The backend is the computer on the internet that keeps your users and their
data. The phone asks it questions: "who is this?", "which orders do they have?".

`moarch init` asks which kind you use:

- **Dio (REST)**: a server your team runs. Pick it when you have one, or plan to
  build one.
- **Firebase**: Google runs the server and you fill in the data. Pick it to get
  going without building a backend.

**An example: the orders screen opens.**

1. The screen asks the *repository* for the orders.
2. The repository asks the *datasource*, the only file that knows whether the
   answer comes from your server or from Firebase.
3. The answer becomes a list of `OrderModel`, and the screen draws it.
4. No connection, or the server refuses? The same path brings back a clear
   error, and the screen shows it with a "Try again" button.

Only step 2 knows about the backend, so your screens look the same either way.

The rest of this page is the technical part.

## Dio or Firebase

| | Dio | Firebase |
| --- | --- | --- |
| datasource holds | `final Dio _dio;` | `final FirebaseFirestore _firestore;` |
| calls go through | `safeApiCall` | `safeFirebaseCall` / `safeFirebaseStream` |
| model `id` | `int` | `String`, a document id |
| model shape | freezed + json_serializable | plus `fromDoc`, an id kept out of the body, and dates stored as `Timestamp` |
| errors mapped by | `AppException.fromDioError` | `fromFirebaseError` + `fromFirebaseAuthError` |
| first screen | a `Future`, and a `TODO` where the fetch goes | live: it redraws whenever the collection changes |
| auth feature | tokens in secure storage, refresh interceptor, the user from `GET /auth/me` | Firebase Auth, which keeps the session itself |

With both installed, `moarch create feature` asks which one the feature talks
to. A Firestore screen uses one subscription for the first load and every change
after it: calling `.first` and then listening would bill every read twice.

## The auth feature

Finished screens, each in its own folder:

| Screen or option | REST | Firebase |
| --- | --- | --- |
| Email and password | yes | yes |
| Forgot password | emails a code: `POST /auth/password/forgot`, then `/auth/password/reset` | emails a link |
| Verify email | emails a code of `ApiConstants.emailCodeLength` digits to send to `POST /auth/email/verify` | emails a link |
| Account: rename, sign out, delete; change password or email | yes | yes |
| Sign out everywhere | yes | no: it needs the Admin SDK |
| Sign in with Apple | option: `POST /auth/apple` trades Apple's token for a session | always, since App Store review asks for it beside Google |
| Sign in with Google | option: `POST /auth/google` `{id_token}` | always |
| Zero-tap sign-in on a new Android phone | option, on by default | due in Firebase itself |

- **Your backend** must serve these endpoints and verify the Apple and Google
  tokens. [moarch-py](https://pypi.org/project/moarch-py/) 2.1 or later has all
  of them; `docs/AUTH.md` lists them for any other.
- **Verification.** The router holds a signed-in user on the verify screen until
  `GET /auth/me` says `email_verified` (true when the API sends none).
- **Google on REST**: set `kGoogleServerClientId` (the web client id) and
  `kGoogleIosClientId` in `auth_remote_datasource.dart`. `init` puts placeholders
  in `Info.plist`, and `moarch doctor --fix` fills them. To add it later, put
  `google_sign_in` in the pubspec and run `moarch update auth`.
- **Google on Firebase** needs console steps and fingerprints:
  `docs/FIREBASE_SETUP.md` has them all.
- **Zero-tap sign-in**: from April 2027
  [Google Play requires it](https://support.google.com/googleplay/android-developer/answer/17492799)
  of apps with sign-in, except permanently private ones. A **restore key** moves
  to the user's next phone and signs them in there. It needs four endpoints;
  until they exist, sign-in works as before.
- **Accounts that only use Google or Apple** have no password, so they are not
  offered the password and email changes.
- **Deleting a Firebase account** also revokes the Apple grant, which review
  requires. With Firestore, a `users/{uid}` profile follows the account.

## Errors from the API

An `AppException` carries the server's `message` and `code`
(`account_locked`, `invalid_credentials`, `weak_password`…), read from
`{"error": {"code", "message"}}` or a flat `{"message", "code"}`. Branch on
`code`, never on the wording. 401, 403 and 423 arrive as an `AuthException`.

With Dio, every call carries an `X-Request-ID`, shared by its retries. A
moarch-py backend logs each line under that ID, and a failed call's
`AppException` holds it as `requestId`, so you can find the error on the server.

**Error reporting (Sentry)** sends errors from release builds when you build with
`--dart-define=SENTRY_DSN=https://…`. It needs no Firebase and can sit beside
Crashlytics. Dio failures are tagged with their `request_id`, and the trace
continues on the backend. To add it later, put `sentry_flutter` (and
`sentry_dio`) in the pubspec and run
`moarch update main exception logger dio-client`.

## An API client from the backend's spec

If the backend publishes an OpenAPI spec (FastAPI does, at `/openapi.json`), you
need not write its calls by hand:

```bash
curl -o openapi.json http://localhost:8000/openapi.json
moarch api generate --from openapi.json
moarch create feature orders      # written over the spec's `orders` tag; --tag picks another
```

1. The spec is copied to `api/openapi.json`, and
   [swagger_parser](https://pub.dev/packages/swagger_parser) writes the client in
   `lib/core/api/`: a class per tag, a method per endpoint, a freezed model per
   payload. It uses the app's one `Dio`, with its auth header and retries.
2. The first run also sets up the project: `swagger_parser.yaml`, `build.yaml`,
   the locator, the networking guide, `AGENTS.md`, CI and a `moarch-api` skill. A
   file you edited is left alone.
3. The feature gets a datasource with one method per endpoint. It has no
   `data/models/`: the API models are its models.
4. When the backend changes, save the new spec and run `moarch api generate`
   again. It never touches a feature, but lists the endpoints it does not call.

`lib/core/api/` is rewritten on every run: never edit it, and commit it with the
spec. CI fails when the two differ. Offline-first features, the REST auth feature
and the integration tests still use hand-written calls. Why it is one shared
folder is [ADR 0002](../adr/0002-api-client-in-one-shared-folder.md).

## Models

Each type is declared once, as a **freezed** class in
`data/models/<x>_model.dart`. The repository returns it and the screens draw it.

- **No entity, no domain layer, no interface.** The repository is one concrete
  class, and mocktail mocks it as it is. The price: a change to a payload's shape
  reaches the screens that read it.
- **Run `fvm dart run build_runner build`** after editing a model.
- **Shared by several features** (an address, an amount)? Put it in `lib/core/`.
- `.empty()` is written by moarch, since freezed does not.

### From a JSON sample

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
required List<String> tags,
```

A top-level list is read from its first element. A `null` can only become
`dynamic`, and the command names those fields so you can fix them.

On Firestore, add `--doc` when the sample is a whole document: it adds `fromDoc`
and a `String id`, kept out of the body. Leave it off for a map that lives inside
another document. Either way, dates are stored as `Timestamp`, so the server can
sort them.

## Input validation

`core/security/validation_service.dart` checks a value against an `InputType`
(email, url, phone, password, username, number, creditCard, cardExpiry, cvv,
filePath, text) and returns it cleaned. `AppInput` calls it for you.

- **It does**: check the shape, strip control characters, and refuse markup in
  free text, path traversal, and links that are not http/https.
- **It does not** block SQL words or escape HTML: `O'Brien` is a name, and
  `Tom & Jerry` must not be stored as `Tom &amp; Jerry`. Use parameterised
  queries on the server, and `ValidationService.escapeHtml` where you build HTML.

The password rule is one line at startup:

```dart
ValidationService.passwordPolicy = PasswordPolicy.lengthOnly;      // 12+ chars
ValidationService.passwordPolicy = const PasswordPolicy(minLength: 8);
```
