import 'dart:io';

import 'package:path/path.dart' as p;

import '../templates/core/core_templates.dart';
import '../templates/ui/adapt_templates.dart';
import '../templates/bloc/async_templates.dart' as bloc_async;
import '../templates/riverpod/async_templates.dart';
import '../templates/ui/audio_templates.dart';
import '../templates/ui/calendar_templates.dart';
import '../templates/ui/content_templates.dart';
import '../templates/ui/country_templates.dart';
import '../templates/ui/dialogs_templates.dart';
import '../templates/ui/drag_templates.dart';
import '../templates/ui/inputs_templates.dart';
import '../templates/riverpod/maintenance_templates.dart';
import '../templates/riverpod/update_gate_templates.dart'
    as riverpod_update
    show UpdateGateTemplates;
import '../templates/ui/modals_templates.dart';
import '../templates/ui/navigation_templates.dart';
import '../templates/ui/paged_templates.dart';
import '../templates/ui/phone_templates.dart';
import '../templates/ui/product_widgets_templates.dart';
import '../templates/ui/shared_templates.dart';
import '../templates/stack_templates.dart';
import '../templates/ui/table_templates.dart';
import '../templates/ui/text_templates.dart';
import 'dart_source.dart';
import 'project_file.dart';
import 'state_management.dart';

/// The project options a widget's source can vary with.
///
/// A widget that reads one of these is generated differently per project, so
/// every caller — `init` from its checklist, `create widget` and `update` from
/// what is on disk — has to agree on the answer. Passing this around is what
/// keeps them from drifting.
class WidgetVariants {
  /// Creates a variant set. Everything defaults to absent.
  const WidgetVariants({
    this.hasBiometric = false,
    this.hasFirestore = false,
    this.hasDio = false,
    this.hasDarkTheme = false,
    this.hasPreferences = false,
    this.apiEndpoints = const {},
    this.stateManagement = StateManagement.riverpod,
  });

  /// Reads the options back off a project's `lib/`, for the callers working
  /// from a directory rather than from a checklist.
  ///
  /// Reads every option now, so a file that cannot be read stops the caller
  /// before it writes anything.
  factory WidgetVariants.detect(String libPath) {
    final detected = WidgetVariants.detectLazily(libPath);
    return WidgetVariants(
      hasBiometric: detected.hasBiometric,
      hasFirestore: detected.hasFirestore,
      hasDio: detected.hasDio,
      hasDarkTheme: detected.hasDarkTheme,
      hasPreferences: detected.hasPreferences,
      apiEndpoints: detected.apiEndpoints,
      stateManagement: detected.stateManagement,
    );
  }

  /// [WidgetVariants.detect], except that each option is read the first time
  /// a template asks for it: a file no template needs is never opened.
  factory WidgetVariants.detectLazily(String libPath, {ReadProjectFile read}) =
      _LazyWidgetVariants;

  /// The constant names `lib/core/constants/api_constants.dart` declares —
  /// see [CoreTemplates.endpointLiterals] for why a widget has to ask.
  static Set<String> apiEndpointsIn(
    String libPath, {
    ReadProjectFile read = readProjectFile,
  }) {
    final file = File(
      p.join(libPath, 'core', 'constants', 'api_constants.dart'),
    );
    return file.existsSync()
        ? CoreTemplates.declaredEndpoints(read(file))
        : const {};
  }

  /// Whether `lib/config/theme/app_theme.dart` declares a `dark` theme.
  ///
  /// Read off the file rather than off a package or a path: both themes live
  /// in the one file a project always has, so its content is the only thing
  /// that says which halves of `AppDesign` exist.
  static bool hasDarkThemeIn(
    String libPath, {
    ReadProjectFile read = readProjectFile,
  }) {
    final file = File(p.join(libPath, 'config', 'theme', 'app_theme.dart'));
    return file.existsSync() &&
        RegExp(r'ThemeData\s+get\s+dark\b').hasMatch(read(file));
  }

  /// `firebase_providers.dart` is generated for Firebase Auth too, so its
  /// presence alone does not mean there is a Firestore instance to read.
  ///
  /// The pubspec is the fallback, and the only record for a project whose
  /// signpost was deleted.
  static bool _hasFirestoreSource(String libPath, ReadProjectFile read) {
    final file = File(
      p.join(libPath, 'config', 'firebase', 'firebase_providers.dart'),
    );
    if (file.existsSync() && read(file).contains('getIt<FirebaseFirestore>')) {
      return true;
    }
    final pubspecFile = File(
      p.join(p.dirname(p.absolute(libPath)), 'pubspec.yaml'),
    );
    return pubspecFile.existsSync() &&
        RegExp(
          r'^\s+cloud_firestore:',
          multiLine: true,
        ).hasMatch(read(pubspecFile));
  }

  /// `core/security/biometric_service.dart` was generated — `AppButton` can
  /// gate a press on it.
  final bool hasBiometric;

  /// Firestore is available, so a backend flag can be watched live.
  final bool hasFirestore;

  /// The Dio client was generated, so a backend flag can be polled.
  final bool hasDio;

  /// `AppTheme.dark` was generated, so the `*Dark` half of `AppDesign`
  /// exists and a widget may pick its colors per brightness.
  final bool hasDarkTheme;

  /// `PreferencesService` was generated, so a widget can remember an answer.
  final bool hasPreferences;

  /// The constants `ApiConstants` declares. A gate whose config path is not
  /// among them is written with the literal path instead.
  final Set<String> apiEndpoints;

  /// The stack the project's state-bearing widgets are generated against —
  /// AppAsyncView, the action listener, the maintenance gate and AppButton
  /// all read it.
  final StateManagement stateManagement;

  /// Shorthand the variant templates branch on.
  bool get hasBloc => stateManagement.isBloc;

  /// This set with [hasDarkTheme] replaced — what `create theme` renders the
  /// kit against, since the theme it reads off disk is the one being switched.
  WidgetVariants copyWith({bool? hasDarkTheme}) => WidgetVariants(
    hasBiometric: hasBiometric,
    hasFirestore: hasFirestore,
    hasDio: hasDio,
    hasDarkTheme: hasDarkTheme ?? this.hasDarkTheme,
    hasPreferences: hasPreferences,
    apiEndpoints: apiEndpoints,
    stateManagement: stateManagement,
  );
}

