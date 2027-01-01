# Design system

## In short

A design system is a box of ready-made parts that look like they belong
together: buttons, inputs, cards, messages. You build screens from the box
instead of drawing each button again.

`moarch init` puts the box in your project, as code you own. One file,
`app_design.dart`, holds the colors, the corners, the spacing and the fonts.

**An example: making the app yours.**

1. Change `primary` to your brand's color. Every button, selected tab and
   progress bar changes with it.
2. Want sharp corners? Set `corners` to `square`. Cards, inputs and dialogs
   follow.
3. One "Delete" button must be red. Give that single button
   `variant: AppVariant.danger`. Nothing else moves.

So: a change for the whole app goes in one file, and a change for one place goes
on that one widget.

Need a part that is not there? `moarch create widget calendar` adds a calendar.
`moarch create widget --list` shows everything in the box.

The rest of this page is the technical part. To see every widget drawn in your
theme, run `moarch create widget design-system` and open the screen it writes.

## Where to change what

| Layer | Holds | Change it to |
|---|---|---|
| `AppDesign` (`core/constants/app_design.dart`) | Raw values: palette, spacing, radii, opacities, fonts, motion | Re-skin the app |
| `AppTheme`, `AppStatusColors`, `AppShadows` (`config/theme/`) | What Material and the kit draw with, per brightness | Change how a role is used |
| `AppInputConfig` (`shared/widgets/inputs/app_input_config.dart`) | Where labels go, borders and sizes of every input | Change all inputs |
| `AppTexts` (`core/constants/app_texts.dart`) | What the kit says ("Try again"), in English and Portuguese when localized | Change the wording |
| A widget's `variant`, `type`, `shape`, `size` | One look, at one call site | Change one place on one screen |

- **Variants** are one vocabulary: `AppVariant` (primary, secondary, tertiary,
  danger), `AppShape` (square, rounded, pill), `AppSize` (small, medium, large).
- **Corners are one setting**: `AppDesign.corners` is `square`, `soft` or
  `rounded`. True circles (avatars, radios) stay round.
- **Colors follow 60-30-10**: 60% `surface`, 30% `surfaceContainer*`,
  `onSurfaceMuted` and `outline`, 10% `primary`, the only accent. The shipped
  colors pass WCAG AA; the top of `app_design.dart` lists the pairs to check when
  you change them.
- **No variant means the theme paints it.** A card with none uses `cardTheme`, a
  field `inputDecorationTheme`. Naming a variant hands that widget's colors to the
  kit, whatever the theme says. Borders and padding are always the kit's.
- **Fonts**: `AppDesign.displayFont` and `bodyFont`. Familjen Grotesk and Figtree
  are bundled in `assets/fonts/`, so no network is needed.
- **Status colors and shadows**: `context.statusColors.success`,
  `context.shadows.card`. Both follow the dark theme.

## One theme, or two

A project starts with one light palette. **Dark theme + theme mode switch** in
`init` adds the dark half, and the user's light / dark / system choice, saved
across launches:

```dart
ref.read(themeModeProvider.notifier).setMode(ThemeMode.dark);   // Riverpod
context.read<ThemeModeCubit>().setMode(ThemeMode.dark);         // bloc
```

It can be added or dropped later:

```bash
moarch create theme --dark      # add the dark half (and the switch)
moarch create theme --no-dark   # drop it again
moarch create theme --dark -d   # only print the diff
```

If you edited one of the files involved, nothing is written and the diffs are
yours to apply (or `--force`).

## A screen describes its content once

Every screen that loads data can be loading, failed, empty or full.
`AppAsyncView` draws all four, so you write only the full one:

```dart
@override
Widget build(BuildContext context) {
  ref.listenAction<OrdersState>(
    context,
    ordersNotifierProvider,
    errorOf: (state) => state.error,
    successOf: (state) => state.success,
  );

  return Scaffold(
    appBar: AppAppBar(title: 'Orders'),
    body: AppAsyncView<OrdersState>(
      value: ref.watch(ordersNotifierProvider),
      onRetry: () => ref.invalidate(ordersNotifierProvider),
      isEmpty: (state) => state.orders.isEmpty,
      skeleton: (context) => const OrdersSkeleton(),
      builder: _body,
    ),
  );
}
```

- **A reload does not blank the screen.** Once there is data, it stays while the
  next load runs or fails.
- **`listenAction`** toasts the state's one-shot `error` or `success`. Passing
  `onError` / `onSuccess` *replaces* the toast, to navigate or log instead.
