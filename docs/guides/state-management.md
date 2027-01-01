# State management

## In short

"State" is what a screen knows right now: still loading, showing three orders,
or telling you something went wrong. Somebody has to hold that, and redraw the
screen when it changes.

Flutter has two popular tools for the job, and `moarch init` asks which you
want: **Riverpod** or **bloc**. The rest of the project is the same either way.

**An example: deleting an order.**

1. You tap the bin icon. The screen tells its *state holder* "delete order 7".
2. The state holder says "busy", and the screen shows it.
3. It asks the *repository* to delete the order on the server.
4. It worked: the state holder says "Deleted", and the screen shows a small
   message. It failed: same path, with the reason as the message.

The screen never talks to the server, and the state holder never draws. That
is why each one stays small and easy to test.

Not sure which to pick? Take the one your team already knows. Starting alone,
Riverpod needs fewer files.

The rest of this page is the technical part.

## The two stacks

Later commands read your choice back off `pubspec.yaml`.

| | Riverpod | flutter_bloc |
| --- | --- | --- |
| state holder | `AsyncNotifier<OrdersListState>` | `Bloc<OrdersListEvent, OrdersListState>` |
| the state | one class inside `AsyncValue` | one class with an `AppStatus` field |
| you call | `ref.read(p.notifier).refresh()` | `context.read<OrdersListBloc>().add(const OrdersListStarted())` |
| the screen draws | `AppAsyncView` + `ref.listenAction` | `BlocConsumer` + `AppStatusView` |
| dependencies | `get_it`, in `config/di/` | `get_it`, in `config/di/` |
| extra packages | `get_it` | `flutter_bloc`, `bloc`, `equatable`, `get_it`, `bloc_lint` |

## One folder per screen

```text
features/orders/presentation/
  orders_routes.dart
  list/
    orders_list_view.dart
    orders_list_state.dart
    orders_list_notifier.dart      # bloc: orders_list_bloc.dart, _event.dart, _page.dart
    widgets/orders_list_skeleton.dart
  create/
    orders_create_view.dart  ...
  shared/                          # what several screens of the feature use
```

`moarch create feature orders` writes the first screen (`list`, or what
`--screen` names). `moarch create screen orders create` adds another, with its
path in `AppRoutes` and its route in `orders_routes.dart`.

## The state a screen is in

```dart
// Riverpod: AsyncValue already says loading, failed or loaded
class OrdersListState implements ActionState<OrdersListState> {
  final bool isLoadingAction;
  final String? error;      // cleared by every copyWith, so it toasts once
  final String? success;
}

// bloc: the phase is a field
class OrdersListState extends Equatable implements StatusState<OrdersListState> {
  final AppStatus status;        // initial, loading, success, failure
  final String? errorMessage;    // cleared by every copyWith, so it toasts once
  final String? successMessage;
}
```

- **One class, not one per phase**, because the data outlives the phase: a list
  stays on screen while a save runs.
- **`Equatable`** lets bloc drop an emit equal to the current state, so a
  Firestore snapshot that changed nothing repaints nothing.
- **`AuthState` is sealed on bloc**: signed in or out is an either/or the router
  switches on.

## Actions go through `runAction`

It sets the busy flag, turns an `AppException` into the message the screen
toasts, and logs anything else. `onDone` gets the state as it is when the action
finishes, so a change made meanwhile is kept:

```dart
// Riverpod
Future<void> delete(int id) => runAction(
  () => _repo.delete(id: id),
  onDone: (current, _) => current.copyWith(success: 'Deleted'),
);

// bloc
Future<void> _onDeleted(OrdersListDeleted event, Emitter<OrdersListState> emit) =>
    runAction(
      emit,
      () => _repo.delete(id: event.id),
      onDone: (current, _) => current.copyWith(successMessage: 'Deleted'),
    );
```

A cancelled action is not a failure. On a screen that is already loaded, a
failure is a toast and not the full error screen.

On bloc, the page provides the bloc, so leaving the route closes it. The view
never touches the locator, so a widget test can give it a bloc of its own.

## Dependencies

**Riverpod or bloc holds the state; get_it holds everything the state is built
from.** `lib/config/di/` has one file per layer:

| File | Holds |
| --- | --- |
| `external_module.dart` | packages: Dio, the database |
| `core_module.dart` | the app's own services |
| `data_module.dart` | datasources and repositories |
| `feature_module.dart` | a feature's long-lived services, such as a chat's socket. `openScope` / `closeScope` hold what one flow owns |
| `presentation_module.dart` | blocs (bloc only), one new instance per screen. `AuthBloc` is the one singleton |

`moarch create feature` writes at the `// moarch:registrations` anchors. Without
the anchor it still writes the feature, and says it could not register it. A
Riverpod notifier stays behind its provider and reads the locator from there.

## Scopes (bloc)

A sheet, a dialog or a pushed route is a *sibling* of the screen that opened it,
so `context.read<OrdersListBloc>()` finds nothing there. A scope carries the
screen's blocs across:

```bash
moarch create scope matter matter                         # every bloc the feature declares
moarch create scope matter matter --parent LawfirmScope   # nested: the lawfirm's blocs travel too
moarch create scope orders orders --blocs OrdersListBloc,OrderFiltersCubit
```

```dart
context.showMatterSheet((_) => const NewTodoSheet());   // reads the matter's blocs
context.push(AppRoutes.newDocument, extra: MatterScope.of(context));
```

`provide(child:)` shares the *same instances*; the screen that created them
still closes them. For routes nested under a screen, prefer the `ShellRoute` the
command prints: `extra` is not part of the URL, so a deep link arrives without a
scope.

Riverpod providers live above the Navigator, so the command refuses there.

## bloc_lint

A bloc project gets `bloc_lint`'s recommended rules. `dart analyze` does not run
them, CI does, and so can you:

```bash
dart pub global activate bloc_tools   # once
bloc lint .
```

`prefer_bloc` and `prefer_cubit` are left out: features are event-driven blocs,
while a holder of one value (the locale, the maintenance flag) is a cubit.