/// The options of the project owning [_libPath], each read on first use.
class _LazyWidgetVariants implements WidgetVariants {
  _LazyWidgetVariants(
    this._libPath, {
    ReadProjectFile read = readProjectFile,
    bool? hasDarkTheme,
  }) : _read = read,
       _darkThemeOverride = hasDarkTheme;

  final String _libPath;
  final ReadProjectFile _read;
  final bool? _darkThemeOverride;

  @override
  late final bool hasBiometric = File(
    p.join(_libPath, 'core', 'security', 'biometric_service.dart'),
  ).existsSync();

  @override
  late final bool hasFirestore = WidgetVariants._hasFirestoreSource(
    _libPath,
    _read,
  );

  @override
  late final bool hasDio = File(
    p.join(_libPath, 'core', 'network', 'dio_client.dart'),
  ).existsSync();

  @override
  late final bool hasDarkTheme =
      _darkThemeOverride ??
      WidgetVariants.hasDarkThemeIn(_libPath, read: _read);

  @override
  late final bool hasPreferences = File(
    p.join(_libPath, 'core', 'services', 'preferences_service.dart'),
  ).existsSync();

  @override
  late final Set<String> apiEndpoints = WidgetVariants.apiEndpointsIn(
    _libPath,
    read: _read,
  );

  @override
  late final StateManagement stateManagement = StateManagement.detect(
    _libPath,
    read: _read,
  );

  @override
  bool get hasBloc => stateManagement.isBloc;

  @override
  WidgetVariants copyWith({bool? hasDarkTheme}) => _LazyWidgetVariants(
    _libPath,
    read: _read,
    hasDarkTheme: hasDarkTheme ?? _darkThemeOverride,
  );
}

/// One entry in the shared-widget kit: everything needed to generate a widget
/// on demand and to document it in `docs/UI_KIT.md`.
class WidgetSpec {
  /// Creates a widget catalog entry.
  WidgetSpec({
    required this.name,
    required this.title,
    required this.file,
    required this.template,
    required this.category,
    required this.description,
    this.variantTemplate,
    this.dir = 'widgets',
    this.deps = const [],
    this.packages = const [],
    this.common = false,
    this.needsRouter = false,
    this.needsPreferences = false,
    this.stacks = const {},
  });

  /// CLI slug, e.g. `switch` → `moarch create widget switch`.
  final String name;

  /// Human-facing class name, e.g. `AppSwitch`.
  final String title;

  /// Path relative to the widget's [dir], e.g. `inputs/app_switch.dart`.
  final String file;

  /// The directory under `lib/shared/` this entry is written into.
  ///
  /// `widgets` for the kit itself, and `views` for the one entry that is a
  /// route rather than a piece of the kit: a screen belonging to no feature.
  final String dir;

  /// Path relative to `lib/`, forward-slash form: what the manifest keys on
  /// and what the CLI prints.
  String get libFile => 'shared/$dir/$file';

  /// Absolute path to this entry inside a project's [libPath].
  String pathIn(String libPath) => p.join(libPath, 'shared', dir, file);

  /// Produces the widget's source in its plainest form — no options taken.
  ///
  /// Used for the catalog doc and by any caller that has no project to read
  /// options off. Generators go through [WidgetCatalog.sourceFor] instead.
  final String Function() template;

  /// Produces the widget's source for a project, when it varies with one.
  ///
  /// Null for the widgets that read the same everywhere, which is most of
  /// them. Never call it directly — [WidgetCatalog.sourceFor] falls back to
  /// [template] when it is absent.
  final String Function(WidgetVariants variants)? variantTemplate;

  /// Grouping used by the generated catalog doc.
  final String category;

  /// One-line summary for the catalog doc.
  final String description;

  /// Other widget [name]s this one imports (pulled in automatically).
  final List<String> deps;

  /// pubspec dependency lines this widget needs, e.g. `cached_network_image: `.
  final List<String> packages;

  /// Generated by `moarch init` out of the box.
  final bool common;

  /// Imports `config/router/app_router.dart` — needs the GoRouter option.
  final bool needsRouter;

  /// Imports `core/services/preferences_service.dart` and reads it from the
  /// locator. `init` writes that service only with the onboarding or dark
  /// theme option, so `create widget` must bring it along or leave the widget
  /// out — the file does not compile without it.
  final bool needsPreferences;

  /// The stacks this widget exists for. Empty means every stack.
  ///
  /// A widget that only makes sense in one of them is not generated in the
  /// other, rather than generated and left uncompilable: `AppAsyncView` maps
  /// Riverpod's opaque `AsyncValue` onto four screens, and a bloc project has
  /// a sealed state a `switch` already covers.
  final Set<StateManagement> stacks;

  /// Whether this widget belongs in a project using [stateManagement].
  bool supports(StateManagement stateManagement) =>
      stacks.isEmpty || stacks.contains(stateManagement);
}

/// The shared-widget kit `moarch` can scaffold: a lean common set on `init`,
/// everything else via `moarch create widget <name>`.
abstract final class WidgetCatalog {
  /// Category order used by [markdown] and `--list`.
  static const List<String> categories = [
    'Inputs',
    'Buttons & icons',
    'Layout & content',
    'Feedback & loading',
    'Overlays',
    'Media',
    'Navigation',
    'Preview',
  ];

  /// Every widget in the kit, grouped by [categories] order.
  ///
  /// The preview screen is appended separately so its dependency list can be
  /// derived from [_kit] rather than hand-maintained — it claims to pull in
  /// the whole kit, and that stays true as widgets are added. It is also the
  /// one entry that is not a widget: it consumes the kit rather than
  /// belonging to it, which is why it is the only `shared/views/` file here.
  static final List<WidgetSpec> all = [
    ..._kit,
    WidgetSpec(
      name: 'design-system',
      title: 'DesignSystemView',
      file: 'design_system_view.dart',
      dir: 'views',
      template: designSystemViewTemplate,
      variantTemplate: (v) => designSystemViewTemplate(
        withDark: v.hasDarkTheme,
        stateManagement: v.stateManagement,
      ),
      category: 'Preview',
      needsRouter: true,
      deps: [for (final spec in _kit) spec.name],
      description:
          'A screen previewing the kit in your theme — with a light/dark toggle '
          'when the project has both. Pulls in every other widget.',
    ),
  ];