- **`listenChange`** reacts to any other value of the state, once, when it
  appears or changes:

  ```dart
  ref.listenChange<OrdersState, String>(
    context,
    ordersNotifierProvider,
    select: (state) => state.createdOrderId,
    onChange: (id) => ref.read(routerProvider).push(AppRoutes.orderOf(id)),
  );
  ```

- **The skeleton** is a widget beside the view: real rows over fake data
  (`BoneMock`), which skeletonizer shimmers. Keep its rows in step with the real
  ones.
- **Without a provider**, `AppAsyncView.stream(stream: …)` and
  `AppAsyncView.future(future: …)` draw the same four states from the source
  itself.

## Inputs

`AppInputFormat` picks the keyboard, the typing mask, the autofill and the
validation together:

```dart
AppInput(label: 'Amount', format: AppInputFormat.money)      // 1,234.50
AppInput(label: 'Card', format: AppInputFormat.creditCard)   // 4111 1111 1111 1111
AppInput(label: 'Expiry', format: AppInputFormat.cardExpiry) // 12/25

AppInputFormat.money.unformat(controller.text)               // '1234.50'
```

**One file decides how every input looks.** Edit the literal:

```dart
// app_input_config.dart
static AppInputConfig defaults = const AppInputConfig(
  labelMode: AppInputLabelMode.floating,   // above | floating | placeholder | none
  type: AppInputType.outlined,
  shape: AppShape.pill,
  requiredMarker: ' (required)',
  autovalidateMode: AutovalidateMode.onUserInteraction,
);
```

A white-label build can assign it before `runApp`, and any field can override it.

**`required: true` makes the form refuse**, for checkboxes, radios and dropdowns
too. `SelectionFormField` gives a control of your own the same behaviour.

**Read-only is not disabled:**

| | Looks | Answers taps | Validates |
| --- | --- | --- | --- |
| disabled (no `onChanged`) | greyed out | no | – |
| `readOnly: true` | normal | no | yes |

### Dropdowns and multi-select

Past about thirty options a menu is hard to use, so `AppDropdownInput` opens a
list you can search. `searchable:` decides for one field, and
`AppInputConfig.searchableThreshold` for the app.

```dart
AppDropdownInput<CategoryModel>(
  label: 'Category',
  items: categories,
  idOf: (c) => c.id,
  labelOf: (c) => c.name,
  required: true,
  selectedId: _categoryId,
  onChanged: (id) => setState(() => _categoryId = id),
)
```

`AppMultiSelectInput` is the same with `selectedIds`, and a `maxSelected` the
sheet enforces as you tick.

### Phones and countries

```dart
AppPhoneInput(
  initialCountry: 'PT',
  onChanged: (number) => _phone = number.e164,   // '+351912345678'
)

final country = await AppCountryPicker.show(context, selectedIso: _iso);
```

Both use one table of **238 countries**. The phone field holds only the national
number, masks it as that country writes it, and accepts only its real lengths.
It knows how numbers are *written*: validate on the server too if you need to
know that one exists. `AppCountryPicker` is also a form field.

```bash
moarch create widget phone-input
moarch create widget country-picker
```

## Lists that load in pages

With Dio, a project has `core/network/paginated.dart` and
`core/utils/paged_list.dart`; `moarch create widget paged-list` adds the widgets.

1. The datasource reads the page with the factory that fits the backend:

   ```dart
   OrderModel order(Object? e) => OrderModel.fromJson(e! as Map<String, dynamic>);

   Paginated.fromPageJson(json, order);    // {page, limit, total, data}
   Paginated.fromOffsetJson(json, order);  // {offset, limit, total, data}
   Paginated.fromCursorJson(json, order);  // {data, next_cursor}
   ```

2. The state holds a `PagedList<T>`, and the notifier or bloc mixes in
   `PagedNotifierMixin` / `PagedBlocMixin` for `loadMore()`. A failed page becomes
   a retry row, not an error screen.
3. The screen draws it:

   ```dart
   AppPagedList<OrderModel>(
     items: state.orders.items,
     hasMore: state.orders.hasMore,
     isLoadingMore: state.orders.isLoadingMore,
     error: state.orders.error,
     onLoadMore: ref.read(ordersNotifierProvider.notifier).loadMore,
     onRefresh: () => ref.refresh(ordersNotifierProvider.future),
     itemBuilder: (context, order) => OrderTile(order: order),
   )
   ```

