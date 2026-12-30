import '../../../utils/dart_source.dart';
import '../../../utils/state_management.dart';

/// Returns the generated designSystemView template.
///
/// [stateManagement] only decides whether the `AppAsyncView` section is
/// there at all: the widget is Riverpod's, so a bloc project has no file to
/// import and the section goes with it. The rest of the kit is
/// stack-agnostic.
String designSystemViewTemplate({
  bool withDark = false,
  StateManagement stateManagement = StateManagement.riverpod,
}) {
  // The brightness toggle only means something when there is a second theme
  // to switch to; with one brand theme the button would be a no-op, so the
  // state it drives goes with it.
  final themeState = withDark ? '\n  ThemeMode _mode = ThemeMode.light;' : '';

  final toggleMethod = withDark
      ? '''

  void _toggleTheme() => setState(() {
        _mode = _mode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
      });
'''
      : '';

  final themeConfig = withDark
      ? '''      themeMode: _mode,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,'''
      : '''      theme: AppTheme.light,''';

  final toggleAction = withDark
      ? '''
              AppIconButton(
                icon: _mode == ThemeMode.light
                    ? Icons.dark_mode_outlined
                    : Icons.light_mode_outlined,
                onPressed: _toggleTheme,
                tooltip: 'Toggle theme',
              ),
'''
      : '';

  // Each stack previews its own four-state renderer: Riverpod's
  // AppAsyncView, which maps one opaque AsyncValue onto four screens, or
  // bloc's AppStatusView, which switches over the AppStatus its state
  // carries. Neither widget is generated into the other's project (see their
  // `stacks`), so the section and the imports behind it follow the stack
  // rather than being written into a screen that cannot compile.
  final isBloc = stateManagement.isBloc;

  final asyncPackageImports = isBloc
      ? "import 'package:skeletonizer/skeletonizer.dart';\n"
      : "import 'package:flutter_riverpod/flutter_riverpod.dart';\n"
            "import 'package:skeletonizer/skeletonizer.dart';\n";

  // Read only by the section below: `BoneMock` (skeletonizer) by its
  // skeleton, and on Riverpod `AppException` by its error case.
  final asyncLocalImports = isBloc
      ? "import '../../core/utils/app_status.dart';\n"
            "import '../widgets/app_status_view.dart';\n"
      : "import '../../core/errors/app_exception.dart';\n"
            "import '../widgets/app_async_view.dart';\n";

  const asyncStateField = '\n  int _asyncState = 0;';

  final previewAsync = isBloc
      ? '''


  AppStatus get _previewStatus => switch (_asyncState) {
    1 => AppStatus.loading,
    2 => AppStatus.failure,
    _ => AppStatus.success,
  };'''
      : '''


  AsyncValue<List<String>> get _previewAsync => switch (_asyncState) {
    1 => const AsyncValue<List<String>>.loading(),
    2 => AsyncValue<List<String>>.error(
      AppException.noInternet(),
      StackTrace.empty,
    ),
    3 => const AsyncValue<List<String>>.data([]),
    _ => const AsyncValue<List<String>>.data(['One', 'Two', 'Three']),
  };''';

  final asyncSection = isBloc
      ? r"""

  Widget _asyncSection() => _Section(
                title: 'AppStatusView',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppSegmented<int>(
                      segments: const [0, 1, 2, 3],
                      selected: _asyncState,
                      labelOf: (index) =>
                          const ['data', 'loading', 'error', 'empty'][index],
                      onChanged: (index) => setState(() => _asyncState = index),
                    ),
                    const SizedBox(height: AppDesign.space12),
                    SizedBox(
                      height: 220,
                      child: AppStatusView(
                        status: _previewStatus,
                        message: 'No internet connection.',
                        isEmpty: _asyncState == 3,
                        emptyTitle: 'Nothing to show',
                        emptyMessage: 'Rows will appear here once there are any.',
                        onRetry: () => setState(() => _asyncState = 0),
                        skeleton: (context) => Column(
                          children: [
                            for (var i = 0; i < 3; i++)
                              AppListTile(
                                title: BoneMock.name,
                                subtitle: BoneMock.subtitle,
                              ),
                          ],
                        ),
                        builder: (context) => Column(
                          children: [
                            for (final row in const ['One', 'Two', 'Three'])
                              AppListTile(title: row, subtitle: 'Loaded'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
  );
"""
      : r"""

  Widget _asyncSection() => _Section(
                title: 'AppAsyncView',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppSegmented<int>(
                      segments: const [0, 1, 2, 3],
                      selected: _asyncState,
                      labelOf: (index) =>
                          const ['data', 'loading', 'error', 'empty'][index],
                      onChanged: (index) => setState(() => _asyncState = index),
                    ),
                    const SizedBox(height: AppDesign.space12),
                    SizedBox(
                      height: 220,
                      child: AppAsyncView<List<String>>(
                        value: _previewAsync,
                        isEmpty: (rows) => rows.isEmpty,
                        emptyTitle: 'Nothing to show',
                        emptyMessage: 'Rows will appear here once there are any.',
                        onRetry: () => setState(() => _asyncState = 0),
                        skeleton: (context) => Column(
                          children: [
                            for (var i = 0; i < 3; i++)
                              AppListTile(
                                title: BoneMock.name,
                                subtitle: BoneMock.subtitle,
                              ),
                          ],
                        ),
                        builder: (context, rows) => Column(
                          children: [
                            for (final row in rows)
                              AppListTile(title: row, subtitle: 'Loaded'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
  );
""";

  return DartSource.format('''
import 'package:material_ui/material_ui.dart';
$asyncPackageImports
import '../../config/theme/app_theme.dart';
import '../../core/constants/app_design.dart';
import '../../core/utils/extensions.dart';
${asyncLocalImports}import '../widgets/buttons/app_button.dart';
import '../widgets/buttons/app_fab.dart';
import '../widgets/audio/app_audio_player.dart';
import '../widgets/buttons/app_icon_button.dart';
import '../widgets/buttons/app_text_button.dart';
import '../widgets/calendar/app_calendar.dart';
import '../widgets/drag/app_drag_section.dart';
import '../widgets/empty_view.dart';
import '../widgets/error_view.dart';
import '../widgets/feedback/app_banner.dart';
import '../widgets/feedback/app_progress_bar.dart';
import '../widgets/icons/app_leading_icon.dart';
import '../widgets/indicators/app_badge.dart';
import '../widgets/indicators/app_tag.dart';
import '../widgets/inputs/app_checkbox.dart';
import '../widgets/inputs/app_country_picker.dart';
import '../widgets/inputs/app_checkbox_label.dart';
import '../widgets/inputs/app_choice_chip.dart';
import '../widgets/inputs/app_date_input.dart';
import '../widgets/inputs/app_date_range_input.dart';
import '../widgets/inputs/app_dropdown_input.dart';
import '../widgets/inputs/app_file_picker_field.dart';
import '../widgets/inputs/app_input.dart';
import '../widgets/inputs/app_input_format.dart';
import '../widgets/inputs/app_input_style.dart';
import '../widgets/inputs/app_multi_select_input.dart';
import '../widgets/inputs/app_otp_input.dart';
import '../widgets/inputs/app_phone_input.dart';
import '../widgets/inputs/app_radio_group.dart';
import '../widgets/inputs/app_rating.dart';
import '../widgets/inputs/app_search_field.dart';
import '../widgets/inputs/app_segmented.dart';
import '../widgets/inputs/app_signature_pad.dart';
import '../widgets/inputs/app_slider.dart';
import '../widgets/inputs/app_stepper.dart';
import '../widgets/inputs/app_switch.dart';
import '../widgets/inputs/app_time_input.dart';
import '../widgets/layouts/app_single_scroll_view.dart';
import '../widgets/tables/app_table.dart';
import '../widgets/text/app_heading.dart';
import '../widgets/text/app_rich_text.dart';
import '../widgets/cards/app_card.dart';
import '../widgets/lists/app_card_tile.dart';
import '../widgets/lists/app_expansion_tile.dart';
import '../widgets/lists/app_list_tile.dart';
import '../widgets/lists/app_paged_list.dart';
import '../widgets/lists/app_section_header.dart';
import '../widgets/lists/app_timeline.dart';
import '../widgets/loadings/app_loading_action_overlay.dart';
import '../widgets/loadings/app_loading_data.dart';
import '../widgets/loadings/app_screen_lock.dart';
import '../widgets/loadings/app_skeleton_list.dart';
import '../widgets/media/app_avatar.dart';
import '../widgets/media/app_carousel.dart';
import '../widgets/media/app_image.dart';
import '../widgets/navigation/app_app_bar.dart';
import '../widgets/navigation/app_bottom_nav.dart';
import '../widgets/navigation/app_drawer.dart';
import '../widgets/navigation/app_nav_rail.dart';
import '../widgets/navigation/app_step_indicator.dart';
import '../widgets/navigation/app_tabs.dart';
import '../widgets/overlays/app_action_sheet.dart';
import '../widgets/overlays/app_bottom_sheet_scaffold.dart';
import '../widgets/overlays/app_confirm_dialog.dart';
import '../widgets/overlays/app_toast.dart';

/// Every shared widget in the current theme; route to it while you tune the
/// theme.
class DesignSystemView extends StatefulWidget {
  const DesignSystemView({super.key});

  @override
  State<DesignSystemView> createState() => _DesignSystemViewState();
}

class _DesignSystemViewState extends State<DesignSystemView> {$themeState
  String? _selectedDropdown;
  String? _selectedRow;
  bool _accepted = false;
  final Map<AppVariant, bool> _checkboxValues = {};
  bool _switchValue = true;
  int _segment = 0;
  final Set<int> _choices = {0};
  int? _radioValue = 0;
  double _sliderValue = 0.4;
  bool _buttonLoading = false;
  bool _locked = false;
  int _navIndex = 0;
  bool _plainCheckbox = true;
  int _quantity = 1;
  int _wizardStep = 1;
  double _progress = 0.45;
  bool _bannerVisible = true;
  bool _overlayLoading = false;
  String _query = '';
  List<String> _selectedTags = const ['b'];
  DateTimeRange? _period;
  DateTime _calendarDay = DateTime.now();
  String? _countryIso = 'PT';
  List<String> _dragCards = const ['Revenue', 'Orders', 'Refunds'];
  double _rating = 3.5;
  List<AppPickedFile> _attachments = const [];
  final _signature = AppSignatureController();
  int _pagedCount = 12;
  bool _pagedLoading = false;
  String? _pagedError;
  bool _pagedFailedOnce = false;

  @override
  void dispose() {
    _signature.dispose();
    super.dispose();
  }

  Future<void> _previewLoadMore() async {
    if (_pagedLoading || _pagedCount >= 36) return;
    setState(() {
      _pagedLoading = true;
      _pagedError = null;
    });
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    setState(() {
      _pagedLoading = false;
      if (_pagedCount == 24 && !_pagedFailedOnce) {
        _pagedFailedOnce = true;
        _pagedError = 'Could not load more';
      } else {
        _pagedCount += 12;
      }
    });
  }

  int _railIndex = 0;$asyncStateField$previewAsync

  static const List<AppNavDestination> _navDestinations = [
    AppNavDestination(
      icon: Icons.home_outlined,
      selectedIcon: Icons.home,
      label: 'Home',
      badgeCount: 3,
    ),
    AppNavDestination(
      icon: Icons.search_outlined,
      selectedIcon: Icons.search,
      label: 'Search',
    ),
    AppNavDestination(
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
      label: 'Profile',
    ),
  ];
$toggleMethod
  Future<void> _showActionSheet(
    BuildContext context, {
    AppActionSheetStyle style = AppActionSheetStyle.adaptive,
  }) async {
    final picked = await AppActionSheet.show<String>(
      context,
      style: style,
      title: 'Order #1042',
      message: 'Choose what to do with this order.',
      actions: const [
        AppSheetAction(label: 'Edit', icon: Icons.edit_outlined, value: 'edit'),
        AppSheetAction(label: 'Share', icon: Icons.ios_share, value: 'share'),
        AppSheetAction(
          label: 'Archive',
          icon: Icons.archive_outlined,
          value: 'archive',
          enabled: false,
        ),
        AppSheetAction.destructive(
          label: 'Delete',
          icon: Icons.delete_outline,
          value: 'delete',
        ),
      ],
    );
    if (!context.mounted) return;
    AppToast.info(context, picked == null ? 'Dismissed' : 'Picked: \$picked');
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
$themeConfig
      home: Builder(
        builder: (context) => Scaffold(
          appBar: ${withDark ? '' : 'const '}AppAppBar(
            title: 'Design System',
            subtitle: 'Every shared widget, in your theme',
            showBack: false,
            actions: [
$toggleAction              ${withDark ? 'const ' : ''}SizedBox(width: AppDesign.space8),
            ],
          ),
          body: ListView(
            padding: AppDesign.paddingPage,
            children: [
              _colorSchemeSection(context),
              _typographySection(context),
              _spacingSection(),
              _radiusSection(),
              _buttonSection(),
              _inputLabelsSection(),
              _inputFormatsSection(),
              _inputTypesSection(),
              _inputVariantsSection(),
              _inputSizesSection(),
              _inputAlignmentSection(),
              _dropdownSection(),
              _checkboxSection(),
              _leadingIconSection(),
              _confirmDialogSection(context),
              _actionSheetSection(context),
              _loadingDataSection(),
              _errorViewSection(),
              _materialCardsSection(context),
              _materialChipsSection(),
              _dialogsSection(context),
              _bottomSheetSection(context),
              _buttonStatesSection(),
              _switchSection(),
              _segmentedSection(),
              _choiceChipSection(),
              _radioGroupSection(),
              _sliderSection(),
              _listTileSection(),
              _pagedListSection(context),
              _cardSection(),
              _singleScrollViewSection(),
              _tagsAndBadgesSection(),
              _otpInputSection(),
              _signaturePadSection(),
              _toastSection(context),
              _skeletonListSection(),
              _screenLockSection(context),
              _bottomNavSection(context),
              _bottomSheetScaffoldSection(context),
              _iconButtonSection(),
              _textButtonSection(),
              _headingSizesSection(),
              _headingVariantsSection(),
              _richTextSection(context),
              _searchFieldSection(context),
              _stepperSection(),
              _checkboxShapesSection(),
              _dateAndTimeSection(),
              _sectionHeaderSection(),
              _cardTileSection(),
              _expansionTileSection(),
              _bannerSection(),
              _progressBarSection(),
              _stepIndicatorSection(),
              _avatarAndImageSection(),
              _emptyViewSection(),
              _loadingActionOverlaySection(context),
              _shapesSection(),
              _asyncSection(),
              _phoneInputSection(),
              _multiSelectInputSection(),
              _dateRangeInputSection(),
              _calendarSection(context),
              _countryPickerSection(),
              _tableSection(),
              _dragSection(),
              _audioPlayerSection(),
              _ratingSection(),
              _filePickerFieldSection(),
              _fabSection(),
              _tabsSection(),
              _timelineSection(),
              _carouselSection(context),
              _sideNavigationSection(),
              const SizedBox(height: AppDesign.space48),
            ],
          ),
        ),
      ),
    );
  }

  Widget _colorSchemeSection(BuildContext context) {
    final colorScheme = context.colorScheme;
    return _Section(
                title: 'Color Scheme',
                child: Wrap(
                    spacing: AppDesign.space8,
                    runSpacing: AppDesign.space8,
                    children: [
                      _ColorChip(label: '60 · surface', color: colorScheme.surface, onColor: colorScheme.onSurface),
                      _ColorChip(label: '30 · containerLowest', color: colorScheme.surfaceContainerLowest, onColor: colorScheme.onSurface),
                      _ColorChip(label: '30 · containerLow', color: colorScheme.surfaceContainerLow, onColor: colorScheme.onSurface),
                      _ColorChip(label: '30 · containerHighest', color: colorScheme.surfaceContainerHighest, onColor: colorScheme.onSurface),
                      _ColorChip(label: '30 · onSurfaceVariant', color: colorScheme.surface, onColor: colorScheme.onSurfaceVariant),
                      _ColorChip(label: '10 · primary', color: colorScheme.primary, onColor: colorScheme.onPrimary),
                      _ColorChip(label: 'error', color: colorScheme.error, onColor: colorScheme.onError),
                      _ColorChip(label: 'secondary', color: colorScheme.secondary, onColor: colorScheme.onSecondary),
                      _ColorChip(label: 'tertiary', color: colorScheme.tertiary, onColor: colorScheme.onTertiary),
                    ],
                  ),
              );
  }

  Widget _typographySection(BuildContext context) {
    final textTheme = context.textTheme;
    return _Section(
                title: 'Typography',
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('displayLarge', style: textTheme.displayLarge),
                      Text('displayMedium', style: textTheme.displayMedium),
                      Text('displaySmall', style: textTheme.displaySmall),
                      const SizedBox(height: AppDesign.space8),
                      Text('headlineLarge', style: textTheme.headlineLarge),
                      Text('headlineMedium', style: textTheme.headlineMedium),
                      Text('headlineSmall', style: textTheme.headlineSmall),
                      const SizedBox(height: AppDesign.space8),
                      Text('titleLarge', style: textTheme.titleLarge),
                      Text('titleMedium', style: textTheme.titleMedium),
                      Text('titleSmall', style: textTheme.titleSmall),
                      const SizedBox(height: AppDesign.space8),
                      Text('bodyLarge', style: textTheme.bodyLarge),
                      Text('bodyMedium', style: textTheme.bodyMedium),
                      Text('bodySmall', style: textTheme.bodySmall),
                      const SizedBox(height: AppDesign.space8),
                      Text('labelLarge', style: textTheme.labelLarge),
                      Text('labelMedium', style: textTheme.labelMedium),
                      Text('labelSmall', style: textTheme.labelSmall),
                    ],
                  ),
              );
  }

  Widget _spacingSection() => const _Section(
                title: 'Spacing Scale',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SpacingRow(label: 'space4',  value: AppDesign.space4),
                    _SpacingRow(label: 'space8',  value: AppDesign.space8),
                    _SpacingRow(label: 'space12', value: AppDesign.space12),
                    _SpacingRow(label: 'space16', value: AppDesign.space16),
                    _SpacingRow(label: 'space24', value: AppDesign.space24),
                    _SpacingRow(label: 'space32', value: AppDesign.space32),
                    _SpacingRow(label: 'space48', value: AppDesign.space48),
                  ],
                ),
              );

  Widget _radiusSection() => const _Section(
                title: 'Border Radius',
                child: Wrap(
                  spacing: AppDesign.space12,
                  runSpacing: AppDesign.space12,
                  children: [
                    _RadiusChip(label: 'radius8',    radius: AppDesign.radius8),
                    _RadiusChip(label: 'radius12',   radius: AppDesign.radius12),
                    _RadiusChip(label: 'radius16',   radius: AppDesign.radius16),
                    _RadiusChip(label: 'radius24',   radius: AppDesign.radius24),
                    _RadiusChip(label: 'radiusFull', radius: AppDesign.radiusFull),
                  ],
                ),
              );

  Widget _buttonSection() => _Section(
                title: 'AppButton',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final variant in AppVariant.values) ...[
                      for (final type in AppButtonType.values) ...[
                        AppButton(
                          variant: variant,
                          type: type,
                          label: '\${variant.name} / \${type.name}',
                          onPressed: () {},
                        ),
                        const SizedBox(height: AppDesign.space8),
                      ],
                    ],
                    const Text('Shapes:'),
                    const SizedBox(height: AppDesign.space8),
                    AppButton(
                      variant: AppVariant.danger,
                      type: AppButtonType.outlined,
                      shape: AppShape.pill,
                      label: 'Danger / outlined / pill',
                      onPressed: () {},
                    ),
                    const SizedBox(height: AppDesign.space8),
                    AppButton(
                      variant: AppVariant.tertiary,
                      shape: AppShape.pill,
                      label: 'Tertiary / filled / pill',
                      onPressed: () {},
                    ),
                    const SizedBox(height: AppDesign.space16),
                    AppButton(variant: AppVariant.primary,   label: 'With prefix icon', onPressed: () {}, prefixIcon: Icons.add),
                    const SizedBox(height: AppDesign.space8),
                    AppButton(variant: AppVariant.primary,   label: 'With suffix icon', onPressed: () {}, suffixIcon: Icons.arrow_forward),
                    const SizedBox(height: AppDesign.space16),
                    const Text('Sizes:'),
                    const SizedBox(height: AppDesign.space8),
                    AppButton(variant: AppVariant.primary, label: 'Small',  onPressed: () {}, size: AppSize.small),
                    const SizedBox(height: AppDesign.space8),
                    AppButton(variant: AppVariant.primary, label: 'Medium', onPressed: () {}, size: AppSize.medium),
                    const SizedBox(height: AppDesign.space8),
                    AppButton(variant: AppVariant.primary, label: 'Large',  onPressed: () {}, size: AppSize.large),
                    const SizedBox(height: AppDesign.space16),
                    AppButton(
                      variant: AppVariant.primary,
                      label: 'Delete account',
                      onPressed: () {},
                      hint: 'This cannot be undone',
                    ),
                  ],
                ),
              );

  Widget _inputLabelsSection() => _Section(
                title: 'AppInput — label modes',
                child: Column(
                  children: [
                    for (final mode in AppInputLabelMode.values) ...[
                      AppInput(
                        label: 'Label mode: \${mode.name}',
                        hint: 'Hint text',
                        required: true,
                        labelMode: mode,
                      ),
                      const SizedBox(height: AppDesign.space12),
                    ],
                  ],
                ),
              );

  Widget _inputFormatsSection() => _Section(
                title: 'AppInput — formats',
                child: Column(
                  children: [
                    for (final format in AppInputFormat.values) ...[
                      AppInput(
                        label: format.name,
                        hint: 'Format: \${format.name}',
                        format: format,
                      ),
                      const SizedBox(height: AppDesign.space12),
                    ],
                  ],
                ),
              );

  Widget _inputTypesSection() => _Section(
                title: 'AppInput — types',
                child: Column(
                  children: [
                    for (final type in AppInputType.values) ...[
                      AppInput(
                        label: type.name,
                        hint: 'Type: \${type.name}',
                        type: type,
                        prefixIcon: const Icon(Icons.search),
                      ),
                      const SizedBox(height: AppDesign.space12),
                    ],
                  ],
                ),
              );

  Widget _inputVariantsSection() => _Section(
                title: 'AppInput — variants',
                child: Column(
                  children: [
                    for (final variant in AppVariant.values) ...[
                      AppInput(
                        label: variant.name,
                        hint: 'Variant: \${variant.name}',
                        required: true,
                        variant: variant,
                        prefixIcon: const Icon(Icons.person_outline),
                      ),
                      const SizedBox(height: AppDesign.space12),
                    ],
                    const AppInput(
                      label: 'secondary + underline',
                      hint: 'Composed',
                      variant: AppVariant.secondary,
                      type: AppInputType.underline,
                    ),
                    const SizedBox(height: AppDesign.space12),
                    const AppInput(
                      label: 'tertiary + outlined + pill',
                      hint: 'Composed',
                      variant: AppVariant.tertiary,
                      type: AppInputType.outlined,
                      shape: AppShape.pill,
                    ),
                    const SizedBox(height: AppDesign.space12),
                    const AppInput(
                      label: 'danger + filled + pill',
                      hint: 'Composed',
                      variant: AppVariant.danger,
                      shape: AppShape.pill,
                    ),
                  ],
                ),
              );

  Widget _inputSizesSection() => _Section(
                title: 'AppInput — sizes',
                child: Column(
                  children: [
                    for (final size in AppSize.values) ...[
                      AppInput(
                        label: size.name,
                        hint: 'Size: \${size.name}',
                        size: size,
                        prefixIcon: const Icon(Icons.tag),
                      ),
                      const SizedBox(height: AppDesign.space12),
                    ],
                  ],
                ),
              );

  Widget _inputAlignmentSection() => _Section(
                title: 'AppInput — text alignment',
                child: Column(
                  children: [
                    for (final align in [
                      TextAlign.start,
                      TextAlign.center,
                      TextAlign.end,
                    ]) ...[
                      AppInput(
                        label: align.name,
                        hint: 'Aligned \${align.name}',
                        required: true,
                        textAlign: align,
                      ),
                      const SizedBox(height: AppDesign.space12),
                    ],
                  ],
                ),
              );

  Widget _dropdownSection() => _Section(
                title: 'AppDropdownInput',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppDropdownInput<String>(
                      label: 'Dropdown',
                      items: const ['a', 'b', 'c'],
                      idOf: (item) => item,
                      labelOf: (item) => 'Option \${item.toUpperCase()}',
                      selectedId: _selectedDropdown,
                      variant: AppVariant.secondary,
                      onChanged: (value) => setState(() => _selectedDropdown = value),
                      onCleared: () => setState(() => _selectedDropdown = null),
                    ),
                    const SizedBox(height: AppDesign.space12),
                    AppDropdownInput<int>(
                      label: 'Auto-searchable',
                      required: true,
                      items: List.generate(60, (index) => index),
                      idOf: (item) => '\$item',
                      labelOf: (item) => 'Row \${item + 1}',
                      trailingLabelOf: (item) => '#\$item',
                      selectedId: _selectedRow,
                      variant: AppVariant.secondary,
                      onChanged: (value) => setState(() => _selectedRow = value),
                      onCleared: () => setState(() => _selectedRow = null),
                    ),
                  ],
                ),
              );

  Widget _checkboxSection() => _Section(
                title: 'AppCheckbox / AppCheckboxLabel',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final variant in AppVariant.values)
                      AppCheckboxLabel(
                        label: 'Notify me (\${variant.name})',
                        subtitle: variant == AppVariant.primary
                            ? 'With a subtitle'
                            : null,
                        value: _checkboxValues[variant] ?? false,
                        variant: variant,
                        onChanged: (value) =>
                            setState(() => _checkboxValues[variant] = value),
                      ),
                    AppCheckboxLabel(
                      label: 'Accept the terms (required)',
                      value: _accepted,
                      required: true,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      onChanged: (value) => setState(() => _accepted = value),
                    ),
                    const AppCheckboxLabel(
                      label: 'Disabled row',
                      value: false,
                      onChanged: null,
                    ),
                    const AppCheckboxLabel(
                      label: 'Read-only row (ticked, and staying that way)',
                      value: true,
                      readOnly: true,
                    ),
                  ],
                ),
              );

  Widget _leadingIconSection() => _Section(
                title: 'AppLeadingIcon',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Variants:'),
                    const SizedBox(height: AppDesign.space8),
                    Wrap(
                      spacing: AppDesign.space12,
                      runSpacing: AppDesign.space12,
                      children: [
                        for (final variant in AppVariant.values)
                          AppLeadingIcon(
                            icon: Icons.star_outline,
                            variant: variant,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppDesign.space16),
                    const Text('Types:'),
                    const SizedBox(height: AppDesign.space8),
                    Wrap(
                      spacing: AppDesign.space12,
                      runSpacing: AppDesign.space12,
                      children: [
                        for (final type in AppLeadingIconType.values)
                          AppLeadingIcon(
                            icon: Icons.notifications_outlined,
                            type: type,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppDesign.space16),
                    const Text('Shapes & sizes:'),
                    const SizedBox(height: AppDesign.space8),
                    Wrap(
                      spacing: AppDesign.space12,
                      runSpacing: AppDesign.space12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final size in AppSize.values)
                          AppLeadingIcon(
                            icon: Icons.person_outline,
                            shape: AppLeadingIconShape.circle,
                            size: size,
                          ),
                      ],
                    ),
                  ],
                ),
              );

  Widget _confirmDialogSection(BuildContext context) => _Section(
                title: 'AppConfirmDialog',
                child: AppButton(
                  variant: AppVariant.danger,
                  label: 'Show confirm dialog',
                  onPressed: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (_) => const AppConfirmDialog(
                        title: 'Delete item?',
                        message: 'This action cannot be undone.',
                        icon: Icons.delete_outline,
                        variant: AppVariant.danger,
                        confirmLabel: 'Delete',
                      ),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Confirmed: \${confirmed ?? false}')),
                      );
                    }
                  },
                ),
              );

  Widget _actionSheetSection(BuildContext context) => _Section(
                title: 'AppActionSheet',
                child: Wrap(
                  spacing: AppDesign.space8,
                  runSpacing: AppDesign.space8,
                  children: [
                    OutlinedButton(
                      onPressed: () => _showActionSheet(context),
                      child: const Text('Adaptive'),
                    ),
                    OutlinedButton(
                      onPressed: () => _showActionSheet(
                        context,
                        style: AppActionSheetStyle.material,
                      ),
                      child: const Text('Material'),
                    ),
                    OutlinedButton(
                      onPressed: () => _showActionSheet(
                        context,
                        style: AppActionSheetStyle.cupertino,
                      ),
                      child: const Text('Cupertino'),
                    ),
                  ],
                ),
              );

  Widget _loadingDataSection() => const _Section(
                title: 'AppLoadingData',
                child: SizedBox(
                  height: 80,
                  child: AppLoadingData(),
                ),
              );

  Widget _errorViewSection() => _Section(
                title: 'ErrorView',
                child: SizedBox(
                  height: 320,
                  child: ErrorView(
                    message: 'Something went wrong. Please try again.',
                    onRetry: () {},
                  ),
                ),
              );

  Widget _materialCardsSection(BuildContext context) => _Section(
                title: 'Cards',
                child: Column(
                  children: [
                    Card(
                      child: Padding(
                        padding: AppDesign.padding16,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Card title', style: context.textTheme.titleMedium),
                            const SizedBox(height: AppDesign.space4),
                            Text('Card body text.', style: context.textTheme.bodyMedium),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppDesign.space8),
                    Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: AppDesign.borderRadius12,
                        side: BorderSide(color: context.colorScheme.outline),
                      ),
                      child: Padding(
                        padding: AppDesign.padding16,
                        child: Text('Outlined card', style: context.textTheme.bodyMedium),
                      ),
                    ),
                  ],
                ),
              );

  Widget _materialChipsSection() => _Section(
                title: 'Chips',
                child: Wrap(
                  spacing: AppDesign.space8,
                  runSpacing: AppDesign.space8,
                  children: [
                    const Chip(label: Text('Default')),
                    ActionChip(label: const Text('Action'), onPressed: () {}),
                    FilterChip(label: const Text('Filter'), selected: true, onSelected: (_) {}),
                    InputChip(label: const Text('Input'), onDeleted: () {}),
                  ],
                ),
              );

  Widget _dialogsSection(BuildContext context) => _Section(
                title: 'Dialogs & Snackbars',
                child: Wrap(
                  spacing: AppDesign.space8,
                  runSpacing: AppDesign.space8,
                  children: [
                    OutlinedButton(
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: const Text('Dialog title'),
                          content: const Text('Dialog content text.'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                            FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Confirm')),
                          ],
                        ),
                      ),
                      child: const Text('Dialog'),
                    ),
                    OutlinedButton(
                      onPressed: () {
                        const snackBar = SnackBar(content: Text('Snackbar'));
                        ScaffoldMessenger.of(context).showSnackBar(snackBar);
                      },
                      child: const Text('Snackbar'),
                    ),
                    OutlinedButton(
                      onPressed: () {
                        final snackBar = SnackBar(
                          content: const Text('Error'),
                          backgroundColor: context.colorScheme.error,
                        );
                        ScaffoldMessenger.of(context).showSnackBar(snackBar);
                      },
                      child: const Text('Error Snackbar'),
                    ),
                  ],
                ),
              );

  Widget _bottomSheetSection(BuildContext context) => _Section(
                title: 'Bottom Sheet',
                child: OutlinedButton(
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(AppDesign.radius24),
                      ),
                    ),
                    builder: (_) => Padding(
                      padding: AppDesign.paddingPage,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Bottom Sheet', style: context.textTheme.titleLarge),
                          const SizedBox(height: AppDesign.space8),
                          Text('Content goes here.', style: context.textTheme.bodyMedium),
                          const SizedBox(height: AppDesign.space24),
                          AppButton(
                            variant: AppVariant.secondary,
                            label: 'Close',
                            onPressed: () => Navigator.pop(context),
                          ),
                          const SizedBox(height: AppDesign.space16),
                        ],
                      ),
                    ),
                  ),
                  child: const Text('Show Bottom Sheet'),
                ),
              );

  Widget _buttonStatesSection() => _Section(
                title: 'AppButton — loading & disabled',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppButton(
                      variant: AppVariant.primary,
                      label: 'Tap to load for 2s',
                      isLoading: _buttonLoading,
                      onPressed: () async {
                        setState(() => _buttonLoading = true);
                        await Future<void>.delayed(const Duration(seconds: 2));
                        if (mounted) setState(() => _buttonLoading = false);
                      },
                    ),
                    const SizedBox(height: AppDesign.space8),
                    const AppButton(
                      variant: AppVariant.primary,
                      label: 'Disabled (onPressed: null)',
                      onPressed: null,
                    ),
                    const SizedBox(height: AppDesign.space8),
                    AppButton(
                      variant: AppVariant.primary,
                      label: 'Disabled (isDisabled: true)',
                      isDisabled: true,
                      onPressed: () {},
                    ),
                    const SizedBox(height: AppDesign.space8),
                    const AppButton(
                      variant: AppVariant.danger,
                      type: AppButtonType.outlined,
                      label: 'Disabled outlined',
                      onPressed: null,
                    ),
                  ],
                ),
              );

  Widget _switchSection() => _Section(
                title: 'AppSwitch',
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Enable notifications'),
                        AppSwitch(
                          value: _switchValue,
                          onChanged: (value) => setState(() => _switchValue = value),
                        ),
                      ],
                    ),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Managed by your administrator'),
                        AppSwitch(value: true, readOnly: true),
                      ],
                    ),
                  ],
                ),
              );

  Widget _segmentedSection() => _Section(
                title: 'AppSegmented',
                child: AppSegmented<int>(
                  segments: const [0, 1, 2],
                  selected: _segment,
                  labelOf: (index) => const ['Day', 'Week', 'Month'][index],
                  onChanged: (index) => setState(() => _segment = index),
                ),
              );

  Widget _choiceChipSection() => _Section(
                title: 'AppChoiceChip',
                child: Wrap(
                  spacing: AppDesign.space8,
                  runSpacing: AppDesign.space8,
                  children: [
                    for (var i = 0; i < 4; i++)
                      AppChoiceChip(
                        label: const ['All', 'Food', 'Travel', 'Bills'][i],
                        selected: _choices.contains(i),
                        onSelected: (isSelected) => setState(() {
                          if (isSelected) {
                            _choices.add(i);
                          } else {
                            _choices.remove(i);
                          }
                        }),
                      ),
                  ],
                ),
              );

  Widget _radioGroupSection() => _Section(
                title: 'AppRadioGroup',
                child: AppRadioGroup<int>(
                  values: const [0, 1, 2],
                  groupValue: _radioValue,
                  labelOf: (index) => const ['Card', 'Bank transfer', 'Cash'][index],
                  subtitleOf: (index) => index == 0 ? 'Visa ending 4242' : null,
                  onChanged: (index) => setState(() => _radioValue = index),
                ),
              );

  Widget _sliderSection() => _Section(
                title: 'AppSlider',
                child: AppSlider(
                  value: _sliderValue,
                  divisions: 10,
                  label: '\${(_sliderValue * 100).round()}%',
                  onChanged: (value) => setState(() => _sliderValue = value),
                ),
              );

  Widget _listTileSection() => _Section(
                title: 'AppListTile',
                child: Column(
                  children: [
                    AppListTile(
                      leading: const AppLeadingIcon(icon: Icons.person_outline),
                      title: 'Account',
                      subtitle: 'Profile, security, devices',
                      showChevron: true,
                      onTap: () {},
                    ),
                    AppListTile(
                      leading: const AppLeadingIcon(
                        icon: Icons.notifications_outlined,
                        variant: AppVariant.secondary,
                      ),
                      title: 'Notifications',
                      trailing: AppSwitch(
                        value: _switchValue,
                        onChanged: (value) => setState(() => _switchValue = value),
                      ),
                    ),
                    AppListTile(
                      leading: const AppLeadingIcon(
                        icon: Icons.logout,
                        variant: AppVariant.danger,
                      ),
                      title: 'Log out',
                      danger: true,
                      onTap: () {},
                    ),
                  ],
                ),
              );

  Widget _pagedListSection(BuildContext context) => _Section(
                title: 'AppPagedList',
                child: SizedBox(
                  height: 260,
                  child: AppPagedList<int>(
                    items: List.generate(_pagedCount, (index) => index + 1),
                    hasMore: _pagedCount < 36,
                    isLoadingMore: _pagedLoading,
                    error: _pagedError,
                    onLoadMore: _previewLoadMore,
                    onRefresh: () async => setState(() {
                      _pagedCount = 12;
                      _pagedError = null;
                      _pagedFailedOnce = false;
                    }),
                    itemBuilder: (context, number) => AppListTile(
                      title: 'Row \$number',
                      subtitle: 'Page \${(number - 1) ~/ 12 + 1}',
                    ),
                  ),
                ),
              );

  Widget _cardSection() => _Section(
                title: 'AppCard',
                child: Column(
                  children: [
                    for (final type in AppCardType.values) ...[
                      AppCard(
                        type: type,
                        child: Row(
                          children: [
                            Expanded(child: Text('\${type.name} card')),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppDesign.space8),
                    ],
                  ],
                ),
              );

  Widget _singleScrollViewSection() => _Section(
                title: 'AppSingleScrollView',
                child: SizedBox(
                  height: 160,
                  child: AppCard(
                    padding: EdgeInsets.zero,
                    child: AppSingleScrollView(
                      safeArea: false,
                      child: Column(
                        children: [
                          for (var i = 1; i <= 8; i++)
                            AppListTile(title: 'Scrollable row \$i'),
                        ],
                      ),
                    ),
                  ),
                ),
              );

  Widget _tagsAndBadgesSection() => const _Section(
                title: 'AppTag & AppBadge',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppDesign.space8,
                      runSpacing: AppDesign.space8,
                      children: [
                        AppTag(label: 'Neutral'),
                        AppTag(
                          label: 'Active',
                          status: AppTagStatus.success,
                          icon: Icons.check,
                        ),
                        AppTag(label: 'Pending', status: AppTagStatus.warning),
                        AppTag(label: 'Failed', status: AppTagStatus.error),
                        AppTag(label: 'Info', status: AppTagStatus.info),
                      ],
                    ),
                    SizedBox(height: AppDesign.space16),
                    Row(
                      children: [
                        AppBadge(
                          count: 3,
                          child: Icon(Icons.notifications_outlined),
                        ),
                        SizedBox(width: AppDesign.space24),
                        AppBadge(showDot: true, child: Icon(Icons.mail_outline)),
                        SizedBox(width: AppDesign.space24),
                        AppBadge(
                          count: 128,
                          child: Icon(Icons.chat_bubble_outline),
                        ),
                      ],
                    ),
                  ],
                ),
              );

  Widget _otpInputSection() => _Section(
                title: 'AppOtpInput',
                child: AppOtpInput(
                  label: 'Verification code',
                  length: 5,
                  autoFocus: false,
                  onCompleted: (code) {},
                ),
              );

  Widget _signaturePadSection() => _Section(
                title: 'AppSignaturePad',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    AppSignaturePad(controller: _signature),
                    TextButton(
                      onPressed: _signature.clear,
                      child: const Text('Clear'),
                    ),
                  ],
                ),
              );

  Widget _toastSection(BuildContext context) => _Section(
                title: 'AppToast',
                child: Wrap(
                  spacing: AppDesign.space8,
                  runSpacing: AppDesign.space8,
                  children: [
                    OutlinedButton(
                      onPressed: () =>
                          AppToast.success(context, 'Saved successfully'),
                      child: const Text('Success'),
                    ),
                    OutlinedButton(
                      onPressed: () =>
                          AppToast.error(context, 'Something failed'),
                      child: const Text('Error'),
                    ),
                    OutlinedButton(
                      onPressed: () => AppToast.show(
                        context,
                        'Heads up',
                        type: AppToastType.warning,
                      ),
                      child: const Text('Warning'),
                    ),
                    OutlinedButton(
                      onPressed: () => AppToast.info(context, 'For your info'),
                      child: const Text('Info'),
                    ),
                    OutlinedButton(
                      onPressed: () => AppToast.show(
                        context,
                        'Check your connection and try again.',
                        title: 'Could not save',
                        type: AppToastType.error,
                        actionLabel: 'Retry',
                        onAction: () {},
                      ),
                      child: const Text('Title + action'),
                    ),
                    OutlinedButton(
                      onPressed: () => AppToast.show(
                        context,
                        'Stays until you send it away.',
                        title: 'Dismissible',
                        showClose: true,
                        duration: const Duration(seconds: 10),
                      ),
                      child: const Text('With close'),
                    ),
                  ],
                ),
              );

  Widget _skeletonListSection() => const _Section(
                title: 'AppSkeletonList',
                child: SizedBox(
                  height: 240,
                  child: AppSkeletonList(
                    itemCount: 3,
                    padding: EdgeInsets.zero,
                  ),
                ),
              );

  Widget _screenLockSection(BuildContext context) => _Section(
                title: 'AppScreenLock (PopScope + AbsorbPointer)',
                child: AppScreenLock(
                  locked: _locked,
                  dim: true,
                  showProgress: true,
                  child: Container(
                    height: 120,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color:
                          context.colorScheme.surfaceContainerLowest,
                      borderRadius: AppDesign.borderRadius12,
                    ),
                    child: AppButton(
                      variant: AppVariant.primary,
                      width: 200,
                      label: 'Lock screen for 2s',
                      onPressed: () async {
                        setState(() => _locked = true);
                        await Future<void>.delayed(const Duration(seconds: 2));
                        if (mounted) setState(() => _locked = false);
                      },
                    ),
                  ),
                ),
              );

  Widget _bottomNavSection(BuildContext context) => _Section(
                title: 'AppBottomNav',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ..._dockedBottomNavs(),
                    ..._floatingBottomNavs(context),
                    const Text('classic / docked / border:'),
                    const SizedBox(height: AppDesign.space8),
                    AppBottomNav(
                      index: _navIndex,
                      style: AppBottomNavStyle.classic,
                      borderColor: context.colorScheme.primary,
                      onDestinationSelected: (index) =>
                          setState(() => _navIndex = index),
                      destinations: _navDestinations,
                    ),
                  ],
                ),
              );

  List<Widget> _dockedBottomNavs() => [
                    for (final style in AppBottomNavStyle.values) ...[
                      Text('\${style.name}:'),
                      const SizedBox(height: AppDesign.space8),
                      AppBottomNav(
                        index: _navIndex,
                        style: style,
                        onDestinationSelected: (index) =>
                            setState(() => _navIndex = index),
                        destinations: _navDestinations,
                      ),
                      const SizedBox(height: AppDesign.space16),
                    ],
                    const Text('pill / labels below:'),
                    const SizedBox(height: AppDesign.space8),
                    AppBottomNav(
                      index: _navIndex,
                      style: AppBottomNavStyle.pill,
                      labels: AppBottomNavLabels.below,
                      onDestinationSelected: (index) =>
                          setState(() => _navIndex = index),
                      destinations: _navDestinations,
                    ),
                    const SizedBox(height: AppDesign.space16),
                    const Text('dot / labels below:'),
                    const SizedBox(height: AppDesign.space8),
                    AppBottomNav(
                      index: _navIndex,
                      style: AppBottomNavStyle.dot,
                      labels: AppBottomNavLabels.below,
                      onDestinationSelected: (index) =>
                          setState(() => _navIndex = index),
                      destinations: _navDestinations,
                    ),
                    const SizedBox(height: AppDesign.space16),
                    const Text('pill / labels below / square pill:'),
                    const SizedBox(height: AppDesign.space8),
                    AppBottomNav(
                      index: _navIndex,
                      style: AppBottomNavStyle.pill,
                      labels: AppBottomNavLabels.below,
                      pillShape: AppBottomNavShape.square,
                      onDestinationSelected: (index) =>
                          setState(() => _navIndex = index),
                      destinations: _navDestinations,
                    ),
                    const SizedBox(height: AppDesign.space16),
                    const Text('classic / labels none:'),
                    const SizedBox(height: AppDesign.space8),
                    AppBottomNav(
                      index: _navIndex,
                      style: AppBottomNavStyle.classic,
                      labels: AppBottomNavLabels.none,
                      onDestinationSelected: (index) =>
                          setState(() => _navIndex = index),
                      destinations: _navDestinations,
                    ),
                    const SizedBox(height: AppDesign.space16),
  ];

  List<Widget> _floatingBottomNavs(BuildContext context) => [
                    for (final shape in AppBottomNavShape.values) ...[
                      Text('pill / floating / \${shape.name}:'),
                      const SizedBox(height: AppDesign.space8),
                      ColoredBox(
                        color:
                            context.colorScheme.surfaceContainerLowest,
                        child: AppBottomNav(
                          index: _navIndex,
                          style: AppBottomNavStyle.pill,
                          floating: true,
                          floatingShape: shape,
                          onDestinationSelected: (index) =>
                              setState(() => _navIndex = index),
                          destinations: _navDestinations,
                        ),
                      ),
                      const SizedBox(height: AppDesign.space16),
                    ],
                    const Text('pill / floating / hug + border:'),
                    const SizedBox(height: AppDesign.space8),
                    ColoredBox(
                      color: context.colorScheme
                          .surfaceContainerLowest,
                      child: AppBottomNav(
                        index: _navIndex,
                        style: AppBottomNavStyle.pill,
                        floating: true,
                        floatingWidth: AppBottomNavWidth.hug,
                        borderColor:
                            context.colorScheme.outlineVariant,
                        onDestinationSelected: (index) =>
                            setState(() => _navIndex = index),
                        destinations: _navDestinations,
                      ),
                    ),
                    const SizedBox(height: AppDesign.space16),
                    const Text('material / floating / hug:'),
                    const SizedBox(height: AppDesign.space8),
                    ColoredBox(
                      color: context.colorScheme
                          .surfaceContainerLowest,
                      child: AppBottomNav(
                        index: _navIndex,
                        floating: true,
                        floatingShape: AppBottomNavShape.rounded,
                        floatingWidth: AppBottomNavWidth.hug,
                        onDestinationSelected: (index) =>
                            setState(() => _navIndex = index),
                        destinations: _navDestinations,
                      ),
                    ),
                    const SizedBox(height: AppDesign.space16),
                    const Text('material / floating / max width 320:'),
                    const SizedBox(height: AppDesign.space8),
                    ColoredBox(
                      color: context.colorScheme
                          .surfaceContainerLowest,
                      child: AppBottomNav(
                        index: _navIndex,
                        floating: true,
                        floatingShape: AppBottomNavShape.rounded,
                        floatingMaxWidth: 320,
                        onDestinationSelected: (index) =>
                            setState(() => _navIndex = index),
                        destinations: _navDestinations,
                      ),
                    ),
                    const SizedBox(height: AppDesign.space16),
                    for (final collapsed in [false, true]) ...[
                      Text(
                        'tonal / floating / border'
                        '\${collapsed ? ' / labels collapsed' : ''}:',
                      ),
                      const SizedBox(height: AppDesign.space8),
                      ColoredBox(
                        color: context.colorScheme
                            .surfaceContainerLowest,
                        child: AppBottomNav(
                          index: _navIndex,
                          style: AppBottomNavStyle.tonal,
                          floating: true,
                          borderColor:
                              context.colorScheme.outlineVariant,
                          labelsCollapsed: collapsed,
                          onDestinationSelected: (index) =>
                              setState(() => _navIndex = index),
                          destinations: _navDestinations,
                        ),
                      ),
                      const SizedBox(height: AppDesign.space16),
                    ],
  ];

  Widget _bottomSheetScaffoldSection(BuildContext context) => _Section(
                title: 'AppBottomSheetScaffold',
                child: OutlinedButton(
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    backgroundColor: Colors.transparent,
                    isScrollControlled: true,
                    builder: (_) => AppBottomSheetScaffold(
                      title: 'Confirm payment',
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Send \\\$120.00 to Jane Doe?',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppDesign.space24),
                          AppButton(
                            variant: AppVariant.primary,
                            label: 'Confirm',
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                  child: const Text('Show sheet with handle'),
                ),
              );

  Widget _iconButtonSection() => _Section(
                title: 'AppIconButton',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Types (primary):'),
                    const SizedBox(height: AppDesign.space8),
                    Wrap(
                      spacing: AppDesign.space12,
                      runSpacing: AppDesign.space12,
                      children: [
                        for (final type in AppIconButtonType.values)
                          AppIconButton(
                            icon: Icons.favorite_outline,
                            type: type,
                            tooltip: type.name,
                            onPressed: () {},
                          ),
                      ],
                    ),
                    const SizedBox(height: AppDesign.space16),
                    const Text('Variants (tonal):'),
                    const SizedBox(height: AppDesign.space8),
                    Wrap(
                      spacing: AppDesign.space12,
                      runSpacing: AppDesign.space12,
                      children: [
                        for (final variant in AppVariant.values)
                          AppIconButton(
                            icon: Icons.share_outlined,
                            variant: variant,
                            type: AppIconButtonType.tonal,
                            tooltip: variant.name,
                            onPressed: () {},
                          ),
                      ],
                    ),
                    const SizedBox(height: AppDesign.space16),
                    const Text('Sizes, shape & states:'),
                    const SizedBox(height: AppDesign.space8),
                    Wrap(
                      spacing: AppDesign.space12,
                      runSpacing: AppDesign.space12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final size in AppSize.values)
                          AppIconButton(
                            icon: Icons.edit_outlined,
                            type: AppIconButtonType.filled,
                            size: size,
                            tooltip: size.name,
                            onPressed: () {},
                          ),
                        AppIconButton(
                          icon: Icons.delete_outline,
                          variant: AppVariant.danger,
                          type: AppIconButtonType.outlined,
                          shape: AppIconButtonShape.rounded,
                          tooltip: 'rounded',
                          onPressed: () {},
                        ),
                        const AppIconButton(
                          icon: Icons.cloud_upload_outlined,
                          type: AppIconButtonType.tonal,
                          isLoading: true,
                        ),
                        const AppIconButton(
                          icon: Icons.block,
                          type: AppIconButtonType.filled,
                          tooltip: 'disabled',
                        ),
                      ],
                    ),
                  ],
                ),
              );

  Widget _textButtonSection() => _Section(
                title: 'AppTextButton',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Types (primary):'),
                    const SizedBox(height: AppDesign.space8),
                    Wrap(
                      spacing: AppDesign.space8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final type in AppTextButtonType.values)
                          AppTextButton(
                            label: type.name,
                            type: type,
                            onPressed: () {},
                          ),
                      ],
                    ),
                    const SizedBox(height: AppDesign.space16),
                    const Text('Variants (plain):'),
                    const SizedBox(height: AppDesign.space8),
                    Wrap(
                      spacing: AppDesign.space8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final variant in AppTextButtonVariant.values)
                          AppTextButton(
                            label: variant.name,
                            variant: variant,
                            onPressed: () {},
                          ),
                      ],
                    ),
                    const SizedBox(height: AppDesign.space16),
                    const Text('Sizes (tonal, pill):'),
                    const SizedBox(height: AppDesign.space8),
                    Wrap(
                      spacing: AppDesign.space8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final size in AppSize.values)
                          AppTextButton(
                            label: size.name,
                            size: size,
                            type: AppTextButtonType.tonal,
                            shape: AppShape.pill,
                            onPressed: () {},
                          ),
                      ],
                    ),
                    const SizedBox(height: AppDesign.space16),
                    const Text('Icons & states:'),
                    const SizedBox(height: AppDesign.space8),
                    Wrap(
                      spacing: AppDesign.space8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AppTextButton(
                          label: 'See all',
                          suffixIcon: Icons.chevron_right,
                          onPressed: () {},
                        ),
                        AppTextButton(
                          label: 'Add note',
                          prefixIcon: Icons.add,
                          variant: AppTextButtonVariant.secondary,
                          onPressed: () {},
                        ),
                        const AppTextButton(label: 'Resending…', isLoading: true),
                        const AppTextButton(
                          label: 'Disabled',
                          variant: AppTextButtonVariant.danger,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDesign.space16),
                    const Text('Dense — no touch target, for a tight row:'),
                    const SizedBox(height: AppDesign.space8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Recent orders'),
                        AppTextButton(
                          label: 'See all',
                          size: AppSize.small,
                          dense: true,
                          onPressed: () {},
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDesign.space16),
                    const Text('Bare + aligned right — just the link:'),
                    const SizedBox(height: AppDesign.space8),
                    AppTextButton(
                      label: 'Forgot password?',
                      type: AppTextButtonType.underlined,
                      size: AppSize.small,
                      bare: true,
                      alignment: Alignment.centerRight,
                      onPressed: () {},
                    ),
                  ],
                ),
              );

  Widget _headingSizesSection() => _Section(
                title: 'AppHeading — sizes',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final size in AppHeadingSize.values)
                      AppHeading(
                        title: size.name,
                        subtitle: 'With a supporting line',
                        size: size,
                      ),
                  ],
                ),
              );

  Widget _headingVariantsSection() => _Section(
                title: 'AppHeading — variants, align & extras',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final variant in AppHeadingVariant.values)
                      AppHeading(
                        title: variant.name,
                        size: AppHeadingSize.small,
                        variant: variant,
                      ),
                    const SizedBox(height: AppDesign.space8),
                    for (final align in AppHeadingAlign.values)
                      AppHeading(
                        title: 'Aligned \${align.name}',
                        subtitle: 'The subtitle follows the title',
                        size: AppHeadingSize.small,
                        align: align,
                      ),
                    const SizedBox(height: AppDesign.space8),
                    const AppHeading(
                      title: 'With an icon',
                      icon: Icons.tune,
                      variant: AppHeadingVariant.primary,
                    ),
                    AppHeading(
                      title: 'With a trailing slot',
                      subtitle: 'And a rule under it',
                      divider: true,
                      trailing: AppIconButton(
                        icon: Icons.more_horiz,
                        onPressed: () {},
                      ),
                    ),
                    const SizedBox(height: AppDesign.space8),
                    const AppHeading(
                      title: 'A title long enough that it has to stop somewhere '
                          'rather than run on down the screen',
                      size: AppHeadingSize.small,
                      maxLines: 1,
                    ),
                  ],
                ),
              );

  Widget _richTextSection(BuildContext context) => _Section(
                title: 'AppRichText',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('A style per span:'),
                    const SizedBox(height: AppDesign.space8),
                    AppRichText(
                      style: context.textTheme.bodyLarge,
                      spans: const [
                        AppSpan('Plain, '),
                        AppSpan.bold('bold'),
                        AppSpan(', '),
                        AppSpan('italic', italic: true),
                        AppSpan(', '),
                        AppSpan('muted', variant: AppSpanVariant.muted),
                        AppSpan(', '),
                        AppSpan('danger', variant: AppSpanVariant.danger),
                        AppSpan(', '),
                        AppSpan(
                          'struck',
                          decoration: TextDecoration.lineThrough,
                        ),
                        AppSpan(' and '),
                        AppSpan(
                          '1.6×',
                          scale: 1.6,
                          weight: FontWeight.w700,
                          variant: AppSpanVariant.primary,
                        ),
                        AppSpan('.'),
                      ],
                    ),
                    const SizedBox(height: AppDesign.space16),
                    const Text('Tappable spans — tap either, hold the second:'),
                    const SizedBox(height: AppDesign.space8),
                    AppRichText(
                      spans: [
                        const AppSpan('By continuing you agree to our '),
                        AppSpan.link(
                          'Terms',
                          onTap: () => AppToast.info(context, 'Terms tapped'),
                        ),
                        const AppSpan(' and '),
                        AppSpan.link(
                          'Privacy Policy',
                          onTap: () => AppToast.info(context, 'Privacy tapped'),
                          onLongPress: () =>
                              AppToast.success(context, 'Link copied'),
                        ),
                        const AppSpan('.'),
                      ],
                    ),
                    const SizedBox(height: AppDesign.space16),
                    const Text('An icon, and a whole widget, inline:'),
                    const SizedBox(height: AppDesign.space8),
                    const AppRichText(
                      spans: [
                        AppSpan('Delivery by '),
                        AppSpan.bold('Friday'),
                        AppSpan(' '),
                        AppSpan.icon(
                          Icons.local_shipping_outlined,
                          variant: AppSpanVariant.primary,
                        ),
                        AppSpan('  '),
                        AppSpan.widget(
                          AppTag(
                            label: 'On time',
                            status: AppTagStatus.success,
                            icon: Icons.check,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDesign.space16),
                    const Text('A sentence from {placeholders}:'),
                    const SizedBox(height: AppDesign.space8),
                    AppRichText(
                      spans: _signedInSpans(context),
                    ),
                    const SizedBox(height: AppDesign.space16),
                    const Text('Search highlighting:'),
                    const SizedBox(height: AppDesign.space8),
                    AppRichText(
                      selectable: true,
                      spans: AppSpan.highlight(
                        'The quick brown fox jumps over the lazy dog.',
                        query: _query.isEmpty ? 'the' : _query,
                      ),
                    ),
                    const SizedBox(height: AppDesign.space4),
                    Text(
                      _query.isEmpty
                          ? 'Type in AppSearchField above to change the query.'
                          : 'Matching "\$_query"',
                      style: context.textTheme.bodySmall,
                    ),
                  ],
                ),
              );

  List<AppSpan> _signedInSpans(BuildContext context) =>
      AppSpan.template('Signed in as {email}. {action} at any time.', {
        'email': const AppSpan.bold(
          'ana@example.com',
          variant: AppSpanVariant.neutral,
        ),
        'action': AppSpan.link(
          'Switch account',
          onTap: () => AppToast.info(context, 'Switch account'),
        ),
      });

  Widget _searchFieldSection(BuildContext context) => _Section(
                title: 'AppSearchField',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppSearchField(
                      hint: 'Search transactions',
                      onChanged: (value) => setState(() => _query = value),
                    ),
                    const SizedBox(height: AppDesign.space8),
                    Text(
                      _query.isEmpty ? 'Query: (empty)' : 'Query: \$_query',
                      style: context.textTheme.bodySmall,
                    ),
                    const SizedBox(height: AppDesign.space12),
                    const AppSearchField(
                      hint: 'Outlined + rounded',
                      variant: AppVariant.secondary,
                      type: AppInputType.outlined,
                      shape: AppShape.rounded,
                    ),
                  ],
                ),
              );

  Widget _stepperSection() => _Section(
                title: 'AppStepper',
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Quantity'),
                    AppStepper(
                      value: _quantity,
                      min: 1,
                      max: 10,
                      onChanged: (value) => setState(() => _quantity = value),
                    ),
                  ],
                ),
              );

  Widget _checkboxShapesSection() => _Section(
                title: 'AppCheckbox — shapes',
                child: Row(
                  children: [
                    AppCheckbox(
                      value: _plainCheckbox,
                      onChanged: (value) =>
                          setState(() => _plainCheckbox = value ?? false),
                    ),
                    const SizedBox(width: AppDesign.space16),
                    AppCheckbox(
                      value: _plainCheckbox,
                      shape: AppShape.pill,
                      variant: AppVariant.tertiary,
                      onChanged: (value) =>
                          setState(() => _plainCheckbox = value ?? false),
                    ),
                  ],
                ),
              );

  Widget _dateAndTimeSection() => _Section(
                title: 'AppDateInput / AppTimeInput',
                child: Column(
                  children: [
                    AppDateInput(
                      label: 'Date of birth',
                      hint: 'Pick a date',
                      required: true,
                      onChanged: (_) {},
                    ),
                    const SizedBox(height: AppDesign.space12),
                    AppTimeInput(
                      label: 'Reminder',
                      hint: 'Pick a time',
                      variant: AppVariant.secondary,
                      onChanged: (_) {},
                    ),
                  ],
                ),
              );

  Widget _sectionHeaderSection() => _Section(
                title: 'AppSectionHeader',
                child: AppSectionHeader(
                  title: 'Recent activity',
                  subtitle: 'Last 30 days',
                  actionLabel: 'See all',
                  onAction: () {},
                ),
              );

  Widget _cardTileSection() => _Section(
                title: 'AppCardTile',
                child: Column(
                  children: [
                    AppCardTile(
                      leading: const AppLeadingIcon(
                        icon: Icons.credit_card_outlined,
                      ),
                      title: 'Payment method',
                      subtitle: 'Visa ending 4242',
                      showChevron: true,
                      onTap: () {},
                    ),
                    const SizedBox(height: AppDesign.space8),
                    AppCardTile(
                      cardType: AppCardType.outlined,
                      leading: const AppLeadingIcon(
                        icon: Icons.receipt_long_outlined,
                        variant: AppVariant.tertiary,
                      ),
                      title: 'Billing history',
                      showChevron: true,
                      onTap: () {},
                    ),
                  ],
                ),
              );

  Widget _expansionTileSection() => const _Section(
                title: 'AppExpansionTile',
                child: AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      AppExpansionTile(
                        title: 'Shipping options',
                        subtitle: 'Standard, express, pickup',
                        leading: AppLeadingIcon(
                          icon: Icons.local_shipping_outlined,
                        ),
                        initiallyExpanded: true,
                        children: [
                          Text('Standard — 3-5 business days, free.'),
                          SizedBox(height: AppDesign.space8),
                          Text('Express — next business day.'),
                        ],
                      ),
                      AppExpansionTile(
                        title: 'Returns',
                        children: [Text('30 days, no questions asked.')],
                      ),
                    ],
                  ),
                ),
              );

  Widget _bannerSection() => _Section(
                title: 'AppBanner',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_bannerVisible) ...[
                      AppBanner(
                        title: 'Verify your email',
                        message:
                            'Verify jane@example.com to enable payouts.',
                        status: AppTagStatus.warning,
                        actionLabel: 'Resend link',
                        onAction: () {},
                        onDismiss: () =>
                            setState(() => _bannerVisible = false),
                      ),
                      const SizedBox(height: AppDesign.space8),
                    ] else ...[
                      AppButton(
                        variant: AppVariant.secondary,
                        type: AppButtonType.ghost,
                        label: 'Bring the dismissed banner back',
                        onPressed: () =>
                            setState(() => _bannerVisible = true),
                      ),
                      const SizedBox(height: AppDesign.space8),
                    ],
                    const AppBanner(
                      message: 'Your changes were saved.',
                      status: AppTagStatus.success,
                    ),
                    const SizedBox(height: AppDesign.space8),
                    const AppBanner(
                      message: 'We could not reach the server.',
                      status: AppTagStatus.error,
                    ),
                    const SizedBox(height: AppDesign.space8),
                    const AppBanner(
                      message: 'Read-only mode — you are offline.',
                      status: AppTagStatus.neutral,
                    ),
                  ],
                ),
              );

  Widget _progressBarSection() => _Section(
                title: 'AppProgressBar',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppProgressBar(
                      value: _progress,
                      label: 'Uploading photo',
                      showPercent: true,
                    ),
                    const SizedBox(height: AppDesign.space16),
                    AppSlider(
                      value: _progress,
                      label: 'Drag to change progress',
                      onChanged: (value) => setState(() => _progress = value),
                    ),
                    const SizedBox(height: AppDesign.space8),
                    for (final size in AppSize.values) ...[
                      AppProgressBar(value: 0.6, size: size),
                      const SizedBox(height: AppDesign.space8),
                    ],
                    const AppProgressBar(
                      variant: AppVariant.tertiary,
                      label: 'Indeterminate (no value)',
                    ),
                  ],
                ),
              );

  Widget _stepIndicatorSection() => _Section(
                title: 'AppStepIndicator',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppStepIndicator(currentStep: _wizardStep, stepCount: 4),
                    const SizedBox(height: AppDesign.space16),
                    AppStepIndicator(
                      currentStep: _wizardStep,
                      stepCount: 4,
                      type: AppStepIndicatorType.dots,
                    ),
                    const SizedBox(height: AppDesign.space16),
                    AppStepIndicator(
                      currentStep: _wizardStep,
                      stepCount: 4,
                      type: AppStepIndicatorType.numbered,
                      labels: const ['Account', 'Profile', 'Payment', 'Done'],
                    ),
                    const SizedBox(height: AppDesign.space16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AppIconButton(
                          icon: Icons.chevron_left,
                          type: AppIconButtonType.tonal,
                          tooltip: 'Previous step',
                          onPressed: _wizardStep == 0
                              ? null
                              : () => setState(() => _wizardStep--),
                        ),
                        const SizedBox(width: AppDesign.space16),
                        AppIconButton(
                          icon: Icons.chevron_right,
                          type: AppIconButtonType.tonal,
                          tooltip: 'Next step',
                          onPressed: _wizardStep == 3
                              ? null
                              : () => setState(() => _wizardStep++),
                        ),
                      ],
                    ),
                  ],
                ),
              );

  Widget _avatarAndImageSection() => const _Section(
                title: 'AppAvatar & AppImage',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Initials fallback (no URL):'),
                    SizedBox(height: AppDesign.space8),
                    Wrap(
                      spacing: AppDesign.space12,
                      runSpacing: AppDesign.space12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AppAvatar(name: 'Jane Doe', size: AppAvatarSize.chat),
                        AppAvatar(name: 'Ada Lovelace'),
                        AppAvatar(
                          name: 'Grace Hopper',
                          size: AppAvatarSize.detail,
                        ),
                        AppAvatar(
                          name: 'Alan Turing',
                          size: AppAvatarSize.detail,
                          shape: AppShape.rounded,
                        ),
                        AppAvatar(),
                      ],
                    ),
                    SizedBox(height: AppDesign.space16),
                    Text(
                      'AppImage draws an icon when a picture is missing, or your own '
                      'placeholderAsset.',
                    ),
                    SizedBox(height: AppDesign.space8),
                    Wrap(
                      spacing: AppDesign.space12,
                      runSpacing: AppDesign.space12,
                      children: [
                        AppImage(size: AppImageSize.small),
                        AppImage(
                          size: AppImageSize.small,
                          shape: AppImageShape.circle,
                        ),
                      ],
                    ),
                  ],
                ),
              );

  Widget _emptyViewSection() => _Section(
                title: 'EmptyView',
                child: SizedBox(
                  height: 320,
                  child: EmptyView(
                    title: 'No transactions yet',
                    message: 'Your payments will show up here.',
                    actionLabel: 'Add one',
                    onAction: () {},
                  ),
                ),
              );

  Widget _loadingActionOverlaySection(BuildContext context) => _Section(
                title: 'AppLoadingActionOverlay',
                child: AppLoadingActionOverlay(
                  isLoading: _overlayLoading,
                  child: Container(
                    height: 140,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color:
                          context.colorScheme.surfaceContainerLowest,
                      borderRadius: AppDesign.borderRadius12,
                    ),
                    child: AppButton(
                      variant: AppVariant.primary,
                      width: 220,
                      label: 'Cover this box for 3s',
                      onPressed: () async {
                        setState(() => _overlayLoading = true);
                        await Future<void>.delayed(const Duration(seconds: 3));
                        if (mounted) setState(() => _overlayLoading = false);
                      },
                    ),
                  ),
                ),
              );

  Widget _shapesSection() => _Section(
                title: 'AppShape — one word across the kit',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppDesign.space12,
                  children: [
                    for (final shape in AppShape.values) ...[
                      AppCard(
                        shape: shape,
                        variant: AppVariant.primary,
                        type: AppCardType.outlined,
                        child: Text(shape.name),
                      ),
                      AppBanner(
                        shape: shape,
                        type: AppTagType.outlined,
                        message: 'A banner takes a shape and a type too',
                      ),
                      Wrap(
                        spacing: AppDesign.space8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          AppAvatar(name: 'Mo', shape: shape),
                          AppTag(label: 'New', shape: shape),
                          AppTag(
                            label: 'Filled',
                            shape: shape,
                            type: AppTagType.filled,
                          ),
                          AppChoiceChip(
                            label: shape.name,
                            selected: true,
                            shape: shape,
                            onSelected: (_) {},
                          ),
                        ],
                      ),
                      AppProgressBar(value: 0.6, shape: shape),
                    ],
                  ],
                ),
              );

  Widget _phoneInputSection() => _Section(
                title: 'AppPhoneInput',
                child: AppPhoneInput(
                  label: 'Phone',
                  required: true,
                  initialCountry: 'PT',
                  onChanged: (_) {},
                ),
              );

  Widget _multiSelectInputSection() => _Section(
                title: 'AppMultiSelectInput',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppMultiSelectInput<String>(
                      label: 'Tags',
                      items: const ['a', 'b', 'c', 'd', 'e'],
                      idOf: (item) => item,
                      labelOf: (item) => 'Tag \${item.toUpperCase()}',
                      selectedIds: _selectedTags,
                      required: true,
                      maxSelected: 3,
                      onChanged: (ids) => setState(() => _selectedTags = ids),
                    ),
                    const SizedBox(height: AppDesign.space12),
                    AppMultiSelectInput<String>(
                      label: 'Same field, counted',
                      items: const ['a', 'b', 'c', 'd', 'e'],
                      idOf: (item) => item,
                      labelOf: (item) => 'Tag \${item.toUpperCase()}',
                      selectedIds: _selectedTags,
                      display: AppMultiSelectDisplay.count,
                      variant: AppVariant.secondary,
                      onChanged: (ids) => setState(() => _selectedTags = ids),
                    ),
                  ],
                ),
              );

  Widget _dateRangeInputSection() => _Section(
                title: 'AppDateRangeInput',
                child: AppDateRangeInput(
                  label: 'Period',
                  hint: 'Pick a range',
                  maxDays: 31,
                  initialValue: _period,
                  onChanged: (range) => setState(() => _period = range),
                  onCleared: () => setState(() => _period = null),
                ),
              );

  Widget _calendarSection(BuildContext context) => _Section(
                title: 'AppCalendar',
                child: AppCalendar(
                  selected: _calendarDay,
                  canChangeFormat: true,
                  events: {
                    DateTime.now(): 1,
                    DateTime.now().add(const Duration(days: 2)): 3,
                    DateTime.now().subtract(const Duration(days: 3)): 2,
                    DateTime.now().add(const Duration(days: 9)): 6,
                  },
                  eventColors: {
                    DateTime.now().add(const Duration(days: 5)): [
                      context.colorScheme.tertiary,
                      context.colorScheme.error,
                    ],
                  },
                  onSelected: (day) => setState(() => _calendarDay = day),
                ),
              );

  Widget _countryPickerSection() => _Section(
                title: 'AppCountryPicker',
                child: AppCountryPicker(
                  selectedIso: _countryIso,
                  required: true,
                  onChanged: (country) =>
                      setState(() => _countryIso = country.iso),
                  onCleared: () => setState(() => _countryIso = null),
                ),
              );

  Widget _tableSection() => _Section(
                title: 'AppTable',
                child: AppTable(
                  striped: true,
                  showRowDividers: false,
                  columns: const [
                    AppTableColumn(label: 'Item', flex: 2),
                    AppTableColumn.numeric(label: 'Qty', width: 48),
                    AppTableColumn.numeric(label: 'Total'),
                  ],
                  rows: [
                    AppTableRow(cells: const ['Coffee', '2', '7.00'],
                        onTap: () {}),
                    AppTableRow(cells: const ['Pastry', '1', '2.40'],
                        onTap: () {}),
                    AppTableRow(
                      cells: const ['Juice', '3', '9.60'],
                      selected: true,
                      onTap: () {},
                    ),
                  ],
                  footer: const AppTableRow(cells: ['Total', '6', '19.00']),
                ),
              );

  Widget _dragSection() => _Section(
                title: 'AppDragSection (hold an item to move it)',
                child: AppDragSection(
                  items: [
                    for (final card in _dragCards)
                      AppDragItem(
                        id: card,
                        child: AppCard(
                          child: ListTile(
                            leading: const Icon(Icons.drag_indicator),
                            title: Text(card),
                          ),
                        ),
                      ),
                    const AppDragItem(
                      id: '_add',
                      draggable: false,
                      child: AppCard(
                        child: ListTile(
                          leading: Icon(Icons.add),
                          title: Text('Add a card (pinned)'),
                        ),
                      ),
                    ),
                  ],
                  onReorder: (from, to) => setState(
                    () => _dragCards =
                        AppDragSection.reorder(_dragCards, from, to),
                  ),
                ),
              );

  Widget _audioPlayerSection() => const _Section(
                title: 'AppAudioPlayer',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // A public-domain sample: point it at your own audio.
                    AppAudioPlayer(
                      source: AppAudioSource.url(
                        'https://file-examples.com/storage/fe0b4b1a2f/file_example_MP3_700KB.mp3',
                      ),
                      title: 'Episode 12',
                      subtitle: 'The one about Flutter',
                      showSpeed: true,
                      showRemaining: true,
                    ),
                    SizedBox(height: AppDesign.space12),
                    AppAudioPlayer(
                      source: AppAudioSource.url(
                        'https://file-examples.com/storage/fe0b4b1a2f/file_example_MP3_700KB.mp3',
                      ),
                      style: AppAudioPlayerStyle.compact,
                      showSkip: false,
                      showRemaining: true,
                      padding: EdgeInsets.zero,
                    ),
                  ],
                ),
              );

  Widget _ratingSection() => _Section(
                title: 'AppRating',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppRating(
                      label: 'How did we do?',
                      value: _rating,
                      required: true,
                      allowHalf: true,
                      allowClear: true,
                      showValueLabel: true,
                      onChanged: (value) => setState(() => _rating = value),
                    ),
                    const SizedBox(height: AppDesign.space12),
                    AppRating(
                      value: _rating,
                      allowHalf: true,
                      starSize: AppDesign.iconSmall,
                      variant: AppVariant.tertiary,
                    ),
                  ],
                ),
              );

  Widget _filePickerFieldSection() => _Section(
                title: 'AppFilePickerField',
                child: AppFilePickerField(
                  label: 'Attachments',
                  files: _attachments,
                  maxFiles: 3,
                  onPick: () async => const [
                    AppPickedFile(name: 'invoice.pdf', sizeBytes: 184320),
                  ],
                  onChanged: (files) => setState(() => _attachments = files),
                ),
              );

  Widget _fabSection() => _Section(
                title: 'AppFab',
                child: Wrap(
                  spacing: AppDesign.space16,
                  runSpacing: AppDesign.space16,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    // Two FABs on one screen need distinct hero tags.
                    AppFab(
                      icon: Icons.add,
                      heroTag: 'preview-fab',
                      tooltip: 'Add',
                      onPressed: () {},
                    ),
                    AppFab(
                      icon: Icons.edit_outlined,
                      label: 'New order',
                      heroTag: 'preview-fab-extended',
                      onPressed: () {},
                    ),
                    AppFab(
                      icon: Icons.delete_outline,
                      variant: AppVariant.danger,
                      type: AppButtonType.outlined,
                      mini: true,
                      heroTag: 'preview-fab-danger',
                      tooltip: 'Delete',
                      onPressed: () {},
                    ),
                    AppFab(
                      icon: Icons.cloud_upload_outlined,
                      label: 'Uploading',
                      isLoading: true,
                      heroTag: 'preview-fab-loading',
                      onPressed: () {},
                    ),
                  ],
                ),
              );

  Widget _tabsSection() => _Section(
                title: 'AppTabs',
                child: SizedBox(
                  height: 180,
                  child: AppTabs(
                    tabs: const [
                      AppTab(label: 'Open', icon: Icons.inbox_outlined),
                      AppTab(label: 'Closed', icon: Icons.check_circle_outline),
                    ],
                    style: AppTabsStyle.pill,
                    children: [
                      for (final label in ['Open orders', 'Closed orders'])
                        Center(child: Text(label)),
                    ],
                  ),
                ),
              );

  Widget _timelineSection() => const _Section(
                title: 'AppTimeline',
                child: AppTimeline(
                  entries: [
                    AppTimelineEntry(
                      title: 'Ordered',
                      subtitle: '2 items',
                      timestamp: 'Mon 09:12',
                      icon: Icons.check,
                    ),
                    AppTimelineEntry(title: 'Shipped', timestamp: 'Tue 11:40'),
                    AppTimelineEntry(
                      title: 'Out for delivery',
                      status: AppTimelineStatus.current,
                    ),
                    AppTimelineEntry(
                      title: 'Delivered',
                      status: AppTimelineStatus.pending,
                    ),
                  ],
                ),
              );

  Widget _carouselSection(BuildContext context) => _Section(
                title: 'AppCarousel',
                child: AppCarousel(
                  aspectRatio: 16 / 9,
                  autoPlay: const Duration(seconds: 4),
                  indicatorInside: true,
                  children: [
                    for (final (index, color) in [
                      context.colorScheme.primary,
                      context.colorScheme.secondary,
                      context.colorScheme.tertiary,
                    ].indexed)
                      Container(
                        color: color.withValues(alpha: 0.35),
                        alignment: Alignment.center,
                        child: Text('Page \${index + 1}'),
                      ),
                  ],
                ),
              );

  Widget _sideNavigationSection() => _Section(
                title: 'AppNavRail / AppDrawer',
                child: SizedBox(
                  height: 300,
                  child: Row(
                    children: [
                      AppNavRail(
                        destinations: _navDestinations,
                        index: _railIndex,
                        onDestinationSelected: (index) =>
                            setState(() => _railIndex = index),
                      ),
                      const VerticalDivider(width: 1),
                      Expanded(
                        child: AppDrawer(
                          destinations: _navDestinations,
                          selectedIndex: _railIndex,
                          onDestinationSelected: (index) =>
                              setState(() => _railIndex = index),
                          header: const AppDrawerHeader(
                            title: 'Acme',
                            subtitle: 'Signed in',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
$asyncSection}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppDesign.space24),
        Text(
          title,
          style: context.textTheme
              .labelLarge
              ?.copyWith(color: context.colorScheme.primary),
        ),
        const SizedBox(height: AppDesign.space4),
        Divider(height: 1, color: context.colorScheme.outlineVariant),
        const SizedBox(height: AppDesign.space16),
        child,
      ],
    );
  }
}

class _ColorChip extends StatelessWidget {
  const _ColorChip({required this.label, required this.color, required this.onColor});
  final String label;
  final Color color;
  final Color onColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 100,
      height: 56,
      decoration: BoxDecoration(
        color: color,
        borderRadius: AppDesign.borderRadius8,
      ),
      alignment: Alignment.center,
      padding: AppDesign.padding4,
      child: Text(
        label,
        style: context.textTheme.labelSmall?.copyWith(color: onColor),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _SpacingRow extends StatelessWidget {
  const _SpacingRow({required this.label, required this.value});
  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDesign.space8),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(label, style: context.textTheme.labelSmall),
          ),
          Container(
            width: value,
            height: 16,
            decoration: BoxDecoration(
              color: context.colorScheme.primary,
              borderRadius: AppDesign.borderRadius4,
            ),
          ),
          const SizedBox(width: AppDesign.space8),
          Text('\${value.toInt()}pt', style: context.textTheme.labelSmall),
        ],
      ),
    );
  }
}

class _RadiusChip extends StatelessWidget {
  const _RadiusChip({required this.label, required this.radius});
  final String label;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: context.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(radius.clamp(0, 28)),
          ),
        ),
        const SizedBox(height: AppDesign.space4),
        Text(label, style: context.textTheme.labelSmall),
      ],
    );
  }
}
''');
}
