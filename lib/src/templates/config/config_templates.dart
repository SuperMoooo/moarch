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

  /// Routes reachable without a session.
  static const publicRoutes = {login, register, forgotPassword};

  // `moarch create feature` adds each feature's path above the next line — keep it.
  // moarch:routes

  // A pattern GoRouter matches, and an `Of` helper that builds the location.
  static const featureDetail = '/detail/:id';

  static String featureDetailOf(String id) => '/detail/$id';
}
''';

  /// Returns the generated appEnv template.
  static String appEnv() => r'''
import 'package:envied/envied.dart';

// Needs BASE_URL in .env, then: fvm dart run build_runner build --delete-conflicting-outputs

part 'app_env.g.dart';

@Envied(path: '.env', obfuscate: true)
abstract final class AppEnv {
  @EnviedField(varName: 'BASE_URL', obfuscate: true)
  static final String baseUrl = _AppEnv.baseUrl;
}
''';

  /// Returns the generated appTheme template.
  ///
  /// [withDark] adds the `dark` getter, built from the `*Dark` half of
  /// `AppDesign`. Without it the file holds the one brand theme the app
  /// ships — `moarch create theme --dark` adds the other later.
  static String appTheme({bool withDark = false}) {
    final darkGetter = withDark ? _darkThemeGetter : '';

    // A dark dialog has to be lighter than the page it covers.
    final dialogBackground = withDark
        ? '''colors.brightness == Brightness.dark
          ? colors.surfaceContainerLow
          : colors.surfaceContainerLowest'''
        : 'colors.surfaceContainerLowest';

    return '''
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_design.dart';
import 'app_shadows.dart';
import 'app_status_colors.dart';

abstract final class AppTheme {
  static const TextTheme _textTheme = TextTheme(
    displayLarge: TextStyle(
      fontFamily: AppDesign.displayFont,
      fontSize: 57,
      height: 1.12,
      fontWeight: FontWeight.w400,
      letterSpacing: -0.25,
    ),
    displayMedium: TextStyle(
      fontFamily: AppDesign.displayFont,
      fontSize: 45,
      height: 1.16,
      fontWeight: FontWeight.w400,
    ),
    displaySmall: TextStyle(
      fontFamily: AppDesign.displayFont,
      fontSize: 36,
      height: 1.22,
      fontWeight: FontWeight.w400,
    ),
    headlineLarge: TextStyle(
      fontFamily: AppDesign.displayFont,
      fontSize: AppDesign.fontSize28 + 4,
      height: 1.25,
      fontWeight: FontWeight.w600,
    ),
    headlineMedium: TextStyle(
      fontFamily: AppDesign.displayFont,
      fontSize: AppDesign.fontSize28,
      height: 1.29,
      fontWeight: FontWeight.w600,
    ),
    headlineSmall: TextStyle(
      fontFamily: AppDesign.displayFont,
      fontSize: 24,
      height: 1.33,
      fontWeight: FontWeight.w600,
    ),
    titleLarge: TextStyle(
      fontFamily: AppDesign.displayFont,
      fontSize: AppDesign.fontSize22,
      height: 1.27,
      fontWeight: FontWeight.w600,
    ),
    titleMedium: TextStyle(
      fontFamily: AppDesign.bodyFont,
      fontSize: AppDesign.fontSize16,
      height: 1.50,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.15,
    ),
    titleSmall: TextStyle(
      fontFamily: AppDesign.bodyFont,
      fontSize: AppDesign.fontSize14,
      height: 1.43,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
    ),
    bodyLarge: TextStyle(
      fontFamily: AppDesign.bodyFont,
      fontSize: AppDesign.fontSize16,
      height: 1.50,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.5,
    ),
    bodyMedium: TextStyle(
      fontFamily: AppDesign.bodyFont,
      fontSize: AppDesign.fontSize14,
      height: 1.43,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.25,
    ),
    bodySmall: TextStyle(
      fontFamily: AppDesign.bodyFont,
      fontSize: AppDesign.fontSize12,
      height: 1.33,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.4,
    ),
    labelLarge: TextStyle(
      fontFamily: AppDesign.bodyFont,
      fontSize: AppDesign.fontSize14,
      height: 1.43,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
    ),
    labelMedium: TextStyle(
      fontFamily: AppDesign.bodyFont,
      fontSize: AppDesign.fontSize12,
      height: 1.33,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.5,
    ),
    labelSmall: TextStyle(
      fontFamily: AppDesign.bodyFont,
      fontSize: AppDesign.fontSize11,
      height: 1.45,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.5,
    ),
  );

