import '../../utils/dart_source.dart';

/// Generates project configuration file templates.
class ConfigTemplates {
  ConfigTemplates._();

  /// Returns the generated appRoutes template.
  static String appRoutes() => r'''
abstract final class AppRoutes {
  static const home = '/';
  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';

  /// Where the router holds a signed-in user whose email is not verified.
  static const verifyEmail = '/verify-email';

  /// Routes reachable without a session. Everything else redirects to [login].
  static const publicRoutes = {login, register, forgotPassword};

  // `moarch create feature` adds each feature's path above the next line —
  // keep it.
  // moarch:routes

  // Dynamic routes: the pattern GoRouter matches, and an `Of` helper that
  // builds the location. Rename these to your own.
  static const featureDetail = '/detail/:id';

  static String featureDetailOf(String id) => '/detail/$id';
}
''';

  /// Returns the generated appEnv template.
  static String appEnv() => r'''
import 'package:envied/envied.dart';

// Needs BASE_URL in .env, then generate app_env.g.dart with:
//   fvm dart run build_runner build --delete-conflicting-outputs

part 'app_env.g.dart';

@Envied(path: '.env', obfuscate: true)
abstract final class AppEnv {
  @EnviedField(varName: 'BASE_URL', obfuscate: true)
  static final String baseUrl = _AppEnv.baseUrl;

  // Copy this pattern for additional environment values.
  // @EnviedField(varName: 'SOME_KEY', obfuscate: true)
  // static const String someKey = _AppEnv.someKey;
}
''';

