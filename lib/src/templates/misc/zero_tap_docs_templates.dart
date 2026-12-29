/// The zero-tap sign-in part of `docs/AUTH.md`: what Google Play requires,
/// what the app does, and the contract the backend has to serve.
abstract final class ZeroTapDocsTemplates {
  static const _requirement = '''
## Zero-tap sign-in on a new phone

From **April 2027** Google Play requires an app with sign-in, optional or not,
to open signed in after the user moves to a new Android phone or tablet, by
cable, Wi-Fi or cloud backup. Permanently private apps are exempt, games are
out of scope for now, and apps under strict regulation may be exempt. Google
and Apple sign-in, or passkeys, do not count on their own. Google still adds
details, so check
[the requirement](https://support.google.com/googleplay/android-developer/answer/17492799)
before a release. iOS has no such rule.
''';

  static const _implementationGuide =
      'https://developer.android.com/identity/sign-in/restore-credentials-implementation';

  /// The section for the Firebase auth feature, which Google covers itself.
  static String firebase() =>
      '''

$_requirement
**Nothing to write yet.** Google says Firebase Authentication gets it built in,
targeting the first quarter of 2027, as an Android SDK upgrade with no code of
your own ([source]($_implementationGuide)).

- [ ] Before April 2027: upgrade `firebase_auth` to the release whose changelog
      names Restore Credentials, then test a transfer between two phones.

If that release is late, the way around it is a WebAuthn server of your own
that verifies a restore key and answers with a Firebase custom token for
`signInWithCustomToken`.
''';

  /// The section for a REST project generated without the option.
  static String notGenerated() =>
      '''

$_requirement
This project does not have it. To add it, run `moarch init` again with
**Zero-tap sign-in** ticked (it never overwrites a file you have), then
`moarch update api-constants` and
`moarch update auth auth-doc di-core di-data dio-client`. Your backend needs
four endpoints, which this section then describes.
''';

  /// The section for a REST project that has it.
  static String rest() =>
      '''

$_requirement
### What the app does

A **restore key** is a key pair Android keeps for this app and copies to the
user's next phone. The backend holds the public half.

| File | What it does |
|---|---|
| `data/repositories/session_restorer.dart` | When a key is made, used and deleted |
| `data/datasources/restore_key_remote_datasource.dart` | The four calls below |
| `core/security/restore_key_store.dart` | The key on this phone, over a method channel |
| `android/app/src/main/kotlin/restorekey/RestoreKeyChannel.kt` | Android's Restore Credentials |

1. **Signing in** makes a key and registers it. A user who was signed in before
   the app had this gets one at the next start.
2. **First launch on the new phone** finds no session, asks the backend for a
   challenge, signs it with the copied key and gets a session. The splash
   screen covers it, for 10 seconds at most. Offline, it tries again at the
   next launch.
3. **Signing out, deleting the account or a refused refresh** deletes the key,
   so a signed-out user stays signed out on the new phone.

Everything is best effort: a missing endpoint, or a phone below Android 9 or
without Google Play services, logs a warning and the login screen works as
before. On iOS nothing runs.

Google also recommends restoring in the background, right after the transfer,
so push works before the first launch. This project does not: that code runs
without Flutter and would repeat the API client in Kotlin.

### What the backend has to serve

A key is a [WebAuthn](https://webauthn.guide) credential, like a passkey. Use
a WebAuthn library, never your own checks. Every body below is the WebAuthn
JSON itself, with no envelope and with binary values in unpadded base64url.

| Endpoint | Session | Request | Answer |
|---|---|---|---|
| `POST /auth/restore-key/options` | required | none | creation options |
| `POST /auth/restore-key` | required | the new credential | any 2xx |
| `POST /auth/restore/options` | none | none | request options |
| `POST /auth/restore` | none | the signed credential | `{"access_token", "refresh_token"}`, as login does |

**Creation options:**

```json
{
  "challenge": "<32 random bytes>",
  "rp": {"id": "example.com", "name": "Example"},
  "user": {"id": "<opaque id, 1 to 64 bytes>", "name": "ana@example.com", "displayName": "Ana"},
  "pubKeyCredParams": [{"type": "public-key", "alg": -7}],
  "attestation": "none",
  "authenticatorSelection": {
    "residentKey": "required",
    "requireResidentKey": true,
    "userVerification": "discouraged"
  }
}
```

**Request options:**

```json
{"challenge": "<32 random bytes>", "rpId": "example.com", "allowCredentials": [], "userVerification": "discouraged"}
```

**When a key is registered** (`POST /auth/restore-key`):

- [ ] The challenge is one you issued to this user for this purpose, is a few
      minutes old at most, and is used once.
- [ ] The origin is `android:apk-key-hash:<hash>`, the hash being the SHA-256
      of your **Play App Signing** certificate in unpadded base64url. Accept a
      debug certificate only outside production.
- [ ] User verification is **not** required: the key is used without a prompt,
      so `uv` is always false.
- [ ] Store the credential id, public key and user, marked as a restore key.
      Never list it among passkeys or accept it where a passkey is expected.
- [ ] A user has one key per device, so keep several.

**When a key signs in** (`POST /auth/restore`):

- [ ] Find the public key by credential id, and check it belongs to the user
      in `userHandle`.
- [ ] Check the signature, challenge, origin and `rpId`. The signature counter
      is always 0, so do not require it to grow.
- [ ] Start a new session. Never return the old phone's tokens.
- [ ] Answer **401** for a key you do not know or have revoked: the app then
      deletes it. Any other error keeps it.
- [ ] Rate-limit both public endpoints.

**Revoking:**

- [ ] A password reset, "sign out everywhere", a deleted account or a phone
      reported lost revokes the user's keys at once.
- [ ] An ordinary sign-out: decide. Revoking at once is the strict choice.
      Keeping the key valid for some days lets a transfer already under way
      finish.
- [ ] Delete keys not used for a long time: uninstalling the app tells nobody.

`assetlinks.json` is not needed for this. The full rules are in
[Google's guide]($_implementationGuide).

### Checking that it works

1. Use an Android 9+ phone or an emulator with a **Google Play** image, a
   Google account and a screen lock. Sign in: `POST /auth/restore-key` answers
   2xx.
2. Transfer to a second phone (its setup wizard, or **Backup and Restore** in
   Android Studio), and open the app: it opens signed in.
3. Sign out on the first phone, transfer again: the app opens on the login
   screen.

Reinstalling on the same phone proves nothing: uninstalling deletes the key.

### Adding it to an auth feature you have edited

`moarch update` leaves edited files alone, and `--diff` shows what each lacks.
By hand, in `auth_repository.dart`:

| Where | Add |
|---|---|
| the constructor | a `SessionRestorer _restorer` |
| `isLoggedIn()`, no refresh token | `final tokens = await _restorer.restore();`: save them and return true, or return false when null |
| `isLoggedIn()`, session refreshed | `unawaited(_restorer.ensureKey());` |
| after a sign-in, sign-up or restore | `unawaited(_restorer.createKey());` |
| sign-out, account deletion, a refused refresh | `await _restorer.clearKey();` |

Then register `RestoreKeyStore` in `core_module.dart`, `SessionRestorer` in
`data_module.dart`, and list the two `/auth/restore` paths in
`_kPublicEndpoints` in `dio_client.dart`.
''';
}