  static final ButtonStyle _buttonStyle = ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(
      Size(AppDesign.touchTarget, AppDesign.touchTarget),
    ),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: AppDesign.space16),
    ),
    shape: WidgetStatePropertyAll(
      RoundedRectangleBorder(borderRadius: AppDesign.borderRadius12),
    ),
  );

  static final ButtonStyle _textButtonStyle = ButtonStyle(
    shape: WidgetStatePropertyAll(
      RoundedRectangleBorder(borderRadius: AppDesign.borderRadius8),
    ),
  );

  static ThemeData get light => _themeFor(
    ColorScheme.light(
      primary: AppDesign.primary,
      onPrimary: AppDesign.onPrimary,
      secondary: AppDesign.secondary,
      onSecondary: AppDesign.onSecondary,
      tertiary: AppDesign.tertiary,
      onTertiary: AppDesign.onTertiary,
      surface: AppDesign.surface,
      onSurface: AppDesign.onSurface,
      onSurfaceVariant: AppDesign.onSurfaceMuted,
      surfaceContainer: AppDesign.surfaceContainerLow,
      surfaceContainerLow: AppDesign.surfaceContainerLow,
      surfaceContainerLowest: AppDesign.surfaceContainerLowest,
      surfaceContainerHigh: AppDesign.surfaceContainerHighest,
      surfaceContainerHighest: AppDesign.surfaceContainerHighest,
      error: AppDesign.error,
      onError: AppDesign.surface,
      // A control's edge needs 3:1 contrast; dividers do not.
      outline: AppDesign.outline.withValues(alpha: 0.5),
      outlineVariant: AppDesign.outline.withValues(alpha: 0.3),
    ),
    outline: AppDesign.outline,
    extensions: const [AppShadows.light, AppStatusColors.light],
  );
