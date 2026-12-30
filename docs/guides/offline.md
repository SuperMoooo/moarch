# Offline

The cache, features with no API, feature tables and sync.

## Offline-first cache

Tick **Offline-first cache (drift)** under *Backend / networking* in `init` and
the project gets a local database the REST features cache into:

```text
lib/core/database/app_database.dart   # drift: one table of records as JSON
lib/core/database/local_cache.dart    # readAll / watchAll / replaceAll / clearAll
```

Both are registered in the locator (`AppDatabase` in `external_module.dart`,
`LocalCache` in `core_module.dart`), and `drift` / `drift_dev` run with the
same `build_runner` as the models. From then on `moarch create feature` ticks the
local datasource by default and writes the data layer against the cache:

- `<name>_local_datasource.dart` keeps the feature's records in `LocalCache`,
  under the feature's name. It stores the freezed model's own JSON, so a new
  feature needs no table and no migration.
- `<name>_repository.dart`: `fetchAll()` saves the API's list to the
  cache and, on a `NetworkException`, answers from the cache instead. It
  rethrows only when nothing is cached yet. `watchAll()` follows the cache.
- On Riverpod the notifier loads through `fetchAll()` and then follows
  `watchAll()`, so every save redraws the screen, and `refresh()` refetches
  without dropping the list. A bloc loads through `fetchAll()`, which already
  answers offline.

Firestore keeps its own offline copy, so a Firestore feature is never cached
twice. The option also replaces the offline screen, since an app that works
offline has no business covering itself. The generated auth feature empties the cache on logout and account
deletion, and the REST variant also empties it at every sign-in, which covers a
session that expired while the app was away. Anything else that switches
accounts calls `getIt<LocalCache>().clearAll()`.

### Features with no API

Untick the remote datasource and keep the local one, and the feature has no
API at all: its repository reads and writes `LocalCache` alone (`fetchAll`,
`watchAll`, `create`, `update`, `delete`), and the screen is a cached
feature's (on Riverpod it follows `watchAll()`). That is the whole of an offline app: tick the cache in
`init` without Dio or Firestore, and `create feature` starts with the remote
datasource unticked.

Those records exist nowhere else, so the database stops rebuilding itself on
a schema upgrade: `onUpgrade` creates the new tables and drops none, and a
changed table is migrated with `drift_dev make-migrations`. `init` writes it
that way for an offline app, and `create feature` switches an existing
`app_database.dart` over when it writes the first such feature (or says so,
if the file was edited). Signing out still empties the whole cache; see
`docs/OFFLINE_FIRST.md` for keeping these records across sessions.

### A feature's own table

JSON is enough to show a list offline, not to query it. Once a feature's model
has its fields, `moarch create table <feature>` gives it a drift table read
from the model — Room's `@Entity`, without a second class:

```dart
// lib/features/orders/data/tables/orders_table.dart — written from OrderModel
@UseRowClass(OrderModel)
class OrderRows extends Table {
  IntColumn get id => integer()();
  TextColumn get title => text()();
  DateTimeColumn get dueAt => dateTime().nullable()();
  TextColumn get status => textEnum<OrderStatus>()();
  TextColumn get tags => text().map(OrderRows.tagsConverter)();  // List<String> as JSON
  IntColumn get listOrder => integer()();                          // the API's order

  @override
  Set<Column> get primaryKey => {id};
}
```

`@UseRowClass` makes drift return the freezed model itself, so there is still
one data type per feature. Primitives and `DateTime` get their own column, an
enum is stored by name, a nested model or a `List` / `Map` as JSON; a field
nothing fits is reported and nothing is written. The command also registers the
table in `AppDatabase`, bumps `schemaVersion`, moves the local datasource (and
its locator registration) from `LocalCache` onto the table, and makes
`LocalCache.clearAll()` empty it on sign-out. The repository is unchanged; the
datasource can now answer SQL queries offline. After changing the model, run it
again: the table and the datasource's row mapping follow, the queries you added
stay. A file you edited is never rewritten — the change is printed instead.

Where the records exist only on the device, moving them to a table needs a
migration, which moarch prints instead of writing anything. Add it to
`app_database.dart`, then run the command with `--manual-migration`.

On a schema upgrade the cache and the feature tables are rebuilt from the API.
Anything that holds data the server does not have — the sync queue, a table of
drafts — is migrated instead: `build.yaml` configures drift's
`make-migrations`, which saves each version's schema under `drift_schemas/` and
writes a test per upgrade step under `test/drift/`.

## Offline sync

Tick **Offline sync (outbox + background)** as well (it sends over Dio), and writes stop needing a
connection. A cached feature's repository gets `create`, `update` and `delete`:
each changes the cache at once, so the screen redraws, and queues the request
the remote datasource *describes*:

```dart
// orders_remote_datasource.dart — describes the call, never sends it
SyncRequest update(OrdersModel item) =>
    SyncRequest.put('${ApiConstants.orders}/${item.id}', item.toJson());

// orders_repository.dart
Future<void> update(OrdersModel item) async {
  await _local.save(item);                                   // the screen, now
  await _sync.enqueue(OrdersLocalDataSource.collection, _remote.update(item));
}
```

`SyncService` (`lib/core/sync/`) sends the queue in order at start-up, after each
write, on reconnect and on resume. A 2xx leaves the queue; offline or a 401
stops and waits; any other 4xx is dropped and reported on
`SyncService.rejected`; a 5xx is retried with a growing wait. Afterwards it
refetches every collection it touched, so the server's version wins, and a
record created offline swaps its temporary negative id for the real one.

Each queued write records the record it changes (`recordId:`). A record
created offline can be edited and deleted before it syncs: when its POST is
answered, the id the server gave it (`SyncService.createdIdOf`, the body's
`id` by default) replaces the temporary one in every write queued for it, and
a POST the server refuses takes them with it. While a collection has unsent
writes, `fetchAll` answers from the cache instead of overwriting it, so a
refresh never hides a pending change. Every write carries an
`Idempotency-Key` header that stays the same across its retries, so an API
that honours it never applies a write twice when an answer is lost.

`SyncStatusListener`, mounted around the app in `main.dart`, shows a toast
for each refused write, and `SyncStatusBanner` (`lib/shared/widgets/
sync_status.dart`) shows how many changes are waiting, with a "Sync now".

Tick **Encrypted local database** as well and the drift database is encrypted
at rest: `pubspec.yaml` selects the SQLite3MultipleCiphers build of SQLite
(`hooks: user_defines: sqlite3: source: sqlite3mc`), and
`lib/core/database/database_key.dart` makes a random key on first open and
keeps it in the Keychain / Keystore. A database restored onto a device that
never had its key is deleted and refilled from the API. `moarch doctor` flags
a project whose pubspec lost the cipher build.

A `workmanager` task sends the queue every ~15 minutes while the app is closed.
Android needs nothing; `init` adds the two `Info.plist` keys iOS needs, and
`docs/SYNC_SETUP.md` in the generated project covers the rules and how to
trigger a background run on each platform, and `docs/OFFLINE_FIRST.md` (written
with the cache, sync or not) explains the whole flow step by step, with a
timeline.

A network interface is not a working internet, so with Dio `ConnectivityService`
checks the API: once an interface is up, a `HEAD` to `BASE_URL` (3-second
timeout) has to get an answer — any status counts. Wifi behind a captive
portal reads as offline. A Firestore-only project keeps the interface check.
The gate decides what to show; requests still handle `NetworkException`.
