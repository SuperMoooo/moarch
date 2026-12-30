# Design system

The tokens, the theme and the UI kit.

`moarch init` sets up the design foundation — tokens (spacing, radius, opacities,
a wired-up type scale, colors) in `core/constants/app_design.dart`, an `AppTheme`
built from them, and a **lean common set** of widgets under `lib/shared/widgets/`: inputs (`AppInput`,
`AppInputFormat`, `AppInputStyle`, `InputTitle`), `AppButton`, `AppLeadingIcon`, the
state screens (`AppAsyncView`, `ErrorView`, `EmptyView`, `AppLoadingData`) and
overlays (`AppToast`, `AppConfirmDialog`, dialog/bottom-sheet helpers).

Three layers, so there is one place to change each thing:

| Layer | Holds | Change it to |
|---|---|---|
| `AppDesign` | Raw values: palette, spacing, radii, opacities, motion | Re-skin the app |
| `AppTheme`, `AppStatusColors`, `AppShadows` | What Material and the kit draw with, per brightness | Change how a role is used |
| A widget's `variant`, `type`, `shape`, `size` | One look, at one call site | Change one place on one screen |

The options are one vocabulary for the whole kit, in
`shared/widgets/app_variants.dart`: `AppVariant` (primary, secondary, tertiary,
danger), `AppShape` (square, rounded, pill) and `AppSize` (small, medium,
large). Everything with corners takes a `shape`: cards, tags, banners, toasts,
sheets, dialogs, tabs, tables, avatars, calendar days.

**Corners are one setting.** `static const AppCorners corners =
AppCorners.rounded;` in `AppDesign` — `square`, `soft` (half) or
`rounded` — drives every radius token, so the theme and every widget (cards,
sheets, dialogs, inputs, buttons, chips, tabs, toasts, pills) follow it, and
icon buttons go square in a square app. True circles (avatars, radios, an
explicit `circle`) stay round. For the one widget that differs, pass
`shape: AppShape.square`.

The palette is laid out by the **60-30-10 rule**:

- **60%** is `surface`, the background.
- **30%** is the `surfaceContainer*` layers, `onSurfaceMuted` and `outline`:
  cards, bars, inputs and secondary text.
- **10%** is `primary`: the main action, selected and focused states, and
  progress. It is the only accent.

`AppVariant.secondary` is a tonal neutral and `.tertiary` an outline,
so a screen never has three competing accents. The colors moarch ships pass
WCAG AA. The comment at the top of `app_design.dart` lists the pairs to
check when you put your brand in.