$darkGetter
  /// [outline] is the opaque color that [colors] holds only as tints.
  static ThemeData _themeFor(
    ColorScheme colors, {
    required Color outline,
    required List<ThemeExtension> extensions,
  }) => ThemeData(
    useMaterial3: true,
    brightness: colors.brightness,
    extensions: extensions,
    textTheme: _textTheme,
    fontFamily: AppDesign.bodyFont,
    colorScheme: colors,
    scaffoldBackgroundColor: colors.surface,
    iconTheme: IconThemeData(color: outline, size: AppDesign.iconMedium),
    dividerTheme: DividerThemeData(color: colors.outlineVariant),

    appBarTheme: AppBarTheme(
      backgroundColor: colors.surface,
      foregroundColor: colors.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.surface,
      indicatorColor: colors.primary.withValues(alpha: AppDesign.tonalOpacity),
    ),
    tabBarTheme: _tabBarTheme(colors),

    filledButtonTheme: FilledButtonThemeData(style: _buttonStyle),
    elevatedButtonTheme: ElevatedButtonThemeData(style: _buttonStyle),
    outlinedButtonTheme: OutlinedButtonThemeData(style: _buttonStyle),
    textButtonTheme: TextButtonThemeData(style: _textButtonStyle),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colors.primary,
      foregroundColor: colors.onPrimary,
    ),
    segmentedButtonTheme: _segmentedButtonTheme(colors),

    inputDecorationTheme: _inputTheme(colors),
    searchBarTheme: _searchBarTheme(colors),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: colors.primary,
      selectionColor: colors.primary.withValues(alpha: 0.25),
      selectionHandleColor: colors.primary,
    ),
    checkboxTheme: _checkboxTheme(colors, outline),
    radioTheme: _radioTheme(colors, outline),
    switchTheme: _switchTheme(colors, outline),
    sliderTheme: SliderThemeData(
      activeTrackColor: colors.primary,
      inactiveTrackColor: colors.primary.withValues(alpha: 0.15),
      thumbColor: colors.primary,
      overlayColor: colors.primary.withValues(alpha: AppDesign.tonalOpacity),
      trackHeight: 4,
    ),
    datePickerTheme: _datePickerTheme(colors),
    timePickerTheme: _timePickerTheme(colors),

    cardTheme: CardThemeData(
      color: colors.surfaceContainerLow,
      shadowColor: Colors.black,
      shape: RoundedRectangleBorder(borderRadius: AppDesign.borderRadius16),
    ),
    chipTheme: _chipTheme(colors),
    listTileTheme: ListTileThemeData(
      iconColor: colors.onSurface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppDesign.space12,
        vertical: AppDesign.space12,
      ),
    ),
    badgeTheme: BadgeThemeData(
      backgroundColor: colors.error,
      textColor: colors.onError,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: colors.primary,
      linearTrackColor: colors.primary.withValues(alpha: 0.15),
      linearMinHeight: 6,
    ),

    dialogTheme: DialogThemeData(
      backgroundColor: $dialogBackground,
      shape: RoundedRectangleBorder(borderRadius: AppDesign.borderRadius12),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: colors.surfaceContainerHighest,
      contentTextStyle: _textTheme.bodyMedium?.copyWith(
        color: colors.onSurface,
      ),
      shape: RoundedRectangleBorder(borderRadius: AppDesign.borderRadius12),
      insetPadding: AppDesign.padding16,
      elevation: 0,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
  );

  static const EdgeInsets _fieldPadding = EdgeInsets.symmetric(
    horizontal: AppDesign.space12,
    vertical: (AppDesign.touchTarget - AppDesign.fontSize16) / 2,
  );

  static Color _disabledColor(ColorScheme colors) =>
      colors.onSurface.withValues(alpha: AppDesign.disabledOpacity);

  static TabBarThemeData _tabBarTheme(ColorScheme colors) => TabBarThemeData(
    indicatorColor: colors.primary,
    tabAlignment: TabAlignment.fill,
    indicatorSize: TabBarIndicatorSize.tab,
    indicatorAnimation: TabIndicatorAnimation.elastic,
    labelColor: colors.onSurface,
    labelStyle: _textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold),
    unselectedLabelColor: colors.onSurfaceVariant,
    unselectedLabelStyle: _textTheme.labelLarge,
  );

  static SegmentedButtonThemeData _segmentedButtonTheme(ColorScheme colors) =>
      SegmentedButtonThemeData(
        style: ButtonStyle(
          side: const WidgetStatePropertyAll(BorderSide.none),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? colors.primary
                : colors.surfaceContainerHighest,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? colors.onPrimary
                : colors.onSurface,
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: AppDesign.borderRadius8),
          ),
        ),
      );

  static InputDecorationTheme _inputTheme(ColorScheme colors) {
    OutlineInputBorder border([BorderSide side = BorderSide.none]) =>
        OutlineInputBorder(
          borderRadius: AppDesign.borderRadius12,
          borderSide: side,
        );

    return InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceContainerHighest,
      border: border(),
      enabledBorder: border(),
      focusedBorder: border(BorderSide(color: colors.primary, width: 1.5)),
      errorBorder: border(BorderSide(color: colors.error, width: 1.5)),
      prefixIconColor: colors.onSurfaceVariant,
      suffixIconColor: colors.onSurfaceVariant,
      contentPadding: _fieldPadding,
      hintStyle: _textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
    );
  }

  static SearchBarThemeData _searchBarTheme(ColorScheme colors) =>
      SearchBarThemeData(
        elevation: const WidgetStatePropertyAll(0),
        backgroundColor: WidgetStatePropertyAll(colors.surfaceContainerLowest),
        surfaceTintColor: WidgetStatePropertyAll(colors.surfaceContainerLowest),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: AppDesign.borderRadius12),
        ),
        side: const WidgetStatePropertyAll(BorderSide.none),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        shadowColor: const WidgetStatePropertyAll(Colors.transparent),
        padding: const WidgetStatePropertyAll(_fieldPadding),
        textStyle: WidgetStatePropertyAll(
          _textTheme.bodyLarge?.copyWith(color: colors.onSurface),
        ),
        hintStyle: WidgetStatePropertyAll(
          _textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
        ),
      );

  static CheckboxThemeData _checkboxTheme(ColorScheme colors, Color outline) =>
      CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (!states.contains(WidgetState.selected)) return Colors.transparent;
          return states.contains(WidgetState.disabled)
              ? _disabledColor(colors)
              : colors.primary;
        }),
        checkColor: WidgetStatePropertyAll(colors.onPrimary),
        shape: RoundedRectangleBorder(borderRadius: AppDesign.borderRadius4),
        side: WidgetStateBorderSide.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return null;
          return BorderSide(
            color: states.contains(WidgetState.disabled)
                ? _disabledColor(colors)
                : outline,
            width: 1.5,
          );
        }),
      );

  static RadioThemeData _radioTheme(ColorScheme colors, Color outline) =>
      RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? colors.primary : outline,
        ),
      );

  static SwitchThemeData _switchTheme(ColorScheme colors, Color outline) =>
      SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return colors.surface;
          return states.contains(WidgetState.disabled)
              ? _disabledColor(colors)
              : outline;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return colors.onSurface.withValues(alpha: AppDesign.tonalOpacity);
          }
          return states.contains(WidgetState.selected)
              ? colors.primary
              : colors.surfaceContainerHighest;
        }),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      );

  static DatePickerThemeData _datePickerTheme(ColorScheme colors) =>
      DatePickerThemeData(
        backgroundColor: colors.surface,
        headerBackgroundColor: colors.primary,
        headerForegroundColor: colors.onPrimary,
        rangePickerBackgroundColor: colors.surface,
        rangePickerHeaderBackgroundColor: colors.primary,
        rangePickerHeaderForegroundColor: colors.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: AppDesign.borderRadius12),
      );

  static TimePickerThemeData _timePickerTheme(ColorScheme colors) =>
      TimePickerThemeData(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(borderRadius: AppDesign.borderRadius12),
        dialBackgroundColor: colors.surfaceContainerLowest,
        dialHandColor: colors.primary,
        hourMinuteColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? colors.primary
              : colors.surfaceContainerHighest,
        ),
      );

  static ChipThemeData _chipTheme(ColorScheme colors) => ChipThemeData(
    backgroundColor: colors.surfaceContainerLow,
    selectedColor: colors.primary.withValues(alpha: 0.25),
    // Unset, a picked chip's label falls back to onSecondary, unreadable on that tint.
    labelStyle: _textTheme.labelLarge?.copyWith(
      color: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? _disabledColor(colors)
            : colors.onSurface,
      ),
    ),
    shape: RoundedRectangleBorder(borderRadius: AppDesign.borderRadiusFull),
    side: BorderSide.none,
    padding: const EdgeInsets.symmetric(
      horizontal: AppDesign.space12,
      vertical: AppDesign.space8,
    ),
  );
}
''';
  }

  /// Returns `config/theme/app_status_colors.dart` — success / warning / info
  /// as a `ThemeExtension`, so they follow the theme the way `colorScheme`
  /// does instead of every widget branching on brightness.
  ///
  /// [withDark] adds the `dark` instance, built from the `*Dark` half of
  /// `AppDesign`; it travels with `AppTheme.dark` for the same reason.
  static String appStatusColors({bool withDark = false}) {
    final dark = withDark
        ? '''

  /// The set `AppTheme.dark` registers.
  static const dark = AppStatusColors(
    success: AppDesign.successDark,
    warning: AppDesign.warningDark,
    info: AppDesign.infoDark,
  );'''
        : '';

    return DartSource.format('''
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_design.dart';

