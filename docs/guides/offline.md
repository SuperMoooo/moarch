# Offline

## In short

An app that only works online shows an error in every lift and tunnel. An
offline app keeps a copy of its data on the phone and shows that.

It is like a notebook beside a shared whiteboard. You read from your notebook,
which is always with you. When you can see the whiteboard, you copy what is new.

**An example: a courier loses signal.**

1. In the morning, online, the app loads today's deliveries and keeps a copy.
2. In a basement with no signal, the list still opens, from the copy.
3. The courier marks one delivery as done. The screen changes at once, and the
   change waits in a queue.
4. Back in the street, the app sends the queue and fetches the list again.

Each tick in `moarch init` adds a part:

| You tick | You get |
| --- | --- |
| Offline-first cache | steps 1 and 2: reading without a connection |
| Offline sync | steps 3 and 4: changing things without a connection |
| Encrypted local database | the copy on the phone cannot be read without its key |

If two people change the same record, the server decides, and the phone shows
what the server has.

The rest of this page is the technical part. A generated project explains its
own flow, with a timeline, in `docs/OFFLINE_FIRST.md`.

## Offline-first cache

**Offline-first cache (drift)** writes a local database, and `create feature`
ticks the local datasource by default from then on:

| File | What it does |
| --- | --- |
| `core/database/app_database.dart` | drift: one table of records as JSON |
| `core/database/local_cache.dart` | `readAll` / `watchAll` / `replaceAll` / `clearAll` |
| `<name>_local_datasource.dart` | the feature's records, as the freezed model's own JSON. No table, no migration |
| `<name>_repository.dart` | `fetchAll()` saves the API's list and, on a `NetworkException`, answers from the cache. It rethrows only when nothing is cached. `watchAll()` follows the cache |

- **Screens.** A Riverpod notifier loads through `fetchAll()` and follows
  `watchAll()`, so every save redraws it. A bloc loads through `fetchAll()`.
- **Firestore** keeps its own offline copy, so its features are never cached
  twice. The option replaces the offline screen.
- **Signing out** empties the cache, and so does deleting the account; the REST
  auth feature also empties it at every sign-in. Anything else that switches
  accounts calls `getIt<LocalCache>().clearAll()`.

### Features with no API

Untick the remote datasource and keep the local one: the repository reads and
writes `LocalCache` alone. For a whole app like that, tick the cache in `init`
without Dio or Firestore.

Those records exist nowhere else, so a schema upgrade then drops no table:
changed tables are migrated with `drift_dev make-migrations`. `create feature`
switches `app_database.dart` over when it writes the first such feature, or says
so if you edited the file. **Signing out still empties the cache**;
`docs/OFFLINE_FIRST.md` says how to keep these records.

### A feature's own table

JSON can show a list offline, but not search it. Once the model has its fields,
`moarch create table <feature>` writes a drift table from it:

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

- drift returns the freezed model itself, so there is still one type per feature.
- The command registers the table, bumps `schemaVersion` and moves the local
  datasource onto it. The repository does not change.
- After changing the model, run it again. Your queries stay, and a file you
  edited is never rewritten: the change is printed.
- A field no column fits is reported, and nothing is written.
- Records that live only on the device need a migration, which moarch prints.
  Add it to `app_database.dart`, then run with `--manual-migration`.

On an upgrade, tables that copy the API are rebuilt from it. The sync queue, or
a table of drafts, is migrated: `make-migrations` saves each version's schema
under `drift_schemas/` and writes a test per step under `test/drift/`.

## Offline sync

**Offline sync (outbox + background)** needs Dio. `create`, `update` and
`delete` change the cache at once and queue the request, which the remote
datasource *describes* and never sends:

```dart
// orders_remote_datasource.dart
SyncRequest update(OrdersModel item) =>
    SyncRequest.put('${ApiConstants.orders}/${item.id}', item.toJson());

// orders_repository.dart
Future<void> update(OrdersModel item) async {
  await _local.save(item);                                   // the screen, now
  await _sync.enqueue(OrdersLocalDataSource.collection, _remote.update(item),
      recordId: item.id);                                    // the API, later
}
```

`SyncService` sends the queue in order at start-up, after each write, on
reconnect and on resume:

| The API answers | The write |
| --- | --- |
| 2xx | leaves the queue |
| nothing (offline), or 401 | waits, and so does everything behind it |
| another 4xx | is dropped and reported on `SyncService.rejected` |
| 5xx | is retried with a growing wait |

- **The server wins.** Every collection touched is fetched again afterwards.
  While one has unsent writes, `fetchAll` answers from the cache, so a refresh
  never hides a pending change.
- **Records created offline** get a temporary negative id. When the POST is
  answered, the real one (`SyncService.createdIdOf`, the body's `id` by default)
  replaces it in every queued write. If the POST is refused, they go with it.
- **No double writes.** Each write keeps one `Idempotency-Key` across retries,
  for an API that honours it.
- **What the user sees.** `SyncStatusListener` toasts each refused write;
  `SyncStatusBanner` shows how many are waiting, with a "Sync now".
- **While the app is closed**, a `workmanager` task sends the queue every ~15
  minutes. Android needs no setup; `init` adds the two `Info.plist` keys for iOS,
  and `docs/SYNC_SETUP.md` shows how to test it.

## Encrypted local database

`pubspec.yaml` selects the SQLite3MultipleCiphers build
(`hooks: user_defines: sqlite3: source: sqlite3mc`), and
`core/database/database_key.dart` keeps a random key in the Keychain / Keystore.
A database restored onto a device without its key is deleted and refilled from
the API. `moarch doctor` flags a pubspec that lost the cipher build.

## What counts as online

With Dio, a network is not enough: a `HEAD` to `BASE_URL` has to get an answer
within 3 seconds, whatever its status. Wifi behind a login page reads as
offline. A Firestore-only project checks the interface. Requests still handle
`NetworkException` themselves.
