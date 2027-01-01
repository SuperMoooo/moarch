# Services and gates

## In short

Most apps need some of the same extras: notifications, a barcode scanner, a
"please update" screen. `moarch init` shows them as a list. You tick what you
want, and each one arrives as a file you can read, with its permissions already
declared for Android and iOS.

Two words help on this page:

- A **service** does a job when you call it. *Scan a barcode*, *share a link*.
- A **gate** stands at the door of the app and can stop everybody. *We are down
  for maintenance*, *this version is too old*.

**An example: your server needs an hour of repairs.**

1. You ticked the *maintenance gate* when you made the app.
2. Tonight you switch `active` to `true` on the server and write a message:
   "Back at 14:00".
3. Every open app shows that screen, without a new release.
4. You switch it off, and people carry on.

If the app cannot read the switch, it stays open: a fault in the check must never
lock everybody out.

The rest of this page is the technical part.

## Security and product features

Each is one file under `lib/core/` or `lib/shared/`, with a row in
`docs/SERVICES.md`. `moarch update <name>` refreshes one.

| Option | Writes | Notes |
| --- | --- | --- |
| Device integrity | `security/device_integrity_service.dart` | `isCompromised()` (root, jailbreak, emulator) and `attest()`: Play Integrity / App Attest, checked by your backend. Needs Dio. Its iOS half still needs CocoaPods. |
| Screenshot block | `security/screen_security_service.dart` | `protect()` / `release()`, app-wide or per screen (FLAG_SECURE on Android, a blurred app switcher). |
| Session lock | `security/session_lock_service.dart` | `lockRequired` after more than 5 min away; `unlock()` with biometrics when ticked. Adds the lifecycle service. |
| Certificate pinning | `network/certificate_pins.dart` | The Dio client accepts only the SHA-256 fingerprints you list. Empty pins nothing. Needs Dio. |
| Onboarding | `shared/widgets/onboarding_gate.dart` | First-launch pages over the app, seen once. |
| Report & block | `services/moderation_service.dart` | Required by both stores for user-generated content. Firestore with Firebase Auth, otherwise the REST API. |
| Share sheet | `services/share_service.dart` | Text, links and files. |
| Review prompt | `services/review_service.dart` | Call `recordSuccess()` when something went well: it asks after 5 of them and 7 days, at most every 120 days. |
| App info from the backend | `services/app_info_service.dart` | Reads overrides for `AppInfo` at launch; the built-in values stay the fallback. Needs Dio or Firestore. |
| Location | `services/location_service.dart` | `current()`, `watch()`, permission on demand. |
| Scanner | `services/scanner_service.dart` | `await scan(context)` returns the first barcode or QR code. |
| Health data | `services/health_service.dart` | Apple Health and Health Connect, steps to start. Raises Android `minSdk` to 26. |
| Purchases | `services/purchase_service.dart` | in_app_purchase. A purchase is delivered only after your backend verifies the receipt (a TODO without Dio), and stays unfinished until it answers. |
| Realtime | `services/realtime_service.dart` | One WebSocket at `BASE_URL` + `/ws`, reconnecting with backoff. |
| On-device voice | `services/voice_service.dart` | Whisper speech-to-text and a Matcha voice. Needs on-device AI. |
| On-device search | `services/knowledge_index.dart` | EmbeddingGemma and a SQLite vector store, to ground the model in your own text. Needs on-device AI. |
| Signature pad | `shared/widgets/inputs/app_signature_pad.dart` | A kit widget that returns a PNG. Also `moarch create widget signature-pad`. |

Your backend implements the endpoints they call (`/integrity/*`,
`/moderation/*`, `/purchases/verify`, `/ws`); the paths are in `ApiConstants`.

## The gates

All sit in `MaterialApp.builder`, above every route, and fail open:

```dart
builder: (context, child) => MaintenanceGate(child: UpdateGate(child: OfflineGate(child: child!))),
```

| Gate | Shows its screen when | The app underneath |
| --- | --- | --- |
| `MaintenanceGate` | the backend says `active` | is replaced, so nothing is left to tap |
| `UpdateGate` | the installed version is below `min_version` | is replaced |
| `OfflineGate` | there is no connection | stays, so a half-filled form survives |

Where the first two read from:

| | Firestore | Dio |
| --- | --- | --- |
| Maintenance | `config/maintenance`, live | its endpoint, every five minutes and on resume |
| Update | `config/app_version`, live | `GET /config/app-version`, at launch and on resume |

With neither, you get a stub provider to point at your own source.