/// The status colors — success, warning, info — as part of the theme.
@immutable
class AppStatusColors extends ThemeExtension<AppStatusColors> {
  const AppStatusColors({
    required this.success,
    required this.warning,
    required this.info,
  });

  /// The light set, and the fallback under a theme that registers none.
  static const light = AppStatusColors(
    success: AppDesign.success,
    warning: AppDesign.warning,
    info: AppDesign.info,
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

  /// Returns `config/theme/app_shadows.dart` — the app's elevations as a
  /// `ThemeExtension`, so a shadow can be stronger on a dark surface.
  ///
  /// [withDark] adds the `dark` set, which travels with `AppTheme.dark`.
  static String appShadows({bool withDark = false}) {
    final dark = withDark
        ? '''

  /// The set `AppTheme.dark` registers.
  static const dark = AppShadows(
    card: [
      BoxShadow(color: Color(0x52000000), blurRadius: 16, offset: Offset(0, 4)),
    ],
    overlay: [
      BoxShadow(color: Color(0x73000000), blurRadius: 24, offset: Offset(0, 6)),
    ],
  );'''
        : '';

    return DartSource.format('''
import 'package:material_ui/material_ui.dart';

/// The app's shadows as part of the theme.
@immutable
class AppShadows extends ThemeExtension<AppShadows> {
  const AppShadows({required this.card, required this.overlay});

  /// The light set, and the fallback under a theme that registers none.
  static const light = AppShadows(
    card: [
      BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, 4)),
    ],
    overlay: [
      BoxShadow(color: Color(0x1F000000), blurRadius: 24, offset: Offset(0, 6)),
    ],
  );$dark

  /// Under a raised card or a floating bar.
  final List<BoxShadow> card;

  /// Under something that covers the screen for a moment, like a toast.
  final List<BoxShadow> overlay;

  /// [theme]'s shadows, or [light] when it registers none.
  static AppShadows of(ThemeData theme) =>
      theme.extension<AppShadows>() ?? light;

  @override
  AppShadows copyWith({List<BoxShadow>? card, List<BoxShadow>? overlay}) =>
      AppShadows(card: card ?? this.card, overlay: overlay ?? this.overlay);

  /// Lets the shadows crossfade with the theme.
  @override
  AppShadows lerp(AppShadows? other, double t) {
    if (other is! AppShadows) return this;
    return AppShadows(
      card: BoxShadow.lerpList(card, other.card, t)!,
      overlay: BoxShadow.lerpList(overlay, other.overlay, t)!,
    );
  }
}

extension ShadowsX on BuildContext {
  /// The current theme's [AppShadows].
  AppShadows get shadows => AppShadows.of(Theme.of(this));
}
''');
  }

  /// The `dark` counterpart of the `light` getter in [appTheme], appended to it
  /// when the project took the dark palette.
  ///
  /// It reads the `*Dark` half of `AppDesign`, so the two travel together:
  /// neither compiles without the other.
  static const String _darkThemeGetter = r'''

  static ThemeData get dark => _themeFor(
    ColorScheme.dark(
      primary: AppDesign.primaryDark,
      onPrimary: AppDesign.onPrimaryDark,
      secondary: AppDesign.secondaryDark,
      onSecondary: AppDesign.onSecondaryDark,
      tertiary: AppDesign.tertiaryDark,
      onTertiary: AppDesign.onTertiaryDark,
      surface: AppDesign.surfaceDark,
      onSurface: AppDesign.onSurfaceDark,
      onSurfaceVariant: AppDesign.onSurfaceMutedDark,
      surfaceContainer: AppDesign.surfaceContainerLowDark,
      surfaceContainerLow: AppDesign.surfaceContainerLowDark,
      surfaceContainerLowest: AppDesign.surfaceContainerLowestDark,
      surfaceContainerHigh: AppDesign.surfaceContainerHighestDark,
      surfaceContainerHighest: AppDesign.surfaceContainerHighestDark,
      error: AppDesign.errorDark,
      onError: AppDesign.surfaceDark,
      // A control's edge needs 3:1 contrast; dividers do not.
      outline: AppDesign.outlineDark.withValues(alpha: 0.5),
      outlineVariant: AppDesign.outlineDark.withValues(alpha: 0.3),
    ),
    outline: AppDesign.outlineDark,
    extensions: const [AppShadows.dark, AppStatusColors.dark],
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