  static final List<WidgetSpec> _kit = [
    WidgetSpec(
      name: 'variants',
      title: 'AppVariant',
      file: 'app_variants.dart',
      template: appVariantsTemplate,
      category: 'Layout & content',
      common: true,
      description:
          'The words the whole kit shares: AppVariant (color role), AppShape (corners), AppSize, and AppAccent, which turns a variant into theme colors.',
    ),
    // ── Inputs ────────────────────────────────────────────────────────────────
    WidgetSpec(
      name: 'input-config',
      title: 'AppInputConfig',
      file: 'inputs/app_input_config.dart',
      template: appInputConfigTemplate,
      category: 'Inputs',
      deps: ['variants'],
      common: true,
      description:
          'One file the whole input family reads: label placement, default variant/type/shape/size, border weights, size metrics.',
    ),
    WidgetSpec(
      name: 'input-style',
      title: 'AppInputStyle',
      file: 'inputs/app_input_style.dart',
      template: appInputStyleTemplate,
      category: 'Inputs',
      common: true,
      deps: ['input-config'],
      description:
          'Resolves variant + type + size into an InputDecoration; the base every input builds on.',
    ),
    WidgetSpec(
      name: 'input-title',
      title: 'InputTitle',
      file: 'inputs/input_title.dart',
      template: inputTitleTemplate,
      category: 'Inputs',
      common: true,
      deps: ['input-style'],
      description:
          'Label with an optional required asterisk, shown above a field.',
    ),
    WidgetSpec(
      name: 'input-format',
      title: 'AppInputFormat',
      file: 'inputs/app_input_format.dart',
      template: appInputFormatTemplate,
      category: 'Inputs',
      common: true,
      description:
          'Field formats (email, money, phone, card…) plus the formatters they type with; each one resolves to a keyboard, autofill hints and a validation rule.',
    ),
    WidgetSpec(
      name: 'input',
      title: 'AppInput',
      file: 'inputs/app_input.dart',
      template: appInputTemplate,
      category: 'Inputs',
      common: true,
      deps: ['input-style', 'input-title', 'input-format'],
      description:
          'Text field driven by an AppInputFormat: live input formatting, validation, a password eye, and variant/type/shape/size.',
    ),
    WidgetSpec(
      name: 'picker-sheet',
      title: 'CupertinoPickerSheet',
      file: 'inputs/cupertino_picker_sheet.dart',
      template: cupertinoPickerSheetTemplate,
      category: 'Inputs',
      description:
          'Cancel/Done bottom sheet around an iOS wheel, on the app\'s own surface colors — what the date and time fields open off Android.',
    ),
    WidgetSpec(
      name: 'date-input',
      title: 'AppDateInput',
      file: 'inputs/app_date_input.dart',
      template: dateInputTemplate,
      category: 'Inputs',
      deps: ['input-style', 'input-title', 'picker-sheet'],
      description:
          'Read-only field that opens the date picker its platform expects: the Material calendar on Android, the iOS wheel in a sheet elsewhere.',
    ),
    WidgetSpec(
      name: 'time-input',
      title: 'AppTimeInput',
      file: 'inputs/app_time_input.dart',
      template: timeInputTemplate,
      category: 'Inputs',
      deps: ['input-style', 'input-title', 'picker-sheet'],
      description:
          'Read-only field that opens the time picker its platform expects: the Material clock on Android, the iOS wheel in a sheet elsewhere.',
    ),
    WidgetSpec(
      name: 'search-sheet',
      title: 'SearchPickerSheet',
      file: 'inputs/search_picker_sheet.dart',
      template: searchPickerSheetTemplate,
      category: 'Inputs',
      deps: ['input-style', 'search-field'],
      description:
          'Bottom sheet that picks one row out of a long list, with a search field above it — what a searchable dropdown and the country selector both open.',
    ),
    WidgetSpec(
      name: 'dropdown',
      title: 'AppDropdownInput',
      file: 'inputs/app_dropdown_input.dart',
      template: appDropdownTemplate,
      category: 'Inputs',
      deps: ['input-style', 'input-title', 'search-sheet'],
      description:
          'Generic id/label dropdown that reads any list of models, validates like the rest of the family, and swaps its menu for a searchable sheet once the list is long enough.',
    ),
    WidgetSpec(
      name: 'multi-select',
      title: 'AppMultiSelectInput',
      file: 'inputs/app_multi_select_input.dart',
      template: InputsTemplates.appMultiSelect,
      category: 'Inputs',
      deps: ['input-style', 'input-title', 'search-sheet'],
      description:
          'AppDropdownInput\'s plural: any number of the same id/label models, ticked in the search sheet, shown as removable chips.',
    ),
    WidgetSpec(
      name: 'date-range-input',
      title: 'AppDateRangeInput',
      file: 'inputs/app_date_range_input.dart',
      template: InputsTemplates.appDateRangeInput,
      category: 'Inputs',
      deps: ['input-style', 'input-title'],
      description:
          'Read-only field holding a start and an end date, with a maxDays rule the picker itself cannot express.',
    ),
    WidgetSpec(
      name: 'file-input',
      title: 'AppFilePickerField',
      file: 'inputs/app_file_picker_field.dart',
      template: InputsTemplates.appFilePickerField,
      category: 'Inputs',
      deps: ['input-style', 'input-title'],
      description:
          'Attachment field: an area that opens whichever picker the app already uses, and a row per file with a thumbnail and a remove button.',
    ),
    WidgetSpec(
      name: 'rating',
      title: 'AppRating',
      file: 'inputs/app_rating.dart',
      template: InputsTemplates.appRating,
      category: 'Inputs',
      deps: ['input-style', 'input-title'],
      description:
          'Star rating both ways round — tappable with `onChanged`, a read-only score without it, halves either way.',
    ),
    WidgetSpec(
      name: 'country',
      title: 'AppCountry',
      file: 'inputs/app_country.dart',
      template: PhoneTemplates.appCountry,
      category: 'Inputs',
      description:
          'Table of 238 countries — ISO code, calling code and the national number masks each one writes, with flags derived from the ISO code.',
    ),
    WidgetSpec(
      name: 'country-picker',
      title: 'AppCountryPicker',
      file: 'inputs/app_country_picker.dart',
      template: CountryTemplates.appCountryPicker,
      category: 'Inputs',
      deps: ['country', 'input-style', 'input-title', 'search-sheet'],
      description:
          'Picks one of the 238 countries, as a validating field or as a sheet on its own — and owns the one sheet configuration AppPhoneInput opens for its prefix.',
    ),
    WidgetSpec(
      name: 'phone-input',
      title: 'AppPhoneInput',
      file: 'inputs/app_phone_input.dart',
      template: PhoneTemplates.appPhoneInput,
      category: 'Inputs',
      deps: [
        'input',
        'input-style',
        'input-format',
        'country',
        'country-picker',
      ],
      description:
          'Phone field that masks what is typed for the country it is set to, with a searchable country picker built into its prefix.',
    ),
    WidgetSpec(
      name: 'calendar',
      title: 'AppCalendar',
      file: 'calendar/app_calendar.dart',
      template: CalendarTemplates.appCalendar,
      category: 'Inputs',
      deps: ['variants'],
      packages: ['table_calendar: ', 'intl: '],
      description:
          'Inline month grid — the sibling of AppDateInput, for when the month itself is the content: event dots per day, a range callback to load them by, and month/2-week/week formats.',
    ),
    WidgetSpec(
      name: 'checkbox',
      title: 'AppCheckbox',
      file: 'inputs/app_checkbox.dart',
      template: appCheckboxTemplate,
      category: 'Inputs',
      deps: ['input-style'],
      description: 'Variant-colored checkbox, square or circular.',
    ),
    WidgetSpec(
      name: 'checkbox-label',
      title: 'AppCheckboxLabel',
      file: 'inputs/app_checkbox_label.dart',
      template: appCheckboxLabelTemplate,
      category: 'Inputs',
      deps: ['checkbox', 'input-title'],
      description:
          'AppCheckbox paired with a tappable label and optional subtitle; `required: true` makes it the "accept the terms" checkbox a Form can enforce.',
    ),
    WidgetSpec(
      name: 'switch',
      title: 'AppSwitch',
      file: 'inputs/app_switch.dart',
      template: appSwitchTemplate,
      category: 'Inputs',
      deps: ['input-style'],
      description: 'On/off toggle for settings rows.',
    ),
    WidgetSpec(
      name: 'segmented',
      title: 'AppSegmented',
      file: 'inputs/app_segmented.dart',
      template: appSegmentedTemplate,
      category: 'Inputs',
      deps: ['input-style'],
      description: 'Exclusive segmented control (Day/Week/Month-style).',
    ),
    WidgetSpec(
      name: 'choice-chip',
      title: 'AppChoiceChip',
      file: 'inputs/app_choice_chip.dart',
      template: appChoiceChipTemplate,
      category: 'Inputs',
      deps: ['input-style'],
      description: 'Selectable chip for tag/filter rows.',
    ),
    WidgetSpec(
      name: 'radio-group',
      title: 'AppRadioGroup',
      file: 'inputs/app_radio_group.dart',
      template: appRadioGroupTemplate,
      category: 'Inputs',
      deps: ['input-style', 'input-title'],
      description:
          'Single-select labeled radio list (modern RadioGroup API); `required: true` refuses to validate until one is chosen.',
    ),
    WidgetSpec(
      name: 'slider',
      title: 'AppSlider',
      file: 'inputs/app_slider.dart',
      template: appSliderTemplate,
      category: 'Inputs',
      deps: ['input-style'],
      description: 'Variant-colored slider with an optional value label.',
    ),
    WidgetSpec(
      name: 'signature-pad',
      title: 'AppSignaturePad',
      file: 'inputs/app_signature_pad.dart',
      template: ProductWidgetsTemplates.appSignaturePad,
      category: 'Inputs',
      deps: ['input-style'],
      description:
          'A field to sign with a finger, exported as a transparent PNG — proof of delivery, consent forms.',
    ),
    WidgetSpec(
      name: 'otp',
      title: 'AppOtpInput',
      file: 'inputs/app_otp_input.dart',
      template: appOtpInputTemplate,
      category: 'Inputs',
      deps: ['input-style', 'input-title'],
      description:
          'One-time-code / OTP field: a cell per character, with paste, '
          'SMS autofill and backspace navigation.',
    ),
    WidgetSpec(
      name: 'search-field',
      title: 'AppSearchField',
      file: 'inputs/app_search_field.dart',
      template: appSearchFieldTemplate,
      // Only the doc varies: a bloc project debounces a remote search in an
      // EventTransformer, so sending it through DebouncerService as well
      // would debounce it twice.
      variantTemplate: (v) =>
          appSearchFieldTemplate(stateManagement: v.stateManagement),
      category: 'Inputs',
      deps: ['input-style', 'icon-button'],
      description:
          'Search input with a leading icon and a styleable clear button that appears when there is text.',
    ),
    WidgetSpec(
      name: 'stepper',
      title: 'AppStepper',
      file: 'inputs/app_stepper.dart',
      template: appStepperTemplate,
      category: 'Inputs',
      deps: ['input-style'],
      description:
          'Quantity stepper (− value +) that clamps itself to a min/max range.',
    ),

    // ── Buttons & icons ───────────────────────────────────────────────────────
    WidgetSpec(
      name: 'button',
      title: 'AppButton',
      file: 'buttons/app_button.dart',
      template: appButtonTemplate,
      variantTemplate: (v) =>
          appButtonTemplate(hasBiometricAuth: v.hasBiometric),
      category: 'Buttons & icons',
      deps: ['variants'],
      common: true,
      description:
          'Filled/outlined/ghost button with variant/shape/size, loading + disabled states.',
    ),
    WidgetSpec(
      name: 'text-button',
      title: 'AppTextButton',
      file: 'buttons/app_text_button.dart',
      template: TextTemplates.appTextButton,
      category: 'Buttons & icons',
      deps: ['variants'],
      description:
          'AppButton\'s quiet sibling, where the label is the button — plain, underlined or on a tonal pill, bare when even the button box is too much, with a neutral variant the louder controls don\'t have, and a loading state that keeps the label\'s exact width.',
    ),
    WidgetSpec(
      name: 'leading-icon',
      title: 'AppLeadingIcon',
      file: 'icons/app_leading_icon.dart',
      template: appLeadingIconTemplate,
      category: 'Buttons & icons',
      deps: ['variants'],
      common: true,
      description:
          'Colored icon-in-a-box building block for list tiles, dialogs and cards.',
    ),
    WidgetSpec(
      name: 'icon-button',
      title: 'AppIconButton',
      file: 'buttons/app_icon_button.dart',
      template: appIconButtonTemplate,
      category: 'Buttons & icons',
      deps: ['variants'],
      description:
          "AppLeadingIcon's tappable sibling: ripple, haptics, tooltip, loading and disabled states.",
    ),
    WidgetSpec(
      name: 'fab',
      title: 'AppFab',
      file: 'buttons/app_fab.dart',
      template: appFabTemplate,
      category: 'Buttons & icons',
      deps: ['button'],
      description:
          'The screen\'s one floating action, circular or extended, wearing AppButton\'s variant/type — with a loading state that keeps its size.',
    ),

    // ── Layout & content ──────────────────────────────────────────────────────
    WidgetSpec(
      name: 'mo-adapt',
      title: 'MoAdapt',
      file: 'mo_adapt.dart',
      template: AdaptTemplates.moAdapt,
      category: 'Layout & content',
      description:
          'Scales the whole UI proportionally from a reference design size — '
          'mounted once above MaterialApp, no .w/.sp accessors needed.',
    ),
    WidgetSpec(
      name: 'single-scroll-view',
      title: 'AppSingleScrollView',
      file: 'layouts/app_single_scroll_view.dart',
      template: appSingleScrollViewTemplate,
      category: 'Layout & content',
      description:
          'Scrollable page body with the safe area, page padding and keyboard dismissal already decided; optional viewport fill and keyboard inset.',
    ),
    WidgetSpec(
      name: 'paged-list',
      title: 'AppPagedList',
      file: 'lists/app_paged_list.dart',
      template: PagedTemplates.appPagedList,
      category: 'Layout & content',
      description:
          'Infinite scroll as a list, a grid (AppPagedGrid) or a sliver (AppPagedSliver): pre-fetches the next page near the end, shows a loading or retry row, pulls to refresh — the pages live in the PagedList of a notifier or bloc state.',
    ),
    WidgetSpec(
      name: 'list-tile',
      title: 'AppListTile',
      file: 'lists/app_list_tile.dart',
      template: appListTileTemplate,
      category: 'Layout & content',
      deps: ['variants'],
      description: 'Settings/menu row: leading, title/subtitle, trailing, tap.',
    ),
    WidgetSpec(
      name: 'card',
      title: 'AppCard',
      file: 'cards/app_card.dart',
      template: appCardTemplate,
      category: 'Layout & content',
      deps: ['variants'],
      description:
          'Elevated/filled/outlined surface container, optionally tappable.',
    ),
    WidgetSpec(
      name: 'card-tile',
      title: 'AppCardTile',
      file: 'lists/app_card_tile.dart',
      template: appCardTileTemplate,
      category: 'Layout & content',
      deps: ['card', 'list-tile'],
      description:
          'AppListTile on its own AppCard surface — a standalone tappable row.',
    ),
    WidgetSpec(
      name: 'heading',
      title: 'AppHeading',
      file: 'text/app_heading.dart',
      template: TextTemplates.appHeading,
      category: 'Layout & content',
      description:
          'The title before a thing — page, list, settings group. Five sizes from a hero display down to the uppercased eyebrow, the kit\'s color roles, alignment, an optional icon, subtitle, trailing slot and rule; announced as a header.',
    ),
    WidgetSpec(
      name: 'rich-text',
      title: 'AppRichText',
      file: 'text/app_rich_text.dart',
      template: TextTemplates.appRichText,
      category: 'Layout & content',
      description:
          'A paragraph built from AppSpans, each with its own style and its own tap handler — the recognizers a tappable span needs are created, kept alive across rebuilds and disposed for you. Plus span builders for {placeholder} sentences and search highlighting.',
    ),
    WidgetSpec(
      name: 'badge',
      title: 'AppBadge',
      file: 'indicators/app_badge.dart',
      template: appBadgeTemplate,
      category: 'Layout & content',
      deps: ['variants'],
      description: 'Count or dot badge over a child (e.g. a nav icon).',
    ),
    WidgetSpec(
      name: 'tag',
      title: 'AppTag',
      file: 'indicators/app_tag.dart',
      template: appTagTemplate,
      category: 'Layout & content',
      deps: ['variants'],
      description: 'Small status pill — Active / Pending / Failed.',
    ),
    WidgetSpec(
      name: 'section-header',
      title: 'AppSectionHeader',
      file: 'lists/app_section_header.dart',
      template: appSectionHeaderTemplate,
      category: 'Layout & content',
      description:
          'Heading above a group of rows: title, optional subtitle, optional "See all" action.',
    ),
    WidgetSpec(
      name: 'timeline',
      title: 'AppTimeline',
      file: 'lists/app_timeline.dart',
      template: ContentTemplates.appTimeline,
      category: 'Layout & content',
      deps: ['variants'],
      description:
          'Vertical sequence of events joined by a connector — an order\'s progress, an audit trail — with done/current/pending/failed nodes.',
    ),
    WidgetSpec(
      name: 'expansion-tile',
      title: 'AppExpansionTile',
      file: 'lists/app_expansion_tile.dart',
      template: appExpansionTileTemplate,
      category: 'Layout & content',
      deps: ['card'],
      description:
          'Borderless collapsible section that nests cleanly inside an AppCard.',
    ),

    // ── Feedback & loading ────────────────────────────────────────────────────
    WidgetSpec(
      name: 'async-view',
      title: 'AppAsyncView',
      file: 'app_async_view.dart',
      template: AsyncTemplates.appAsyncView,
      category: 'Feedback & loading',
      common: true,
      deps: ['error-view', 'empty-view'],
      packages: ['skeletonizer: '],
      // Riverpod only: `AsyncValue` is one opaque type that something has to
      // map onto four screens. A bloc's state carries its status as a field,
      // and one `switch` inside a plain `BlocBuilder` covers it already.
      stacks: {StateManagement.riverpod},
      description:
          'Renders an AsyncValue, a Stream or a Future as the four states it can be in — skeleton, error, empty, data — and keeps the old data on screen through a refresh.',
    ),
    WidgetSpec(
      name: 'status-view',
      title: 'AppStatusView',
      file: 'app_status_view.dart',
      template: bloc_async.AsyncTemplates.appStatusView,
      category: 'Feedback & loading',
      common: true,
      deps: ['error-view', 'empty-view'],
      packages: ['skeletonizer: '],
      // Bloc only, and the mirror image of the entry above: it switches over
      // the `AppStatus` a bloc state carries, which a Riverpod state does not
      // have — there the four screens come out of `AsyncValue`.
      stacks: {StateManagement.bloc},
      description:
          'Draws a screen\'s AppStatus as the four states it can be in — skeleton, error, empty, body — so a bloc view builds one call instead of a switch.',
    ),
    WidgetSpec(
      name: 'action-listener',
      title: 'ActionListener',
      file: 'feedback/action_listener.dart',
      template: AsyncTemplates.actionListener,
      category: 'Feedback & loading',
      common: true,
      deps: ['toast'],
      // Riverpod only, for the same reason: a bloc screen reports its outcome
      // from `BlocConsumer`'s own listener.
      stacks: {StateManagement.riverpod},
      description:
          '`ref.listenAction(...)` — turns a notifier\'s one-shot action outcome into a toast, or into whatever you pass instead, plus `ref.listenChange(...)` for the one-shot results that are not a message.',
    ),
    WidgetSpec(
      name: 'loading-data',
      title: 'AppLoadingData',
      file: 'loadings/app_loading_data.dart',
      template: appLoadingDataTemplate,
      category: 'Feedback & loading',
      common: true,
      description: 'Full-screen centered spinner for a loading route.',
    ),
    WidgetSpec(
      name: 'loading-overlay',
      title: 'AppLoadingActionOverlay',
      file: 'loadings/app_loading_action_overlay.dart',
      template: appLoadingActionTemplate,
      category: 'Feedback & loading',
      description:
          'Full-screen blocking overlay with a spinner and rotating reassurance messages.',
    ),
    WidgetSpec(
      name: 'skeleton-list',
      title: 'AppSkeletonList',
      file: 'loadings/app_skeleton_list.dart',
      template: appSkeletonListTemplate,
      category: 'Feedback & loading',
      packages: ['skeletonizer: '],
      description: 'Shimmering placeholder list for content that is loading.',
    ),
    WidgetSpec(
      name: 'screen-lock',
      title: 'AppScreenLock',
      file: 'loadings/app_screen_lock.dart',
      template: appScreenLockTemplate,
      category: 'Feedback & loading',
      description:
          'Freezes a screen (PopScope + AbsorbPointer) while an action is in flight.',
    ),
    WidgetSpec(
      name: 'error-view',
      title: 'ErrorView',
      file: 'error_view.dart',
      template: errorViewTemplate,
      category: 'Feedback & loading',
      common: true,
      description: 'Inline error state with icon, message and optional retry.',
    ),
    WidgetSpec(
      name: 'empty-view',
      title: 'EmptyView',
      file: 'empty_view.dart',
      template: emptyViewTemplate,
      category: 'Feedback & loading',
      common: true,
      description: 'Inline empty state with icon, message and optional action.',
    ),
    WidgetSpec(
      name: 'banner',
      title: 'AppBanner',
      file: 'feedback/app_banner.dart',
      template: appBannerTemplate,
      category: 'Feedback & loading',
      deps: ['tag', 'icon-button'],
      description:
          'Inline status message for state that persists — the calm counterpart to AppToast. Shares AppTagStatus with AppTag.',
    ),
    WidgetSpec(
      name: 'progress-bar',
      title: 'AppProgressBar',
      file: 'feedback/app_progress_bar.dart',
      template: appProgressBarTemplate,
      category: 'Feedback & loading',
      deps: ['variants'],
      description:
          'Determinate or indeterminate linear progress, with an optional caption and percentage.',
    ),

    // ── Overlays ──────────────────────────────────────────────────────────────
    WidgetSpec(
      name: 'dialogs',
      title: 'AppDialogs',
      file: 'overlays/app_dialogs.dart',
      template: DialogsTemplates.appDialog,
      variantTemplate: (v) => DialogsTemplates.appDialog(),
      category: 'Overlays',
      common: true,
      needsRouter: true,
      description:
          'Context-free animated dialog helper (via rootNavigatorKey).',
    ),
    WidgetSpec(
      name: 'modals',
      title: 'AppBottomModals',
      file: 'overlays/app_bottom_modals.dart',
      template: ModalsTemplates.appBottomModals,
      variantTemplate: (v) => ModalsTemplates.appBottomModals(),
      category: 'Overlays',
      deps: ['variants'],
      common: true,
      needsRouter: true,
      description: 'Context-free bottom-sheet helper (via rootNavigatorKey).',
    ),
    WidgetSpec(
      name: 'maintenance-gate',
      title: 'MaintenanceGate',
      file: 'maintenance_gate.dart',
      template: MaintenanceTemplates.maintenanceGate,
      variantTemplate: (v) => v.stateManagement.templates.maintenanceGate(
        withFirestore: v.hasFirestore,
        withDio: v.hasDio && !v.hasFirestore,
      ),
      category: 'Overlays',
      deps: ['error-view'],
      description:
          'Empties the app while a backend flag says maintenance — mounted in MaterialApp.builder, fails open.',
    ),
    WidgetSpec(
      name: 'update-gate',
      title: 'UpdateGate',
      file: 'update_gate.dart',
      template: riverpod_update.UpdateGateTemplates.updateGate,
      variantTemplate: (v) => v.stateManagement.templates.updateGate(
        withFirestore: v.hasFirestore,
        withDio: v.hasDio && !v.hasFirestore,
        withPreferences: v.hasPreferences,
      ),
      category: 'Overlays',
      packages: ['package_info_plus: ', 'url_launcher: '],
      description:
          'Replaces the app with an "update required" screen while the installed version is below the backend\'s minimum, and suggests the latest one over it — mounted in MaterialApp.builder, fails open.',
    ),
    WidgetSpec(
      name: 'onboarding-gate',
      title: 'OnboardingGate',
      file: 'onboarding_gate.dart',
      template: ProductWidgetsTemplates.onboardingGate,
      category: 'Overlays',
      deps: ['button', 'step-indicator'],
      needsPreferences: true,
      description:
          'The first-launch pages, over the app until they are finished once — mounted in MaterialApp.builder. Reads PreferencesService (init writes it with this option; `create widget onboarding-gate` adds it when missing).',
    ),
    WidgetSpec(
      name: 'confirm-dialog',
      title: 'AppConfirmDialog',
      file: 'overlays/app_confirm_dialog.dart',
      template: DialogsTemplates.confirmDialog,
      category: 'Overlays',
      common: true,
      needsRouter: true,
      deps: ['button', 'leading-icon', 'dialogs'],
      description:
          'Confirm/cancel dialog built from AppButton + AppLeadingIcon.',
    ),
    WidgetSpec(
      name: 'action-sheet',
      title: 'AppActionSheet',
      file: 'overlays/app_action_sheet.dart',
      template: ModalsTemplates.appActionSheet,
      category: 'Overlays',
      deps: ['bottom-sheet'],
      description:
          'The sheet of actions behind a three-dot button or a long press — Material rows on Android, iOS grouped cards elsewhere, with a destructive variant and a value each row resolves to.',
    ),
    WidgetSpec(
      name: 'toast',
      title: 'AppToast',
      file: 'overlays/app_toast.dart',
      template: appToastTemplate,
      category: 'Overlays',
      deps: ['variants'],
      common: true,
      description:
          'Themed success/error/warning/info toast on the root '
          'Overlay, with its own entrance and exit curves.',
    ),
    WidgetSpec(
      name: 'bottom-sheet',
      title: 'AppBottomSheetScaffold',
      file: 'overlays/app_bottom_sheet_scaffold.dart',
      template: appBottomSheetScaffoldTemplate,
      category: 'Overlays',
      deps: ['variants'],
      common: true,
      description:
          'Bottom-sheet inside: styleable drag handle, optional title and close button, content padding.',
    ),

    // ── Media ─────────────────────────────────────────────────────────────────
    WidgetSpec(
      name: 'avatar',
      title: 'AppAvatar',
      file: 'media/app_avatar.dart',
      template: appAvatarTemplate,
      category: 'Media',
      deps: ['variants'],
      packages: ['cached_network_image: '],
      description: 'Circular/rounded avatar with initials fallback.',
    ),
    WidgetSpec(
      name: 'image',
      title: 'AppImage',
      file: 'media/app_image.dart',
      template: appImageTemplate,
      category: 'Media',
      packages: ['cached_network_image: '],
      description: 'Network/asset image with placeholder and shape options.',
    ),
    WidgetSpec(
      name: 'carousel',
      title: 'AppCarousel',
      file: 'media/app_carousel.dart',
      template: ContentTemplates.appCarousel,
      category: 'Media',
      deps: ['variants'],
      description:
          'Swipeable pages with stretching dots, optional peek and auto-advance — which stops for good on the first swipe, and never starts under reduce-motion.',
    ),

    // ── Media ─────────────────────────────────────────────────────────────────
    WidgetSpec(
      name: 'audio-player',
      title: 'AppAudioPlayer',
      file: 'audio/app_audio_player.dart',
      template: AudioTemplates.appAudioPlayer,
      category: 'Media',
      deps: ['variants'],
      packages: ['just_audio: '],
      description:
          'Audio player over just_audio — url, asset or file — with every part switchable: transport, skip amounts, scrubbing, times, speed. Full or one-row compact.',
    ),
    WidgetSpec(
      name: 'drag-section',
      title: 'AppDragSection',
      file: 'drag/app_drag_section.dart',
      template: DragTemplates.appDragSection,
      category: 'Layout & content',
      deps: ['variants'],
      description:
          'A section whose children drag into a new order: per-item size and a pinned flag nothing can be dropped past, vertical or horizontal, reporting the move rather than owning the list.',
    ),
    WidgetSpec(
      name: 'table',
      title: 'AppTable',
      file: 'tables/app_table.dart',
      template: TableTemplates.appTable,
      category: 'Layout & content',
      deps: ['variants'],
      description:
          'Rows and columns sized for a phone: fixed or flexible columns with a floor, sideways scroll once they no longer fit, striping, a footer row and tappable rows.',
    ),

    // ── Navigation ────────────────────────────────────────────────────────────
    WidgetSpec(
      name: 'bottom-nav',
      title: 'AppBottomNav',
      file: 'navigation/app_bottom_nav.dart',
      template: NavigationTemplates.appBottomNav,
      category: 'Navigation',
      deps: ['variants', 'badge'],
      description:
          'Bottom navigation in four looks — Material 3, classic, expanding pill and minimal dot — with the labels beside the icons, under them or nowhere, and any of it floating as a stadium, rounded or square card. Owns the AppNavDestination type the rail and drawer read, badge count included.',
    ),
    WidgetSpec(
      name: 'app-bar',
      title: 'AppAppBar',
      file: 'navigation/app_app_bar.dart',
      template: appAppBarTemplate,
      category: 'Navigation',
      deps: ['icon-button'],
      description:
          'PreferredSizeWidget AppBar with an optional subtitle and an AppIconButton back button — tonal by default — that only shows when the route can pop.',
    ),
    WidgetSpec(
      name: 'tabs',
      title: 'AppTabs',
      file: 'navigation/app_tabs.dart',
      template: NavigationTemplates.appTabs,
      category: 'Navigation',
      deps: ['variants'],
      description:
          'AppTabs owns a controller and puts the views under the bar; AppTabBar is the PreferredSizeWidget half that drops into an app bar. Underline or pill.',
    ),
    WidgetSpec(
      name: 'drawer',
      title: 'AppDrawer',
      file: 'navigation/app_drawer.dart',
      template: NavigationTemplates.appDrawer,
      category: 'Navigation',
      deps: ['variants', 'bottom-nav'],
      description:
          'Side menu reading AppBottomNav\'s destinations, with a header/footer slot — and it closes itself after a pick.',
    ),
    WidgetSpec(
      name: 'nav-rail',
      title: 'AppNavRail',
      file: 'navigation/app_nav_rail.dart',
      template: NavigationTemplates.appNavRail,
      category: 'Navigation',
      deps: ['variants', 'bottom-nav'],
      description:
          'The vertical nav a tablet shows instead of a bottom bar, plus AppAdaptiveNav — the scaffold that picks rail or bar off the 600dp breakpoint.',
    ),
    WidgetSpec(
      name: 'step-indicator',
      title: 'AppStepIndicator',
      file: 'navigation/app_step_indicator.dart',
      template: appStepIndicatorTemplate,
      category: 'Navigation',
      deps: ['variants'],
      description:
          'Progress through a multi-step flow, as dots, bars or numbered steps.',
    ),
  ];