  /// Returns the generated appTheme template.
  ///
  /// [withDark] adds the `dark` getter, built from the `*Dark` half of
  /// `AppConstants`. Without it the file holds the one brand theme the app
  /// ships — `moarch create theme --dark` adds the other later.
  ///
  /// [withStatusColors] registers `AppStatusColors` on each theme. It is read
  /// off disk (`app_status_colors.dart` exists) rather than always on, so a
  /// project scaffolded before the extension refreshes this file into one that
  /// still compiles.
  static String appTheme({
    bool withDark = false,
    bool withStatusColors = false,
  }) {
    final darkGetter = withDark
        ? withStatusColors
              ? _darkThemeGetter.replaceFirst(
                  '    brightness: Brightness.dark,',
                  '    brightness: Brightness.dark,\n'
                      '    extensions: const [AppStatusColors.dark],',
                )
              : _darkThemeGetter
        : '';
    final statusImport = withStatusColors
        ? "\nimport 'app_status_colors.dart';"
        : '';
    final lightExtensions = withStatusColors
        ? '\n    extensions: const [AppStatusColors.light],'
        : '';

    return '''
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';$statusImport

abstract final class AppTheme {
  static const String? _fontFamily = AppConstants.fontFamily;

  // Colors left null so each style inherits the on-surface color.
  static const TextTheme _textTheme = TextTheme(
    displayLarge: TextStyle(
      fontFamily: _fontFamily,
      fontSize: 57,
      height: 1.12,
      fontWeight: FontWeight.w400,
      letterSpacing: -0.25,
    ),
    displayMedium: TextStyle(
      fontFamily: _fontFamily,
      fontSize: 45,
      height: 1.16,
      fontWeight: FontWeight.w400,
    ),
    displaySmall: TextStyle(
      fontFamily: _fontFamily,
      fontSize: 36,
      height: 1.22,
      fontWeight: FontWeight.w400,
    ),
    headlineLarge: TextStyle(
      fontFamily: _fontFamily,
      fontSize: AppConstants.fontSize28 + 4,
      height: 1.25,
      fontWeight: FontWeight.w600,
    ),
    headlineMedium: TextStyle(
      fontFamily: _fontFamily,
      fontSize: AppConstants.fontSize28,
      height: 1.29,
      fontWeight: FontWeight.w600,
    ),
    headlineSmall: TextStyle(
      fontFamily: _fontFamily,
      fontSize: 24,
      height: 1.33,
      fontWeight: FontWeight.w600,
    ),
    titleLarge: TextStyle(
      fontFamily: _fontFamily,
      fontSize: AppConstants.fontSize22,
      height: 1.27,
      fontWeight: FontWeight.w600,
    ),
    titleMedium: TextStyle(
      fontFamily: _fontFamily,
      fontSize: AppConstants.fontSize16,
      height: 1.50,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.15,
    ),
    titleSmall: TextStyle(
      fontFamily: _fontFamily,
      fontSize: AppConstants.fontSize14,
      height: 1.43,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
    ),
    bodyLarge: TextStyle(
      fontFamily: _fontFamily,
      fontSize: AppConstants.fontSize16,
      height: 1.50,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.5,
    ),
    bodyMedium: TextStyle(
      fontFamily: _fontFamily,
      fontSize: AppConstants.fontSize14,
      height: 1.43,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.25,
    ),
    bodySmall: TextStyle(
      fontFamily: _fontFamily,
      fontSize: AppConstants.fontSize12,
      height: 1.33,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.4,
    ),
    labelLarge: TextStyle(
      fontFamily: _fontFamily,
      fontSize: AppConstants.fontSize14,
      height: 1.43,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
    ),
    labelMedium: TextStyle(
      fontFamily: _fontFamily,
      fontSize: AppConstants.fontSize12,
      height: 1.33,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.5,
    ),
    labelSmall: TextStyle(
      fontFamily: _fontFamily,
      fontSize: AppConstants.fontSize11,
      height: 1.45,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.5,
    ),
  );

  static final ButtonStyle _buttonStyle = ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(
      Size(AppConstants.touchTarget, AppConstants.touchTarget),
    ),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: AppConstants.space16),
    ),
    shape: WidgetStatePropertyAll(
      RoundedRectangleBorder(borderRadius: AppConstants.borderRadius12),
    ),
  );

  static final ButtonStyle _textButtonStyle = ButtonStyle(
    shape: WidgetStatePropertyAll(
      RoundedRectangleBorder(borderRadius: AppConstants.borderRadius8),
    ),
  );

  static ThemeData get light => ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,$lightExtensions
    textTheme: _textTheme,
    fontFamily: AppConstants.fontFamily,
    colorScheme: ColorScheme.light(
      primary: AppConstants.primary,
      onPrimary: AppConstants.onPrimary,

      secondary: AppConstants.secondary,
      onSecondary: AppConstants.onSecondary,

      tertiary: AppConstants.tertiary,
      onTertiary: AppConstants.onTertiary,

      surface: AppConstants.surface,
      onSurface: AppConstants.onSurface,
      // Secondary text, hints, captions — the kit's quieter tone.
      onSurfaceVariant: AppConstants.onSurfaceMuted,
      surfaceContainer: AppConstants.surfaceContainerLow,
      surfaceContainerLow: AppConstants.surfaceContainerLow,
      surfaceContainerLowest: AppConstants.surfaceContainerLowest,
      surfaceContainerHigh: AppConstants.surfaceContainerHighest,
      surfaceContainerHighest: AppConstants.surfaceContainerHighest,
      error: AppConstants.error,
      onError: AppConstants.surface,

      // Edges a control is recognised by (an outlined input, an unchecked
      // box) need 3:1; the decorative variant (dividers) does not.
      outline: AppConstants.outline.withValues(alpha: 0.5),
      outlineVariant: AppConstants.outline.withValues(alpha: 0.3),
    ),

    scaffoldBackgroundColor: AppConstants.surface,

    // Material's 24: what a bare Icon gets — list rows, badges, the calendar
    // chevrons. Controls that want smaller set their own size.
    iconTheme: const IconThemeData(
      color: AppConstants.outline,
      size: AppConstants.iconMedium,
    ),

    searchBarTheme: SearchBarThemeData(
      elevation: const WidgetStatePropertyAll(0),
      backgroundColor: const WidgetStatePropertyAll(
        AppConstants.surfaceContainerLowest,
      ),
      surfaceTintColor: const WidgetStatePropertyAll(
        AppConstants.surfaceContainerLowest,
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: AppConstants.borderRadius12),
      ),
      side: const WidgetStatePropertyAll(BorderSide.none),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(
          horizontal: AppConstants.space12,
          vertical: (AppConstants.touchTarget - AppConstants.fontSize16) / 2,
        ),
      ),
      textStyle: WidgetStatePropertyAll(
        _textTheme.bodyLarge?.copyWith(color: AppConstants.onSurface),
      ),
      hintStyle: WidgetStatePropertyAll(
        _textTheme.bodyLarge?.copyWith(color: AppConstants.onSurfaceMuted),
      ),
    ),

    // Surface tiers, the same in both themes: the scaffold and the app bar are
    // the 60% (`surface`); cards, dialogs and inputs are the 30% — the
    // lightest container in light, one step above the scaffold in dark,
    // which is how a dark theme shows elevation.
    //
    // AppAppBar passes no color of its own, so this is the bar the app wears.
    appBarTheme: const AppBarTheme(
      backgroundColor: AppConstants.surface,
      foregroundColor: AppConstants.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),

    // AppCard reads this.
    cardTheme: CardThemeData(
      color: AppConstants.surfaceContainerLow,
      shadowColor: Colors.black,
      shape: RoundedRectangleBorder(borderRadius: AppConstants.borderRadius16),
    ),
    // AppBottomNav reads both. The indicator is a tint so the icon stays readable.
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppConstants.surface,
      indicatorColor: AppConstants.primary.withValues(alpha: 0.12),
    ),

    tabBarTheme: TabBarThemeData(
      indicatorColor: AppConstants.primary,
      tabAlignment: TabAlignment.fill,
      indicatorSize: TabBarIndicatorSize.tab,
      indicatorAnimation: TabIndicatorAnimation.elastic,
      labelColor: AppConstants.onSurface,
      labelStyle: _textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold),
      unselectedLabelColor: AppConstants.onSurfaceMuted,
      unselectedLabelStyle: _textTheme.labelLarge,
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      // The highest layer, so a field at rest stands off the scaffold without
      // a border: lowest is often the surface color itself.
      fillColor: AppConstants.surfaceContainerHighest,
      border: OutlineInputBorder(
        borderRadius: AppConstants.borderRadius12,
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppConstants.borderRadius12,
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppConstants.borderRadius12,
        borderSide: const BorderSide(color: AppConstants.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: AppConstants.borderRadius12,
        borderSide: const BorderSide(color: AppConstants.error, width: 1.5),
      ),
      // Icons inside a field are structure, not a call to action.
      prefixIconColor: AppConstants.onSurfaceMuted,
      suffixIconColor: AppConstants.onSurfaceMuted,
      contentPadding: const EdgeInsets.symmetric(
        vertical: (AppConstants.touchTarget - AppConstants.fontSize16) / 2,
        horizontal: AppConstants.space12,
      ),

      hintStyle: _textTheme.bodyLarge?.copyWith(
        color: AppConstants.onSurfaceMuted,
      ),
    ),

    datePickerTheme: DatePickerThemeData(
      backgroundColor: AppConstants.surface,
      headerBackgroundColor: AppConstants.primary,
      headerForegroundColor: AppConstants.onPrimary,
      rangePickerBackgroundColor: AppConstants.surface,
      rangePickerHeaderBackgroundColor: AppConstants.primary,
      rangePickerHeaderForegroundColor: AppConstants.onPrimary,
      shape: RoundedRectangleBorder(borderRadius: AppConstants.borderRadius12),
    ),

    timePickerTheme: TimePickerThemeData(
      backgroundColor: AppConstants.surface,
      shape: RoundedRectangleBorder(borderRadius: AppConstants.borderRadius12),
      dialBackgroundColor: AppConstants.surfaceContainerLowest,
      dialHandColor: AppConstants.primary,
      hourMinuteColor: WidgetStateColor.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppConstants.primary; // Color when selected
        }
        return AppConstants.surfaceContainerHighest;
      }),
    ),

    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith<Color>((
        Set<WidgetState> states,
      ) {
        if (!states.contains(WidgetState.selected)) return Colors.transparent;
        return states.contains(WidgetState.disabled)
            ? AppConstants.onSurface.withValues(alpha: 0.38)
            : AppConstants.primary;
      }),
      checkColor: const WidgetStatePropertyAll(AppConstants.onPrimary),
      shape: RoundedRectangleBorder(borderRadius: AppConstants.borderRadius4),
      // Unchecked is a neutral edge; only the checked box carries the accent.
      // Null when checked, which is what a plain BorderSide does on its own.
      side: WidgetStateBorderSide.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? null
            : BorderSide(
                color: s.contains(WidgetState.disabled)
                    ? AppConstants.onSurface.withValues(alpha: 0.38)
                    : AppConstants.outline,
                width: 1.5,
              ),
      ),
    ),

    textSelectionTheme: TextSelectionThemeData(
      cursorColor: AppConstants.primary,
      selectionColor: AppConstants.primary.withValues(alpha: 0.25),
      selectionHandleColor: AppConstants.primary,
    ),

    dividerTheme: DividerThemeData(
      color: AppConstants.outline.withValues(alpha: 0.3),
    ),

    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppConstants.primary,
      foregroundColor: AppConstants.onPrimary,
    ),

    // Stock buttons wear AppButton's shape, so a FilledButton in app code (or
    // in EmptyView / ErrorView) sits beside an AppButton as one family.
    filledButtonTheme: FilledButtonThemeData(style: _buttonStyle),
    elevatedButtonTheme: ElevatedButtonThemeData(style: _buttonStyle),
    outlinedButtonTheme: OutlinedButtonThemeData(style: _buttonStyle),
    textButtonTheme: TextButtonThemeData(style: _textButtonStyle),

    dialogTheme: DialogThemeData(
      backgroundColor: AppConstants.surfaceContainerLowest,
      shape: RoundedRectangleBorder(borderRadius: AppConstants.borderRadius12),
    ),

    // AppChoiceChip and the multi-select's chips read this.
    chipTheme: ChipThemeData(
      backgroundColor: AppConstants.surfaceContainerLow,
      selectedColor: AppConstants.primary.withValues(alpha: 0.25),
      // Set, or a picked chip's label falls back to onSecondary — the surface
      // color, unreadable on that tint. It replaces the chip's whole default
      // style, so it starts from labelLarge.
      labelStyle: _textTheme.labelLarge?.copyWith(
        color: WidgetStateColor.resolveWith(
          (s) => s.contains(WidgetState.disabled)
              ? AppConstants.onSurface.withValues(alpha: 0.38)
              : AppConstants.onSurface,
        ),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: AppConstants.borderRadiusFull,
      ),
      side: BorderSide.none,
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.space12,
        vertical: AppConstants.space8,
      ),
    ),

    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppConstants.surface
            : s.contains(WidgetState.disabled)
            ? AppConstants.onSurface.withValues(alpha: 0.38)
            : AppConstants.outline,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled)
            ? AppConstants.onSurface.withValues(alpha: 0.12)
            : s.contains(WidgetState.selected)
            ? AppConstants.primary
            : AppConstants.surfaceContainerHighest,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),

    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppConstants.primary
            : AppConstants.outline,
      ),
    ),

    sliderTheme: SliderThemeData(
      activeTrackColor: AppConstants.primary,
      inactiveTrackColor: AppConstants.primary.withValues(alpha: 0.15),
      thumbColor: AppConstants.primary,
      overlayColor: AppConstants.primary.withValues(alpha: 0.12),
      trackHeight: 4,
    ),

    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: AppConstants.primary,
      linearTrackColor: AppConstants.primary.withValues(alpha: 0.15),
      linearMinHeight: 6,
    ),

    // AppListTile reads this too, so both kinds of row share the inset.
    listTileTheme: const ListTileThemeData(
      iconColor: AppConstants.onSurface,
      contentPadding: EdgeInsets.symmetric(
        horizontal: AppConstants.space12,
        vertical: AppConstants.space12,
      ),
    ),

    badgeTheme: const BadgeThemeData(
      backgroundColor: AppConstants.error,
      textColor: AppConstants.surface,
    ),

    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        side: const WidgetStatePropertyAll(BorderSide.none),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppConstants.primary
              : AppConstants.surfaceContainerHighest,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppConstants.onPrimary
              : AppConstants.onSurface,
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: AppConstants.borderRadius8),
        ),
      ),
    ),

    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppConstants.surfaceContainerHighest,
      contentTextStyle: _textTheme.bodyMedium?.copyWith(
        color: AppConstants.onSurface,
      ),
      shape: RoundedRectangleBorder(borderRadius: AppConstants.borderRadius12),
      insetPadding: AppConstants.padding16,
      elevation: 0,
    ),

    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
  );
$darkGetter}
''';
  }

