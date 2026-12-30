# State management

What each stack generates, and why its state has the shape it has.

The first question `moarch init` asks is Riverpod or flutter_bloc. It decides
the shape of every state-bearing file and nothing else: the layers, the
folders and the `AppException` that reaches the screen are the same. Every
later command reads the choice back off `pubspec.yaml`.

| | Riverpod | flutter_bloc |
| --- | --- | --- |
| state holder | `AsyncNotifier<OrdersListState>` | `Bloc<OrdersListEvent, OrdersListState>` |
| the state | one class inside `AsyncValue` | one class with an `AppStatus` field |
| you call | `ref.read(p.notifier).refresh()` | `context.read<OrdersListBloc>().add(const OrdersListStarted())` |
| the screen draws | `AppAsyncView` + `ref.listenAction` | `BlocConsumer` + `AppStatusView` |
| dependencies | `get_it`, in `config/di/` | `get_it`, in `config/di/` |
| extra packages | `get_it` | `flutter_bloc`, `bloc`, `equatable`, `get_it`, `bloc_lint` |

## One folder per screen

A screen's view, state and view model sit together. What several screens of a
feature share goes in `shared/`:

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
  shared/
```

`moarch create feature orders` writes the first screen (`list`, or what
`--screen` names) and `moarch create screen orders create` adds another, with
its path in `AppRoutes` and its route in `orders_routes.dart`.

## The state a screen is in

**Riverpod** has `AsyncValue`, which is the loading, failed and loaded states,
so the generated state is only the data plus the one-shot action fields:

```dart
class OrdersListState implements ActionState<OrdersListState> {
  final bool isLoadingAction;
  final String? error;      // cleared by every copyWith, so it toasts once
  final String? success;
}
```

**Bloc** gets the same one class, with the phase as a field:

```dart
class OrdersListState extends Equatable implements StatusState<OrdersListState> {
  final AppStatus status;        // initial, loading, success, failure
  final String? errorMessage;    // cleared by every copyWith, so it toasts once
  final String? successMessage;
}
```

It is one class rather than a sealed state per phase because the data outlives
the phase: a screen that keeps its list up while a save runs would otherwise
declare that list on every phase. `Equatable` matters too. Bloc drops an emit
equal to the current state, so a Firestore snapshot that changed nothing
repaints nothing.

`AuthState` is sealed on bloc (`AuthInitial`, `AuthAuthenticated`,
`AuthUnauthenticated`): signed in or out is an either/or the router switches
on, and the two carry different things.

## Actions go through `runAction`

Both stacks wrap an action in `runAction`, which sets the busy flag or status,
turns an `AppException` into the message the screen toasts, and logs anything
else. `onDone` gets the state as it is when the action finishes, so a change
made meanwhile is kept:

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

A cancelled action is not a failure, and a failure on a screen that is already
loaded is a toast, not the full error screen.

On bloc the page provides the bloc, so leaving the route closes it, and the
view never touches the locator, so a widget test can pump it with a bloc of
its own.

## Dependencies

`lib/config/di/` holds every dependency in both stacks, one file per layer:
`external_module.dart`, `core_module.dart`, `data_module.dart`,
`feature_module.dart` and, on bloc, `presentation_module.dart`.
`moarch create feature` writes into them at the `// moarch:registrations`
anchors. Without the anchor it still generates the feature, and says it could
not register it.

What differs is the state holder. A bloc is registered as a factory, so each
screen gets its own. A Riverpod notifier needs the `Ref` Riverpod hands it, so
it stays behind its provider and reads the locator from there. **Riverpod holds
the state; get_it holds everything the state is built from.**

`AuthBloc` is the one bloc registered as a singleton: the router's redirect and
every screen read the same session.

`feature_module.dart` is for a feature's long-lived services, such as a socket
a chat keeps open. Its `openScope` / `closeScope` hold what one flow owns:
shared by the flow's screens and disposed when it ends.

## Scopes (bloc)

A pushed route, a bottom sheet and a dialog are *siblings* of the screen that
opened them, not children, so `context.read<OrdersListBloc>()` inside them
finds nothing. A scope carries the screen's blocs across:

```bash
moarch create scope matter matter                         # every bloc the feature declares
moarch create scope matter matter --parent LawfirmScope   # nested: the lawfirm's blocs travel too
moarch create scope orders orders --blocs OrdersListBloc,OrderFiltersCubit
```

```dart
context.showMatterSheet((_) => const NewTodoSheet());   // reads the matter's blocs
context.push(AppRoutes.newDocument, extra: MatterScope.of(context));
```

`provide(child:)` provides the *same instances* with `BlocProvider.value`, and
the screen that created them still closes them.

For routes nested under a screen the command also prints a `ShellRoute`. Prefer
it there: `extra` is not part of the URL, so a deep link opens the route with
no scope.

Riverpod needs none of this, so the command refuses there: providers live above
the Navigator, and a pushed route already reads the same notifier.

## bloc_lint

A bloc project gets `bloc_lint` and its recommended rules in
`analysis_options.yaml`. `dart analyze` does not run them:

```bash
dart pub global activate bloc_tools   # once
bloc lint .
```

CI runs it beside `flutter analyze`. `prefer_bloc` and `prefer_cubit` are left
out: features are event-driven blocs, while a holder of one value (the locale,
the maintenance flag) is a cubit on purpose.