  /// Every catalog slug.
  static List<String> get names => all.map((w) => w.name).toList();

  /// The widgets generated by `moarch init`, for every stack.
  static List<WidgetSpec> get common => all.where((w) => w.common).toList();

  /// The widgets `moarch init` generates for a [stateManagement] project.
  static List<WidgetSpec> commonFor(StateManagement stateManagement) =>
      all.where((w) => w.common && w.supports(stateManagement)).toList();

  /// The source [spec] should be written with for a project described by
  /// [variants].
  ///
  /// The one place that knows a widget can vary, so `init`, `create widget`
  /// and `update` cannot each answer it differently — the bug that shows up as
  /// `update` reporting a file as edited the moment it was generated.
  static String sourceFor(WidgetSpec spec, WidgetVariants variants) {
    final template = spec.variantTemplate?.call(variants) ?? spec.template();
    if (!template.contains('ApiConstants.')) return template;
    final source = CoreTemplates.inlineMissingEndpoints(
      template,
      variants.apiEndpoints,
    );
    return source == template ? source : DartSource.format(source);
  }

  /// Looks up a spec by its CLI slug, or null if unknown.
  static WidgetSpec? byName(String name) {
    for (final spec in all) {
      if (spec.name == name) return spec;
    }
    return null;
  }