  /// Returns `config/theme/app_status_colors.dart` — success / warning / info
  /// as a `ThemeExtension`, so they follow the theme the way `colorScheme`
  /// does instead of every widget branching on brightness.
  ///
  /// [withDark] adds the `dark` instance, built from the `*Dark` half of
  /// `AppConstants`; it travels with `AppTheme.dark` for the same reason.
  static String appStatusColors({bool withDark = false}) {
    final dark = withDark
        ? '''

  /// The set `AppTheme.dark` registers.
  static const dark = AppStatusColors(
    success: AppConstants.successDark,
    warning: AppConstants.warningDark,
    info: AppConstants.infoDark,
  );'''
        : '';

    return DartSource.format('''
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';

/// The status colors — success, warning, info — as part of the theme.
///
/// `colorScheme` already carries `error`; these are the three Material has no
/// slot for. Registered on each `ThemeData` in `app_theme.dart`, so a widget
/// reads `context.statusColors.success` and gets the right value for the
/// current brightness without asking which one it is:
///
/// ```dart
/// final color = context.statusColors.warning;
/// ```
///
/// The values themselves live in `AppConstants` with the rest of the palette —
/// change them there.
@immutable
class AppStatusColors extends ThemeExtension<AppStatusColors> {
  const AppStatusColors({
    required this.success,
    required this.warning,
    required this.info,
  });

  /// The light set, and the fallback under a theme that registers none.
  static const light = AppStatusColors(
    success: AppConstants.success,
    warning: AppConstants.warning,
    info: AppConstants.info,
  );$dark

  final Color success;
  final Color warning;
  final Color info;

  /// [theme]'s status colors, or [light] when it registers none.
  static AppStatusColors of(ThemeData theme) =>
      theme.extension<AppStatusColors>() ?? light;

  @override
  AppStatusColors copyWith({Color? success, Color? warning, Color? info}) =>
      AppStatusColors(
        success: success ?? this.success,
        warning: warning ?? this.warning,
        info: info ?? this.info,
      );

  /// Lets the status colors crossfade with the theme.
  @override
  AppStatusColors lerp(AppStatusColors? other, double t) {
    if (other is! AppStatusColors) return this;
    return AppStatusColors(
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      info: Color.lerp(info, other.info, t)!,
    );
  }
}

extension StatusColorsX on BuildContext {
  /// The current theme's [AppStatusColors] — see [AppStatusColors.of].
  AppStatusColors get statusColors => AppStatusColors.of(Theme.of(this));
}
''');
  }