`AppPagedGrid` takes a `gridDelegate`, and `AppPagedSliver` goes inside a
`CustomScrollView`. Moving from page numbers to cursors only changes step 1. This
replaces [mo_infinite_scroll](https://pub.dev/packages/mo_infinite_scroll).

## Widgets worth explaining

### Calendar

`AppDateInput` picks a date in a form. `moarch create widget calendar` shows the
month itself, over [table_calendar](https://pub.dev/packages/table_calendar):

```dart
AppCalendar(
  selected: _day,
  events: {for (final a in appointments) a.startsAt: 1},   // dots under the day
  onSelected: (day) => setState(() => _day = day),
  onMonthChanged: (first, last) => ref.read(p.notifier).load(first, last),
)
```

- `events` takes any time in the day: 09:00 and 14:00 are two dots on one day.
- `eventColors` maps a day to a list of colors, one dot each, and wins over
  `events` for that day. Three markers at most; then a `+N`.
- `onMonthChanged` gives the month's own first and last day, the range to fetch.
- Without `onSelected` it is read-only. `canChangeFormat` adds the
  month / 2-week / week toggle.

### Action sheet

`moarch create widget action-sheet` is the menu behind a three-dot button, shaped
for each platform:

```dart
final picked = await AppActionSheet.show<String>(
  context,
  title: 'Order #1042',
  actions: [
    const AppSheetAction(label: 'Edit', icon: Icons.edit_outlined, value: 'edit'),
    const AppSheetAction.destructive(
      label: 'Delete',
      icon: Icons.delete_outline,
      value: 'delete',
    ),
  ],
);
```

Dismissing returns `null`. An `onTap` runs after the sheet has closed, so it can
push a route. A destructive row confirms nothing: pair it with
`AppConfirmDialog`.

### Audio player

`moarch create widget audio-player`, over
[just_audio](https://pub.dev/packages/just_audio), owns its player and disposes
it. Every part is a switch, so it fits a podcast screen and a chat bubble:

```dart
AppAudioPlayer(
  source: AppAudioSource.file(recording.path),   // or AppAudioSource.url(…)
  style: AppAudioPlayerStyle.compact,            // one row
  showSkip: false,
  showSpeed: false,
  showRemaining: true,                           // -0:04 rather than the total
)
```

Also `showControls`, `showProgress`, `allowScrub`, `showTimes`, and
`skipBackward` / `skipForward` with any duration. Lock-screen controls are
`just_audio_background`'s job.

### Drag to reorder

`moarch create widget drag-section`. It reports the move, and the list stays
yours:

```dart
AppDragSection(
  items: [
    for (final card in _cards)
      AppDragItem(id: card.id, child: DashboardCard(card)),
    AppDragItem(id: 'new', draggable: false, child: AddTile()),   // pinned
  ],
  onReorder: (from, to) => setState(
    () => _cards = AppDragSection.reorder(_cards, from, to),
  ),
)
```

- Nothing can be dropped past a **pinned** item, so "add" keeps the last slot.
- `orientation: Axis.horizontal` lays it sideways. Each item takes a `size`
  (`AppDragSize.small` / `medium` / `large`) or an exact `extent`.
- A long press starts the drag. `trigger: AppDragTrigger.handle` shows a grip, for
  items that are already tappable.

### Table

`moarch create widget table` is sized for a phone narrower than the data:

```dart
AppTable(
  columns: const [
    AppTableColumn(label: 'Item', flex: 2),
    AppTableColumn.numeric(label: 'Qty', width: 56),
    AppTableColumn.numeric(label: 'Total'),
  ],
  rows: const [
    AppTableRow(cells: ['Coffee', '2', '€7.00']),
    AppTableRow(cells: ['Pastry', '1', '€2.40']),
  ],
  footer: const AppTableRow(cells: ['Total', '3', '€9.40']),
)
```

When the columns' `minWidth` no longer fits, **it pans sideways**. It does not
scroll vertically, so put it in `AppSingleScrollView` or a `ListView`. Rows take
`onTap`, `selected` and a color; pass `widgets` for a chip or an avatar in a cell.

## Every widget

`docs/UI_KIT.md` in your project is the full catalog, with what each one does.

```bash
moarch create widget switch        # one, plus any widget or package it needs
moarch create widget all           # the whole kit + the preview screen
moarch create widget --list        # the catalog in the terminal
```

- **Inputs**: switch, segmented, choice chips, radio group, slider, date and time,
  date range, dropdown, multi-select, checkbox, OTP, rating, file picker, search,
  stepper, phone, calendar, country, signature pad
- **Overlays**: action sheet, toast, confirm dialog, bottom sheet
- **Buttons and icons**: button, text button, icon button, floating button,
  leading icon
- **Layout**: list tile, card, card tile, tag, badge, section header, expansion
  tile, timeline, table, drag section, rich text
- **Feedback**: async view, banner, progress bar, screen lock, skeleton list,
  loading overlay, error and empty views
- **Media**: avatar, image, carousel, audio player
- **Navigation**: app bar, bottom nav, tabs, drawer, nav rail, step indicator