> Make both readable **without a token**. A signed-out user still has to be told
> that the app is down.

```json
{ "active": true, "title": "Back at 14:00", "message": "Upgrading the database." }
```

```json
{
  "min_version": "2.4.0",
  "latest_version": "2.6.0",
  "android": { "store_url": "https://play.google.com/store/apps/details?id=com.example.app" },
  "ios": { "min_version": "2.3.0", "store_url": "https://apps.apple.com/app/id0000000000" }
}
```

`min_version` blocks. `latest_version` only suggests, with a card the user can
dismiss once per version. A platform's own keys win over the shared ones, since
store review can leave one platform a release behind.

Add one later with `moarch create widget maintenance-gate` or `update-gate`.

**When the connection returns**, `ConnectivityService.onReconnect` runs what you
give it; it never fires at start-up. `main.dart` has the app-wide hook, and a
feature can subscribe too if it cancels in `close()` / `dispose()`. Screens read
`hasInternetProvider` (Riverpod) or `ConnectivityCubit` (bloc). If parts of your
app work offline, take the gate out and show an `AppBanner` there.

## Feature flags

A flag is a switch on the server that turns a part of the app on or off:

```dart
// one getter per flag in core/services/feature_flags.dart
bool get newCheckout => flag('new_checkout', fallback: false);
```

Values come from `config/flags` on Firestore (live), or `GET /config/flags` on
Dio (at first use, every 15 minutes and on resume). Until the backend answers,
the fallback holds; a failed read keeps the last values. Screens use
`featureFlagsProvider` or `FeatureFlagsCubit`. This source must be readable
without a token too: add the endpoint to `_kPublicEndpoints`, or open the
document's rules.

## Analytics

The app logs through `AnalyticsService`: `logEvent`, `setUser`, `logScreen`.
**Firebase Analytics** is the implementation (run `flutterfire configure`).
**Mixpanel** can be added beside it (`--dart-define=MIXPANEL_TOKEN=…`), and every
event goes to both.

**Nothing is collected until the user agrees.** `AnalyticsConsentGate` asks once,
and `AnalyticsConsentSwitch` goes in your settings screen. With the router, each
page is logged under its pattern (`/orders/:id`), so no id ends up in a name.

## On-device AI

`core/services/llm_service.dart` runs Gemma 4 E2B on the phone, through
[flutter_edge_ai](https://pub.dev/packages/flutter_edge_ai). Prompts and replies
never leave the device. There is no screen: your features call the service.

```dart
final llm = getIt<LlmService>();
if (!await llm.isInstalled()) {
  await llm.install(onProgress: (percent) => ...);   // ~2.6 GB, once
}
final chat = await llm.openChat();                  // one per conversation
await for (final piece in llm.reply(chat, 'Hello')) { ... }
```

- **The model** is downloaded, not bundled: a pinned Hugging Face build, checked
  against its size. Apache 2.0, no token.
- **Android**: arm64 only, `minSdk` 30. `init` declares the foreground service
  that keeps a long download alive.
- **iOS**: add the `com.apple.developer.kernel.increased-memory-limit`
  entitlement to the Runner first. The Simulator runs it on the CPU only.

## Deep links

With **Deep links** (it needs the router), `https://<your domain>/orders` opens
the app on `AppRoutes.orders`. There is no Dart to write. `docs/DEEP_LINKS.md`
covers what lives outside the repository: the two files your domain serves, the
iOS capability, and the commands that check it all. `moarch doctor` notes the
placeholder domain until you replace it.

- **Links survive sign-in.** The router carries the destination as `?from=`
  through splash and login. Only in-app paths are followed. Every project with
  the auth feature has this, since a tapped notification needs it too.
- **A link carries only its URL**, so what a screen needs has to be in the path
  or the query (`/orders/42`), never in `extra`.

## Releasing

Every project gets `docs/STORE_RELEASE.md`: both stores, in the order that works.
Three more options are off by default:

- **Landing page, privacy policy and terms**: `site/` and a workflow for GitHub
  Pages. The pages are drafts, **not legal advice**, and the workflow refuses to
  publish while a `[[placeholder]]` is left.
- **Store screenshots**: a [Maestro](https://docs.maestro.dev) flow and
  [Fastlane](https://docs.fastlane.tools) lanes that take and upload them
  (`docs/SCREENSHOTS.md`).
- **Code push**: a [Shorebird](https://docs.shorebird.dev) workflow for Android
  and `docs/CODE_PUSH.md`. It needs a Shorebird account.