  /// The `dark` counterpart of the `light` getter in [appTheme], appended to it
  /// when the project took the dark palette.
  ///
  /// It reads the `*Dark` half of `AppConstants`, so the two travel together:
  /// neither compiles without the other.
  static const String _darkThemeGetter = r'''

  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    textTheme: _textTheme,
    fontFamily: AppConstants.fontFamily,
    colorScheme: ColorScheme.dark(
      primary: AppConstants.primaryDark,
      onPrimary: AppConstants.onPrimaryDark,

      secondary: AppConstants.secondaryDark,
      onSecondary: AppConstants.onSecondaryDark,

      tertiary: AppConstants.tertiaryDark,
      onTertiary: AppConstants.onTertiaryDark,

      surface: AppConstants.surfaceDark,
      onSurface: AppConstants.onSurfaceDark,
      // Secondary text, hints, captions — the kit's quieter tone.
      onSurfaceVariant: AppConstants.onSurfaceMutedDark,
      surfaceContainer: AppConstants.surfaceContainerLowDark,
      surfaceContainerLow: AppConstants.surfaceContainerLowDark,
      surfaceContainerLowest: AppConstants.surfaceContainerLowestDark,
      surfaceContainerHigh: AppConstants.surfaceContainerHighestDark,
      surfaceContainerHighest: AppConstants.surfaceContainerHighestDark,
      error: AppConstants.errorDark,
      onError: AppConstants.surfaceDark,

      // Edges a control is recognised by (an outlined input, an unchecked
      // box) need 3:1; the decorative variant (dividers) does not.
      outline: AppConstants.outlineDark.withValues(alpha: 0.5),
      outlineVariant: AppConstants.outlineDark.withValues(alpha: 0.3),
    ),

    scaffoldBackgroundColor: AppConstants.surfaceDark,

    // Material's 24: what a bare Icon gets — list rows, badges, the calendar
    // chevrons. Controls that want smaller set their own size.
    iconTheme: const IconThemeData(
      color: AppConstants.outlineDark,
      size: AppConstants.iconMedium,
    ),

    searchBarTheme: SearchBarThemeData(
      elevation: const WidgetStatePropertyAll(0),
      backgroundColor: const WidgetStatePropertyAll(
        AppConstants.surfaceContainerLowestDark,
      ),
      surfaceTintColor: const WidgetStatePropertyAll(
        AppConstants.surfaceContainerLowestDark,
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: AppConstants.borderRadius12),
      ),
      side: const WidgetStatePropertyAll(BorderSide.none),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(
          horizontal: AppConstants.space12,
          vertical: (AppConstants.touchTarget - AppConstants.fontSize16) / 2,
        ),
      ),
      textStyle: WidgetStatePropertyAll(
        _textTheme.bodyLarge?.copyWith(color: AppConstants.onSurfaceDark),
      ),
      hintStyle: WidgetStatePropertyAll(
        _textTheme.bodyLarge?.copyWith(color: AppConstants.onSurfaceMutedDark),
      ),
    ),

    appBarTheme: const AppBarTheme(
      backgroundColor: AppConstants.surfaceDark,
      foregroundColor: AppConstants.onSurfaceDark,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),

    // AppCard reads this.
    cardTheme: CardThemeData(
      color: AppConstants.surfaceContainerLowDark,
      shadowColor: Colors.black,
      shape: RoundedRectangleBorder(borderRadius: AppConstants.borderRadius16),
    ),
    // AppBottomNav reads both. The indicator is a tint so the icon stays readable.
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppConstants.surfaceDark,
      indicatorColor: AppConstants.primaryDark.withValues(alpha: 0.12),
    ),

    tabBarTheme: TabBarThemeData(
      indicatorColor: AppConstants.primaryDark,
      tabAlignment: TabAlignment.fill,
      indicatorSize: TabBarIndicatorSize.tab,
      indicatorAnimation: TabIndicatorAnimation.elastic,
      labelColor: AppConstants.onSurfaceDark,
      labelStyle: _textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold),
      unselectedLabelColor: AppConstants.onSurfaceMutedDark,
      unselectedLabelStyle: _textTheme.labelLarge,
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      // The highest layer, so a field at rest stands off the scaffold without
      // a border: lowest is often the surface color itself.
      fillColor: AppConstants.surfaceContainerHighestDark,
      border: OutlineInputBorder(
        borderRadius: AppConstants.borderRadius12,
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppConstants.borderRadius12,
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppConstants.borderRadius12,
        borderSide: const BorderSide(
          color: AppConstants.primaryDark,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: AppConstants.borderRadius12,
        borderSide: const BorderSide(color: AppConstants.errorDark, width: 1.5),
      ),
      // Icons inside a field are structure, not a call to action.
      prefixIconColor: AppConstants.onSurfaceMutedDark,
      suffixIconColor: AppConstants.onSurfaceMutedDark,
      contentPadding: const EdgeInsets.symmetric(
        vertical: (AppConstants.touchTarget - AppConstants.fontSize16) / 2,
        horizontal: AppConstants.space12,
      ),

      hintStyle: _textTheme.bodyLarge?.copyWith(
        color: AppConstants.onSurfaceMutedDark,
      ),
    ),

    datePickerTheme: DatePickerThemeData(
      backgroundColor: AppConstants.surfaceDark,
      headerBackgroundColor: AppConstants.primaryDark,
      headerForegroundColor: AppConstants.onPrimaryDark,
      rangePickerBackgroundColor: AppConstants.surfaceDark,
      rangePickerHeaderBackgroundColor: AppConstants.primaryDark,
      rangePickerHeaderForegroundColor: AppConstants.onPrimaryDark,
      shape: RoundedRectangleBorder(borderRadius: AppConstants.borderRadius12),
    ),

    timePickerTheme: TimePickerThemeData(
      backgroundColor: AppConstants.surfaceDark,
      shape: RoundedRectangleBorder(borderRadius: AppConstants.borderRadius12),
      dialBackgroundColor: AppConstants.surfaceContainerLowestDark,
      dialHandColor: AppConstants.primaryDark,
      hourMinuteColor: WidgetStateColor.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppConstants.primaryDark; // Color when selected
        }
        return AppConstants.surfaceContainerHighestDark;
      }),
    ),

    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith<Color>((
        Set<WidgetState> states,
      ) {
        if (!states.contains(WidgetState.selected)) return Colors.transparent;
        return states.contains(WidgetState.disabled)
            ? AppConstants.onSurfaceDark.withValues(alpha: 0.38)
            : AppConstants.primaryDark;
      }),
      checkColor: const WidgetStatePropertyAll(AppConstants.onPrimaryDark),
      shape: RoundedRectangleBorder(borderRadius: AppConstants.borderRadius4),
      // Unchecked is a neutral edge; only the checked box carries the accent.
      // Null when checked, which is what a plain BorderSide does on its own.
      side: WidgetStateBorderSide.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? null
            : BorderSide(
                color: s.contains(WidgetState.disabled)
                    ? AppConstants.onSurfaceDark.withValues(alpha: 0.38)
                    : AppConstants.outlineDark,
                width: 1.5,
              ),
      ),
    ),

    textSelectionTheme: TextSelectionThemeData(
      cursorColor: AppConstants.primaryDark,
      selectionColor: AppConstants.primaryDark.withValues(alpha: 0.25),
      selectionHandleColor: AppConstants.primaryDark,
    ),

    dividerTheme: DividerThemeData(
      color: AppConstants.outlineDark.withValues(alpha: 0.3),
    ),

    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppConstants.primaryDark,
      foregroundColor: AppConstants.onPrimaryDark,
    ),

    // Stock buttons wear AppButton's shape, so a FilledButton in app code (or
    // in EmptyView / ErrorView) sits beside an AppButton as one family.
    filledButtonTheme: FilledButtonThemeData(style: _buttonStyle),
    elevatedButtonTheme: ElevatedButtonThemeData(style: _buttonStyle),
    outlinedButtonTheme: OutlinedButtonThemeData(style: _buttonStyle),
    textButtonTheme: TextButtonThemeData(style: _textButtonStyle),

    dialogTheme: DialogThemeData(
      backgroundColor: AppConstants.surfaceContainerLowDark,
      shape: RoundedRectangleBorder(borderRadius: AppConstants.borderRadius12),
    ),

    // AppChoiceChip and the multi-select's chips read this.
    chipTheme: ChipThemeData(
      backgroundColor: AppConstants.surfaceContainerLowDark,
      selectedColor: AppConstants.primaryDark.withValues(alpha: 0.25),
      // Set, or a picked chip's label falls back to onSecondary — the surface
      // color, unreadable on that tint. It replaces the chip's whole default
      // style, so it starts from labelLarge.
      labelStyle: _textTheme.labelLarge?.copyWith(
        color: WidgetStateColor.resolveWith(
          (s) => s.contains(WidgetState.disabled)
              ? AppConstants.onSurfaceDark.withValues(alpha: 0.38)
              : AppConstants.onSurfaceDark,
        ),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: AppConstants.borderRadiusFull,
      ),
      side: BorderSide.none,
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.space12,
        vertical: AppConstants.space8,
      ),
    ),

    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppConstants.surfaceDark
            : s.contains(WidgetState.disabled)
            ? AppConstants.onSurfaceDark.withValues(alpha: 0.38)
            : AppConstants.outlineDark,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled)
            ? AppConstants.onSurfaceDark.withValues(alpha: 0.12)
            : s.contains(WidgetState.selected)
            ? AppConstants.primaryDark
            : AppConstants.surfaceContainerHighestDark,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),

    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppConstants.primaryDark
            : AppConstants.outlineDark,
      ),
    ),

    sliderTheme: SliderThemeData(
      activeTrackColor: AppConstants.primaryDark,
      inactiveTrackColor: AppConstants.primaryDark.withValues(alpha: 0.15),
      thumbColor: AppConstants.primaryDark,
      overlayColor: AppConstants.primaryDark.withValues(alpha: 0.12),
      trackHeight: 4,
    ),

    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: AppConstants.primaryDark,
      linearTrackColor: AppConstants.primaryDark.withValues(alpha: 0.15),
      linearMinHeight: 6,
    ),

    // AppListTile reads this too, so both kinds of row share the inset.
    listTileTheme: const ListTileThemeData(
      iconColor: AppConstants.onSurfaceDark,
      contentPadding: EdgeInsets.symmetric(
        horizontal: AppConstants.space12,
        vertical: AppConstants.space12,
      ),
    ),

    badgeTheme: const BadgeThemeData(
      backgroundColor: AppConstants.errorDark,
      textColor: AppConstants.surfaceDark,
    ),

    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        side: const WidgetStatePropertyAll(BorderSide.none),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppConstants.primaryDark
              : AppConstants.surfaceContainerHighestDark,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppConstants.onPrimaryDark
              : AppConstants.onSurfaceDark,
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: AppConstants.borderRadius8),
        ),
      ),
    ),

    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppConstants.surfaceContainerHighestDark,
      contentTextStyle: _textTheme.bodyMedium?.copyWith(
        color: AppConstants.onSurfaceDark,
      ),
      shape: RoundedRectangleBorder(borderRadius: AppConstants.borderRadius12),
      insetPadding: AppConstants.padding16,
      elevation: 0,
    ),

    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
  );
''';

  /// Returns the Firebase instance registrations note.
  ///
  /// The instances themselves are registered in the locator, in both stacks.
  /// This file keeps the name and the place the layout has always given
  /// them, so a reader looking for `FirebaseAuth` finds a signpost rather
  /// than nothing at all.
  static String firebaseProviders({bool hasAuth = false, bool hasDb = false}) {
    final instances = [
      if (hasAuth) 'FirebaseAuth',
      if (hasDb) 'FirebaseFirestore',
    ];

    return '''
// Firebase instances are registered in the service locator, not here.
//
// See `lib/config/di/injector.dart`:
//
${instances.map((i) => '//   getIt<$i>()').join('\n')}
//
// Nothing imports this file. Delete it if you have no use for the signpost.
''';
  }
}