  /// Resolves [requested] to themselves plus all transitive [WidgetSpec.deps],
  /// de-duplicated. Unknown names are ignored (validate before calling).
  ///
  /// [stateManagement] drops the widgets that stack does not have, itself
  /// included — a bloc project asking for the whole kit gets the kit minus
  /// the two Riverpod-only pieces, not two files it cannot compile.
  static List<WidgetSpec> resolve(
    Iterable<String> requested, {
    StateManagement? stateManagement,
  }) {
    final resolved = <String, WidgetSpec>{};
    void visit(String name) {
      if (resolved.containsKey(name)) return;
      final spec = byName(name);
      if (spec == null) return;
      if (stateManagement != null && !spec.supports(stateManagement)) return;
      resolved[name] = spec;
      for (final dep in spec.deps) {
        visit(dep);
      }
    }

    for (final name in requested) {
      visit(name);
    }
    return resolved.values.toList();
  }

  static const _inShort = '''
## In short

This is the list of ready-made parts for your screens: buttons, inputs, cards,
messages. They already match the colors and corners of the app, so a screen made
from them looks right without any styling.

**An example: a "save your address" screen.**

| You need | Take |
| --- | --- |
| a field for the street | `AppInput` |
| a list of countries | `AppCountryPicker` |
| a button | `AppButton` |
| "Saved!" at the end | `AppToast` |

Not every part is in your project yet. The tables below show which ones are (✅).
Add another with one command, for example
`moarch create widget country-picker`.

To see them drawn in your own theme, add the preview screen:
`moarch create widget design-system`.

---

''';