What the kit, the validators and the errors say ("Try again", "This field is
required") is `AppTexts`, in `core/constants/app_texts.dart`. A localized
project gets it in English and Portuguese, and it follows the app's language.

`AppInput` is driven by an `AppInputFormat`: one enum that picks the keyboard, the
input formatters that shape the value as it is typed, the autofill hints and the
validation rule together.

```dart
AppInput(label: 'Amount', format: AppInputFormat.money)      // 1,234.50
AppInput(label: 'Card', format: AppInputFormat.creditCard)   // 4111 1111 1111 1111
AppInput(label: 'Expiry', format: AppInputFormat.cardExpiry) // 12/25

AppInputFormat.money.unformat(controller.text)               // '1234.50'
```

## A screen describes its content once

Every generated feature used to hand-roll the same mapping: `.when(...)`, a
`Skeletonizer` over a nullable body, an `ErrorView`, and a `ref.listen` with
`// SHOW UI ERROR` left in it. `AppAsyncView` and `ref.listenAction` are that
mapping, so the view is only the part that differs:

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

`AppAsyncView` draws whichever of the four states the value is in, and **a reload
does not blank the screen**: once there is data, a later loading or error state
leaves it on screen instead of replacing a list mid-read with a spinner. It
builds inline, so the `Scaffold` keeps its app bar throughout. An error that
carries no message of its own shows no detail — a stringified exception tells the
user nothing and leaks how the app is put together.

The skeleton is its own widget, `presentation/widgets/<name>_skeleton.dart`,
which `moarch create feature` writes beside the view. Skeletonizer shimmers the
widget tree it is given, so the skeleton draws **real rows over fake data**: a
list of stand-in models whose text comes from skeletonizer's `BoneMock`, whose
length is the width of the bone drawn over it. Keep its rows in step with
`_body` and the loading state stays the real layout arriving rather than a
spinner interrupting:

```dart
class OrdersSkeleton extends StatelessWidget {
  const OrdersSkeleton({super.key});

  static final _items = List.generate(
    8,
    (_) => OrdersModel.empty().copyWith(name: BoneMock.name),
  );

  @override
  Widget build(BuildContext context) => ListView.separated(
    physics: const NeverScrollableScrollPhysics(),
    itemCount: _items.length,
    separatorBuilder: (context, index) => const Divider(height: 1),
    itemBuilder: (context, index) => OrderTile(_items[index]),
  );
}
```

The value can come from anywhere. A notifier, a `FutureProvider` and a
`StreamProvider` all hand back an `AsyncValue`; for the sources that never became
a provider — a Firestore query, a socket, a one-off fetch — there are two more
constructors that take the source itself:

```dart
AppAsyncView<List<Order>>.stream(
  stream: repository.watchOrders(),
  isEmpty: (orders) => orders.isEmpty,
  builder: (context, orders) => OrderList(orders),
)

AppAsyncView<Order>.future(
  future: repository.fetchOrder(id),
  builder: (context, order) => OrderDetail(order),
)
```

Same four states, same copy, same retry — only where the data comes from
changes. The subscription is the widget's: it starts with the element, is
cancelled with it, and is swapped when a different stream is passed. It holds
the same line on refreshes too, so a stream that errors, or one replaced by
another, keeps what it had already emitted on screen. A `Future` that completes
after the screen moved on is dropped rather than drawn over what came next.

`listenAction` reads the one-shot `error` / `success` fields the generated state
already clears on every `copyWith`, and toasts whichever arrived — one outcome
per action, never both. Pass `onError` / `onSuccess` to navigate or log instead;
that *replaces* the toast, so a screen that pops on success does not also flash a
message on the way out.

Not every result of an action is a message, so the same extension has
`listenChange` for the rest of them — select any value off the state and be
called once when it appears or changes:

```dart
ref.listenChange<OrdersState, String>(
  context,
  ordersNotifierProvider,
  select: (state) => state.createdOrderId,
  onChange: (id) => ref.read(routerProvider).push(AppRoutes.orderOf(id)),
);
```

A null selection means there is nothing to react to, so a request the notifier
has cleared does not fire again — `(state) => state.isDone ? true : null` is how
a plain flag says *now*. The notifier reports what happened; the screen decides
what to do about it, which is what keeps routes, focus and controllers out of
the notifier.

All of it is part of `moarch init`, and `moarch create feature` writes it into a
project that lacks it rather than generating a view that cannot compile.

## Lists that load in pages — page, offset or cursor

A project with Dio gets `lib/core/network/paginated.dart` and
`lib/core/utils/paged_list.dart`, and `moarch create widget paged-list` adds
the infinite-scroll widgets. This is where
[mo_infinite_scroll](https://pub.dev/packages/mo_infinite_scroll) went. The
package kept its pages in its own controller. Here they live in the notifier
or bloc state, like the rest of a screen's data.

The datasource reads the envelope with whichever factory fits the backend, and
`Paginated.next` holds the key of the next page. Nothing above the datasource
reads that key: the repository returns it, the state stores it and the mixin
passes it back. So moving an endpoint from page numbers to cursors only
changes the datasource.

```dart
OrderModel order(Object? e) => OrderModel.fromJson(e! as Map<String, dynamic>);

Paginated.fromPageJson(json, order);    // {page, limit, total, data}
Paginated.fromOffsetJson(json, order);  // {offset, limit, total, data}
Paginated.fromCursorJson(json, order);  // {data, next_cursor}
```

The state holds a `PagedList<T>`. The first page loads like any other screen
data, and `AppAsyncView` / `AppStatusView` draw its skeleton, error and empty
states. A notifier mixes in `PagedNotifierMixin` and a bloc mixes in
`PagedBlocMixin`. Each provides `loadMore()`, which loads one page at a time,
turns a failure into a retry row instead of an error screen, and drops a page
that finishes loading after the list was refreshed.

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

`AppPagedGrid` takes a `gridDelegate`. `AppPagedSliver` (and
`AppPagedSliver.grid`) goes inside a `CustomScrollView` with other slivers.
All three start loading the next page a few items before the end, and support
pull-to-refresh on vertical lists.

## Phone numbers mask themselves, per country

`moarch create widget phone-input` adds `AppPhoneInput`: a field that punctuates
what is typed the way the selected country writes numbers, with a searchable
country picker built into its prefix.

```dart
AppPhoneInput(
  initialCountry: 'PT',
  onChanged: (number) => _phone = number.e164,   // '+351912345678'
)
```

The field holds only the *national* number — `912 345 678` in Portugal,
`(555) 010 9999` in the US — so the calling code can never be typed twice or
deleted by accident. Changing country re-masks what is already there instead of
clearing it.

It ships a table of **238 countries** (`AppCountry`), each carrying every shape
its numbering plan allows rather than one mask: Hungary takes 8 or 9 digits,
Germany 10 through 13, so the mask widens as the number grows. Validation holds
a number to those exact lengths — Armenia accepts 8 or 10 digits and refuses the
9 in between, which a generic 7-to-15 check would pass. Flags are derived from
the ISO code, so there are no assets to ship.

```dart
AppCountries.byIso('PT')!.format('912345678')  // '912 345 678'
AppCountries.split('+351912345678')            // (Portugal, '912345678')
AppCountries.initial = AppCountries.byIso('PT')!;  // move the default
```

Numbering plans are a good description of how numbers are *written*, not a
replacement for libphonenumber — validate server-side too if you need
carrier-level correctness.

## When the month is the content, not an answer in a form

`AppDateInput` opens the platform picker, which is what a date-shaped *field*
wants. An agenda, a booking screen or a streak wants the grid itself, and that
is `moarch create widget calendar` — a wrapper over
[table_calendar](https://pub.dev/packages/table_calendar) that keeps its sixty
parameters out of your screens.

```dart
AppCalendar(
  selected: _day,
  events: {for (final a in appointments) a.startsAt: 1},   // dots under the day
  onSelected: (day) => setState(() => _day = day),
  onMonthChanged: (first, last) => ref.read(p.notifier).load(first, last),
)
```

Two `DateTime`s in the same day are not equal, which is the usual reason a
marker never appears — so `events` is **re-keyed to the day** each entry falls
on. Pass the instants your data already carries; two appointments at 09:00 and
14:00 count as two dots on one day rather than missing the grid entirely.

Those dots are the accent color. When they mean different things — a status, a
category, which calendar an entry came from — name the day in `eventColors`
instead and it draws one dot per color:

```dart
AppCalendar(
  selected: _day,
  eventColors: {
    for (final a in appointments) a.startsAt: [a.status.color],
  },
  onSelected: (day) => setState(() => _day = day),
)
```

A day named there takes both its dots and how many of them from that list, so
there is no count to keep in sync; `events` still speaks for every day that is
not named — including a day named with an empty list, since `{day: []}` says
nothing rather than blanking a count. Three markers is the cap either way, and
a day with more spends its last one on a `+N` — four events never looks the
same as three.

`onMonthChanged` reports the *month's* own bounds, not the six weeks drawn
around it — the range you actually want to fetch events for. Colors come from
`AppVariant` like the rest of the family, `canChangeFormat` offers the
month/2-week/week toggle (and only then is a vertical swipe live), and leaving
`onSelected` off makes it a read-only display.

## One sheet for "what do you want to do with this?"

`moarch create widget action-sheet` adds `AppActionSheet` — the thing behind a
three-dot button or a long press. Material rows on Android, the iOS grouped
cards everywhere else, off the same split `AppDateInput` uses for its pickers.

```dart
final picked = await AppActionSheet.show<String>(
  context,
  title: 'Order #1042',
  actions: [
    const AppSheetAction(label: 'Edit', icon: Icons.edit_outlined, value: 'edit'),
    const AppSheetAction(label: 'Share', icon: Icons.ios_share, value: 'share'),
    const AppSheetAction.destructive(
      label: 'Delete',
      icon: Icons.delete_outline,
      value: 'delete',
    ),
  ],
);
```

Dismissing resolves to `null`, so a `switch` on the result has one honest "the
user backed out" branch. A row can carry an `onTap` instead of a `value`, and
it runs **after** the sheet has closed — a handler that pushes a route while
the sheet is still closing otherwise fights the navigator for it. Destructive
rows are drawn in the theme's error color and confirm nothing on their own:
pair one with `AppConfirmDialog` when the answer should be deliberate.

Unlike `AppDialogs` and `AppBottomModals` it takes a `BuildContext` rather than
the router's navigator key, so it costs the project no GoRouter.

## Audio you configure rather than wire

`moarch create widget audio-player` adds `AppAudioPlayer` over
[just_audio](https://pub.dev/packages/just_audio). It owns the `AudioPlayer`,
loads the source and disposes both, so a screen never holds a controller.

```dart
AppAudioPlayer(
  source: const AppAudioSource.url('https://example.com/episode.mp3'),
  title: 'Episode 12',
  showSpeed: true,
)
```

**Every part is a switch**, which is what makes one widget serve a podcast
screen and a voice note in a chat bubble:

```dart
AppAudioPlayer(
  source: AppAudioSource.file(recording.path),
  style: AppAudioPlayerStyle.compact,   // one row
  showSkip: false,                      // a 6-second note has nothing to skip
  showSpeed: false,
  showRemaining: true,                  // -0:04 rather than the total
)
```

`showControls`, `showProgress`, `allowScrub`, `showTimes` and `showSpeed` are
independent, and the skip buttons take **durations rather than a fixed 15/30** —
the number is drawn inside the arrow, so any interval works without an icon per
value:

```dart
AppAudioPlayer(
  source: ...,
  skipBackward: const Duration(seconds: 10),
  skipForward: const Duration(seconds: 10),
)
```

Buffered progress rides in the bar's secondary track, a scrub is not dragged
back by the position stream mid-drag, and a finished clip restarts on the next
tap rather than sitting at the end. It plays audio and nothing else — the same
split `just_audio` makes; lock-screen controls are `just_audio_background`'s
job and adding it changes nothing here.

## Children you can drag into a new order

`moarch create widget drag-section` adds `AppDragSection`. It reports the move
and nothing else — the list stays yours, so it can live in a notifier, in
storage, or on a server without the widget holding a second copy of the truth.

```dart
AppDragSection(
  items: [
    for (final card in _cards)
      AppDragItem(id: card.id, child: DashboardCard(card)),
  ],
  onReorder: (from, to) => setState(
    () => _cards = AppDragSection.reorder(_cards, from, to),
  ),
)
```

Each item says how big it is and whether it moves; the section says which way
it runs:

```dart
AppDragSection(
  orientation: Axis.horizontal,
  items: [
    AppDragItem(id: 'a', size: AppDragSize.large, child: ChartCard()),
    AppDragItem(id: 'b', size: AppDragSize.small, child: TotalCard()),
    AppDragItem(id: 'new', draggable: false, child: AddTile()),   // pinned
  ],
  onReorder: _move,
)
```

**A pinned item is a wall, not just an item that cannot be picked up** —
nothing can be dropped past it, so the "add" tile above keeps the last slot
however the rest are shuffled. `AppDragSize.small/medium/large` come from
`AppDragSizes` (retune the whole section at once), or give one item an exact
`extent`.

A long press starts the drag by default, because an immediate listener over the
item's whole surface fights the scroll; `trigger: AppDragTrigger.handle` puts a
grip on the trailing edge instead, for an item that is already tappable.

`onReorder` hands you indices **ready to use** — measured against the list
with the dragged item taken out, and stopped at any pinned item in the way —
and `AppDragSection.reorder` does the remove-and-insert.

## A table that fits a phone

`moarch create widget table` adds `AppTable` — no dependency, and sized for a
screen narrower than the data.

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

Columns are fixed (`width`) or flexible (`flex`), and a flexible one never
squeezes below its `minWidth`. Past the point where the minimums no longer fit,
**the table pans sideways** instead of crushing the columns further.

`AppTableColumn.numeric` right-aligns and switches on tabular figures, so a
column of money reads down cleanly. Rows take `onTap`, `selected` and a colour
of their own; `striped`, `showRowDividers`, `showColumnDividers`, `showBorder`
and `density` decide the rest. Cells are strings by default, or pass `widgets`
for a chip or an avatar.

It deliberately **does not scroll vertically** — a table that owns a vertical
scroll cannot sit in a page that also scrolls without one of them being wrong.
Drop it into `AppSingleScrollView` or a `ListView`.

## One country list, two ways in

`moarch create widget country-picker` adds `AppCountryPicker` over the same
238-country `AppCountry` table `AppPhoneInput` reads. As a field:

```dart
AppCountryPicker(
  label: 'Country',
  selectedIso: _iso,
  required: true,
  onChanged: (country) => setState(() => _iso = country.iso),
)
```

Or as a sheet on its own, from anywhere that is not a form:

```dart
final country = await AppCountryPicker.show(context, selectedIso: _iso);
```

`show` is **the single place the country sheet is configured** — the flag
leading each row, the calling code trailing it, and the ranked search that makes
`PT` find Portugal rather than the first country whose name contains those
letters. `AppPhoneInput` now opens that same sheet for its prefix instead of
carrying its own copy, so the two cannot drift apart.

It hands back the whole `AppCountry` rather than a code, since the caller
usually wants the dial code or the flag too. `display` picks what the closed
field reads as — `🇵🇹 Portugal`, the name alone, `🇵🇹 +351`, or just the flag —
and `countries` narrows the list to the ones you ship to.

## Long lists get a search instead of a menu

A menu stops being usable somewhere around thirty options, so past that an
`AppDropdownInput` opens a `SearchPickerSheet` instead — the same field, the
same callback, a list you can type into. It counts its own options and decides;
`searchable: true` or `false` overrules it for one field, and
`AppInputConfig.searchableThreshold` moves the line for the whole app.

```dart
AppDropdownInput<CategoryModel>(
  label: 'Category',
  items: categories,
  idOf: (c) => c.id,
  labelOf: (c) => c.name,
  required: true,
  selectedId: _categoryId,
  onChanged: (id) => setState(() => _categoryId = id),
  onSelected: (category) => _prefillFrom(category),
  onCleared: () => setState(() => _categoryId = null),
)
```

Either form is a real form field: `required: true` is rejected by
`Form.validate()`, and `validator` replaces the rule.

`AppMultiSelectInput` is the same field in the plural — the same item list,
the same sheet with a checkbox on every row, and a `maxSelected` the sheet
enforces as you tick rather than leaving to the form to refuse afterwards:

```dart
AppMultiSelectInput<TagModel>(
  label: 'Tags',
  items: tags,
  idOf: (t) => t.id,
  labelOf: (t) => t.name,
  selectedIds: _tagIds,
  maxSelected: 3,
  required: true,
  onChanged: (ids) => setState(() => _tagIds = ids),
)
```

It hands back the whole selection in `items` order, and shows it as removable
chips, as labels, or as "3 selected".

## `required` means the form actually refuses

Every input that takes `required` enforces it — the text, phone, dropdown, date
and time fields, and the controls that carry a selection rather than text:

```dart
AppCheckboxLabel(
  label: 'Accept the terms',
  value: _accepted,
  required: true,          // Form.validate() fails until it is ticked
  onChanged: (v) => setState(() => _accepted = v),
)

AppRadioGroup<Plan>(
  values: Plan.values,
  groupValue: _plan,
  labelOf: (p) => p.name,
  required: true,          // ...until one is chosen
  onChanged: (p) => setState(() => _plan = p),
)
```

A checkbox has no border to turn red and no helper line to explain itself, so
these render the message underneath through `SelectionFormField` — which is
exposed, if you want to put a control of your own into a form the same way.

## One file decides how every input looks

`shared/widgets/inputs/app_input_config.dart` is the whole family's answer to
"where does the label go, and what does a field look like by default?" — read by
`AppInput`, the date/time/dropdown/OTP fields, and the checkbox, switch,
segmented, chips, radio, slider, stepper and search widgets alike.

Edit the literal in that file and you are done — no wiring, no `main()`:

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

It stays assignable for what a literal can't do — a flavor or white-label build
picking at startup (`AppInputConfig.defaults = ...` before `runApp`).

Any field still overrides it: `AppInput(label: 'Email', labelMode: AppInputLabelMode.above)`.

It also owns the numbers that used to be private constants — border widths, the
resting-border and fill opacities, and the font/icon/padding metrics behind
`small` / `medium` / `large`. Raw sizes stay in `AppDesign`; the config
decides which token each input size picks.

It configures inputs and nothing else: a tab bar or a calendar takes its color
from its own `variant`. What it deliberately does **not** own is color.
`AppInputConfig.variant` starts at `null`, and that null is the rule the whole
kit is painted by:

> **No variant means the theme paints it.** A checkbox with no variant is
> colored by `checkboxTheme`, a card by `cardTheme`, a chip by `chipTheme`, a
> field by `inputDecorationTheme` — so `lib/config/theme/app_theme.dart` is the
> one file that restyles the app. Naming a variant hands that widget's colors
> back to the kit: `AppInput(label: 'Amount', variant: AppVariant.danger)`
> is danger-colored whatever the theme says.

Geometry stays the kit's either way — `AppInputType`, `AppShape` and
`AppSize` decide a field's borders and padding, because a theme has no way
to describe four variants at once. A filled field with no variant takes
`inputDecorationTheme.fillColor` **untinted**, which is the same color `AppCard`
paints, so a field and a card standing next to each other match.

## Read-only is not disabled

Every widget in the kit that holds a value takes `readOnly` alongside its
enabled/`onChanged` switch, and the two say different things:

```dart
AppCheckboxLabel(label: 'Terms', value: true)                    // greyed out
AppCheckboxLabel(label: 'Terms', value: true, readOnly: true)    // normal, inert
```

A disabled control greys itself out because its value is not the user's to set
yet. A read-only one keeps every color at full strength — the value it is
showing is real and worth reading — and simply stops answering, to the pointer
and to the keyboard both. It also keeps validating, so a `required` field the
user cannot reach still fails the form rather than passing quietly.

`readOnly: true` is the whole of what you write. No callback is required, and
none has to be invented: a `Checkbox`, a `Switch` or a `Slider` greys itself out
the moment its callback goes null, so each control hands Material a no-op of its
own — one the read-only gate guarantees is never reached. The picker-backed
fields assert that a field the user *can* pick in was given an `onChanged`, so
the looser signature cannot quietly hide a forgotten one.

Everything else in the kit is one command away, catalogued in the generated
`docs/UI_KIT.md`:

```bash
moarch create widget switch        # AppSwitch (+ any widgets it depends on)
moarch create widget otp           # AppOtpInput
moarch create widget all           # the whole kit + the DesignSystemView preview
moarch create widget --list        # print the catalog in the terminal
```

Widget dependencies are pulled in automatically, and any pub package a widget needs
(`cached_network_image` for avatars/images) is added to `pubspec.yaml`.

The kit covers:

- **inputs** — switch, segmented, choice chips, radio group, slider, date/time,
  date range, dropdown (searchable on request), multi-select, checkbox, OTP,
  rating, file picker, `AppSearchField`, `AppStepper` (quantity −/+),
  `AppPhoneInput` (per-country masking), `AppCalendar` (inline month),
  `AppCountryPicker` (238 countries)
- **overlays** — `AppActionSheet` (platform-shaped), `AppToast`,
  `AppConfirmDialog`, `AppBottomSheetScaffold`, dialog/bottom-sheet helpers
- **buttons & icons** — `AppButton`, `AppTextButton` (the quiet, text-first
  action), `AppLeadingIcon`, `AppIconButton`, `AppFab`
- **layout** — `AppListTile`, `AppCard`, `AppCardTile`, `AppTag`, `AppBadge`,
  `AppSectionHeader`, `AppExpansionTile`, `AppTimeline`, `AppTable`,
  `AppDragSection`, `AppRichText` (a style and a tap handler per span, with the
  recognizers handled for you)
- **feedback** — `AppAsyncView`, `ref.listenAction` / `ref.listenChange`,
  `AppBanner`, `AppProgressBar`, `AppScreenLock`, skeleton list, loading
  overlay, `ErrorView`, `EmptyView`
- **media** — `AppAvatar`, `AppImage`, `AppCarousel`, `AppAudioPlayer`
- **navigation** — `AppAppBar`, `AppBottomNav` (Material 3, classic, pill or
  dot; labels beside, below or nowhere; each of which can float as a stadium,
  rounded or square card), `AppTabs`, `AppDrawer`,
  `AppNavRail` / `AppAdaptiveNav`, `AppStepIndicator`

Every control shares one vocabulary — `variant`, `type`, `shape`, `size` — and
`moarch create widget design-system` (or `all`) generates a screen previewing them
all. It renders with the same `AppTheme` `main.dart` uses — so what you see there
is what ships: edit `lib/config/theme/app_theme.dart` and the preview follows
(with a light/dark toggle in its app bar when the project has both themes). Set
`AppDesign.displayFont` and `AppDesign.bodyFont` to restyle the whole app's
typography from one place: `init` bundles Familjen Grotesk for headings and
Figtree for text (Google Fonts, Open Font License) in `assets/fonts/`, so the
app needs no network to draw them.

## One theme, or two

A project scaffolds with **one brand palette**: `AppDesign` declares a single
set of colors and `AppTheme` has a single `light` getter that `main.dart` hands
to `MaterialApp`. That is the common case, and it keeps the file you actually
edit — the palette — half the size.

Tick **Dark theme + theme mode switch** in the `init` checklist to get the
other half: a `*Dark` counterpart for every color token, an `AppTheme.dark`
built from them, and `darkTheme` wired into `main.dart`. The design-system
preview gets its toggle.

It also brings the user's light / dark / system choice, saved across launches.
`core/services/theme_mode_service.dart` holds it — `themeModeProvider` on
Riverpod, `ThemeModeCubit` on bloc — and `main.dart` watches it for `themeMode`.
A settings screen changes it with
`ref.read(themeModeProvider.notifier).setMode(ThemeMode.dark)` or
`context.read<ThemeModeCubit>().setMode(ThemeMode.dark)`. It is stored through
`PreferencesService` (`core/services/preferences_service.dart`), a small
wrapper over shared_preferences for any non-secret setting. The locator loads
it before `runApp`, so the first frame already has the saved theme, with no
flash of the wrong one. Tokens stay in `TokenStorage`. With one palette there
is nothing to choose between, so there is no switch either.

Success, warning and info have no slot in `ColorScheme`, so they live in
`AppStatusColors` (`config/theme/app_status_colors.dart`), a `ThemeExtension`
that each `ThemeData` registers. A widget reads `context.statusColors.success`
and gets the right value for the current brightness. `AppToast`, `AppTag` and
`AppBanner` read it, which is what makes them follow a dark theme.

`AppShadows` (`config/theme/app_shadows.dart`) does the same for elevation:
`context.shadows.card` under a card or a floating bar, `context.shadows.overlay`
under a toast, both stronger on a dark theme.

`AppDesign` also carries the motion curves: `curveStandard` for movement on
screen, and `curveEnter` / `curveExit` for things arriving and leaving.

Either way it is reversible, and moarch reads the scope off `app_theme.dart`
rather than remembering it, so `moarch update` keeps regenerating what the
project actually is:

```bash
moarch create theme --dark      # add the dark half (and the switch) to a one-theme project
moarch create theme --no-dark   # drop it again
moarch create theme --dark -d   # ...or just print the diff first
```

The palette and everything reading it are generated against each other, so the
switch is all of those files at once. Files moarch wrote and nobody edited are
rewritten silently; if you have edited one, nothing is written and the diffs are
yours to apply (or `--force`).