  /// The `docs/UI_KIT.md` catalog content.
  static String markdown() {
    final buffer = StringBuffer()
      ..writeln('# UI Kit — shared widgets')
      ..writeln()
      ..write(_inShort)
      ..writeln(
        'Generated by **moarch**. These widgets live under `lib/shared/widgets/`',
      )
      ..writeln(
        'and share one vocabulary: `variant` (primary/secondary/tertiary/danger),',
      )
      ..writeln('`type`, `shape` and `size`.')
      ..writeln()
      ..writeln(
        'The one exception is the preview screen: it owns a whole route rather',
      )
      ..writeln(
        'than composing into one, so it lives with the other screens that',
      )
      ..writeln('belong to no feature, in `lib/shared/views/`.')
      ..writeln()
      ..writeln(
        'Rows marked ✅ are generated by `moarch init`. Add any other with:',
      )
      ..writeln()
      ..writeln('```bash')
      ..writeln(
        'moarch create widget <name>     # e.g. moarch create widget switch',
      )
      ..writeln(
        'moarch create widget all        # the whole kit + the preview screen',
      )
      ..writeln(
        'moarch create widget --list     # print this catalog in the terminal',
      )
      ..writeln('```')
      ..writeln()
      ..writeln(
        'Widget dependencies are pulled in automatically, and any pub packages a',
      )
      ..writeln(
        'widget needs are added to `pubspec.yaml` (run `flutter pub get` after).',
      )
      ..writeln();

    for (final category in categories) {
      final items = all.where((w) => w.category == category).toList();
      if (items.isEmpty) continue;
      buffer
        ..writeln('## $category')
        ..writeln()
        ..writeln('| Widget | `create widget` | Init | Notes |')
        ..writeln('| --- | --- | :---: | --- |');
      for (final w in items) {
        final notes = <String>[w.description];
        if (w.packages.isNotEmpty) {
          final pkgs = w.packages
              .map((p) => p.replaceAll(':', '').trim())
              .join(', ');
          notes.add('_pkg: ${pkgs}_');
        }
        if (w.needsRouter) notes.add('_needs GoRouter_');
        if (w.dir != 'widgets') notes.add('_lib/shared/${w.dir}/_');
        buffer.writeln(
          '| `${w.title}` | `${w.name}` | ${w.common ? '✅' : ''} | ${notes.join(' ')} |',
        );
      }
      buffer.writeln();
    }
    return buffer.toString();
  }
}
