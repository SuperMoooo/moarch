import '../../utils/dart_source.dart';
import '../../utils/state_management.dart';

/// Generates reusable shared widget templates.
///
/// The kit is stack-agnostic apart from two widgets: `AppButton`, when it
/// gates a press on biometrics, and the design-system preview, which previews
/// `AppAsyncView` only on the stack that has it. Both take a [StateManagement]
/// rather than being copied into the per-stack folders.
class SharedTemplates {
  SharedTemplates._();

  /// Returns the generated appAvatar template.
  static String appAvatar() => r'''
import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';
import '../app_variants.dart';

export '../app_variants.dart';

enum AppAvatarSize {
  profile(160),
  call(180),
  detail(80),
  card(38),
  chat(36);

  const AppAvatarSize(this.diameter);
  final double diameter;
}

class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    this.avatar,
    this.name,
    this.size = AppAvatarSize.card,
    this.shape = AppShape.pill,
  });

  final String? avatar;
  final String? name;
  final AppAvatarSize size;

  /// [AppShape.pill] is the round avatar.
  final AppShape shape;

  String _initial() {
    final trimmed = name?.trim() ?? '';
    if (trimmed.isEmpty) return '?';
    return trimmed[0].toUpperCase();
  }

  Color _backgroundColor() {
    final trimmed = name?.trim() ?? '';
    if (trimmed.isEmpty) return AppDesign.avatarPalette.last;
    final index = trimmed.codeUnitAt(0) % AppDesign.avatarPalette.length;
    return AppDesign.avatarPalette[index];
  }

  @override
  Widget build(BuildContext context) {
    final double dimension = size.diameter;
    final Widget image = SizedBox.square(
      dimension: dimension,
      child: (avatar?.isValidUrl() ?? false)
          ? CachedNetworkImage(
              imageUrl: avatar!,
              fit: BoxFit.cover,
              placeholder: (context, url) => _placeholder(context),
              errorWidget: (context, url, error) => _fallback(),
            )
          : _fallback(),
    );

    final Widget clipped = shape == AppShape.pill
        ? ClipOval(child: image)
        : ClipRRect(borderRadius: shape.radius(), child: image);

    // Without this a screen reader announces only the fallback letter.
    return Semantics(
      image: true,
      label: name?.trim().isNotEmpty ?? false ? name!.trim() : null,
      child: ExcludeSemantics(child: clipped),
    );
  }

  Widget _placeholder(BuildContext context) => Container(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
  );

  Widget _fallback() {
    final background = _backgroundColor();
    return Container(
      color: background,
      alignment: Alignment.center,
      child: Text(
        _initial(),
        style: TextStyle(
          // 0.179 is where black and white contrast cross; Flutter's brightness estimate puts white where black reads better.
          color: background.computeLuminance() > 0.179
              ? Colors.black
              : Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: size.diameter * 0.4,
        ),
      ),
    );
  }
}
''';

  /// Returns the generated appImage template.
  static String appImage() => r'''
import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';

enum AppImageSize {
  banner(320),
  large(240),
  medium(160),
  small(80),
  thumbnail(48);

  const AppImageSize(this.size);
  final double size;
}

enum AppImageShape { square, rounded, circle }

class AppImage extends StatelessWidget {
  const AppImage({
    super.key,
    this.imageUrl,
    this.assetPath,
    this.width,
    this.height,
    this.size = AppImageSize.medium,
    this.shape = AppImageShape.rounded,
    this.fit = BoxFit.cover,
    this.placeholderAsset,
    this.semanticLabel,
  });

  final String? imageUrl;
  final String? assetPath;
  final double? width;
  final double? height;
  final AppImageSize size;
  final AppImageShape shape;
  final BoxFit fit;

  /// Shown when the picture cannot be; null draws an icon in theme colors.
  final String? placeholderAsset;

  /// What a screen reader announces in place of the picture.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final double resolvedWidth = width ?? size.size;
    final double resolvedHeight = height ?? size.size;

    final Widget image = SizedBox(
      width: resolvedWidth,
      height: resolvedHeight,
      child: (imageUrl?.isValidUrl() ?? false)
          ? CachedNetworkImage(
              imageUrl: imageUrl!,
              fit: fit,
              placeholder: (context, url) => _placeholder(context),
              errorWidget: (context, url, error) => _fallback(),
            )
          : _localOrFallback(),
    );

    final Widget clipped = switch (shape) {
      AppImageShape.circle => ClipOval(child: image),
      AppImageShape.rounded => ClipRRect(
        borderRadius: AppDesign.borderRadius12,
        child: image,
      ),
      AppImageShape.square => image,
    };

    if (semanticLabel == null) return ExcludeSemantics(child: clipped);

    return Semantics(
      image: true,
      label: semanticLabel,
      child: ExcludeSemantics(child: clipped),
    );
  }

  Widget _placeholder(BuildContext context) => Container(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
  );

  Widget _localOrFallback() {
    final path = assetPath;
    if (path != null && path.isNotEmpty) {
      return Image.asset(
        path,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => _fallback(),
      );
    }
    return _fallback();
  }

  Widget _fallback() {
    final asset = placeholderAsset;
    if (asset == null) return const _MissingImage();
    return Image.asset(
      asset,
      fit: fit,
      errorBuilder: (context, error, stackTrace) => const _MissingImage(),
    );
  }
}

class _MissingImage extends StatelessWidget {
  const _MissingImage();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    child: Icon(
      Icons.image_not_supported_outlined,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );
}
''';

  /// Returns the generated appVariants template: the enums every widget's
  /// `variant`, `shape` and `size` share, and the colors a variant stands for.
  static String appVariants() => r'''
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_design.dart';

/// Color role of a widget.
enum AppVariant { primary, secondary, tertiary, danger }

/// Corner shape of a widget.
enum AppShape { square, rounded, pill }

/// Scale of a widget.
enum AppSize { small, medium, large }

extension AppShapeRadius on AppShape {
  /// The corners this shape draws; [rounded] is the radius that is not a pill.
  BorderRadius radius({BorderRadius? rounded}) => switch (this) {
    AppShape.square => BorderRadius.zero,
    AppShape.rounded => rounded ?? AppDesign.borderRadius12,
    AppShape.pill => AppDesign.borderRadiusFull,
  };
}

/// The theme colors behind an [AppVariant].
abstract final class AppAccent {
  /// The variant's color, or null to leave the slot to the theme.
  static Color? orNull(BuildContext context, AppVariant? variant) {
    if (variant == null) return null;
    final colorScheme = Theme.of(context).colorScheme;
    return switch (variant) {
      AppVariant.primary => colorScheme.primary,
      AppVariant.secondary => colorScheme.onSurface,
      AppVariant.tertiary => colorScheme.onSurfaceVariant,
      AppVariant.danger => colorScheme.error,
    };
  }

  /// The variant's color, else [ColorScheme.primary].
  static Color of(BuildContext context, AppVariant? variant) =>
      orNull(context, variant) ?? Theme.of(context).colorScheme.primary;

  /// The color that reads on top of [orNull], or null without a variant.
  static Color? onOrNull(BuildContext context, AppVariant? variant) {
    if (variant == null) return null;
    final colorScheme = Theme.of(context).colorScheme;
    return switch (variant) {
      AppVariant.primary => colorScheme.onPrimary,
      AppVariant.secondary || AppVariant.tertiary => colorScheme.surface,
      AppVariant.danger => colorScheme.onError,
    };
  }

  /// The color that reads on top of [of].
  static Color onOf(BuildContext context, AppVariant? variant) =>
      onOrNull(context, variant) ?? Theme.of(context).colorScheme.onPrimary;
}
''';

  /// Returns the generated appButton template.
  ///
  /// When [hasBiometricAuth] is true, adds a `requireAuth` flag that runs
  /// BiometricService.verifyUserLocalAuth before [onPressed]; the import and
  /// flag are left out otherwise, since core/security/biometric_service.dart
  /// is only generated when that feature is selected.
  ///
  /// The service comes out of the locator in both stacks, so there is one
  /// button rather than two.
  static String appButton({bool hasBiometricAuth = false}) {
    final biometricImports = !hasBiometricAuth
        ? ''
        : "\nimport '../../../config/di/injector.dart';"
              "\nimport '../../../core/security/biometric_service.dart';";

    final requireAuthParam = hasBiometricAuth
        ? '\n    this.requireAuth = false,'
        : '';

    final requireAuthField = !hasBiometricAuth
        ? ''
        : '\n\n  /// Runs biometric verification before [onPressed]; the press\n'
              '  /// is cancelled when it fails.\n'
              '  final bool requireAuth;';

    final pressHandler = hasBiometricAuth ? '() => _press(context)' : '_press';
    final pressMethod = hasBiometricAuth
        ? r'''
  Future<void> _press(BuildContext context) async {
    HapticFeedback.selectionClick();
    if (requireAuth) {
      final isVerified = await getIt<BiometricService>().verifyUserLocalAuth(
        context,
      );
      if (!isVerified) return;
    }
    onPressed!();
  }'''
        : r'''
  void _press() {
    HapticFeedback.selectionClick();
    onPressed!();
  }''';

    return DartSource.format('''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';$biometricImports

import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';
import '../app_variants.dart';

export '../app_variants.dart';

/// Fill treatment of [AppButton].
enum AppButtonType { filled, outlined, ghost }

typedef _ButtonSizeConfig = ({
  double height,
  TextStyle? textStyle,
  double iconSize,
  EdgeInsets padding,
});

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.variant,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.isDisabled = false,
    this.type = AppButtonType.filled,
    this.shape = AppShape.rounded,
    this.prefixIcon,
    this.suffixIcon,
    this.width,
    this.size = AppSize.medium,
    this.hint,$requireAuthParam
  });

  final AppVariant variant;
  final String label;

  /// Tap handler; null disables the button.
  final VoidCallback? onPressed;

  /// Replaces the label with a spinner and ignores taps, keeping the button's
  /// size and color.
  final bool isLoading;

  /// Greys the button out and ignores taps, like `onPressed: null`.
  final bool isDisabled;

  final AppButtonType type;
  final AppShape shape;
  final IconData? prefixIcon;
  final IconData? suffixIcon;
  final double? width;
  final AppSize size;

  /// A line centered above the button, e.g. what the action costs.
  final String? hint;$requireAuthField

  _ButtonSizeConfig _getSizeConfig(TextTheme textTheme) => switch (size) {
    AppSize.small => (
      height: AppDesign.touchTarget,
      textStyle: textTheme.labelLarge,
      iconSize: AppDesign.iconSmall,
      padding: AppDesign.padding12,
    ),
    AppSize.medium => (
      height: AppDesign.touchTarget + AppDesign.space4,
      textStyle: textTheme.titleMedium,
      iconSize: AppDesign.iconSmall + AppDesign.space4,
      padding: AppDesign.padding16,
    ),
    AppSize.large => (
      height: AppDesign.touchTarget + AppDesign.space8,
      textStyle: textTheme.titleMedium,
      iconSize: AppDesign.iconMedium,
      padding: AppDesign.padding16,
    ),
  };

  bool get _isAccented =>
      variant == AppVariant.primary || variant == AppVariant.danger;

  (Color, Color) _colorsOf(ThemeData theme) => switch (variant) {
    AppVariant.primary => (
      theme.colorScheme.primary,
      theme.colorScheme.onPrimary,
    ),
    AppVariant.secondary || AppVariant.tertiary => (
      theme.colorScheme.onSurface,
      theme.colorScheme.surface,
    ),
    AppVariant.danger => (
      theme.colorScheme.error,
      theme.colorScheme.onError,
    ),
  };

  AppButtonType get _effectiveType =>
      variant == AppVariant.tertiary && type == AppButtonType.filled
      ? AppButtonType.outlined
      : type;

  @override
  Widget build(BuildContext context) {
    final button = _button(context);
    if (hint == null) return button;

    final theme = context.theme;
    return MergeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: AppDesign.space4),
            child: Text(
              hint!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          button,
        ],
      ),
    );
  }

  Widget _button(BuildContext context) {
    final theme = context.theme;
    final sizeConfig = _getSizeConfig(theme.textTheme);
    final (background, foreground) = _fillOf(theme);
    final canPress = !isDisabled && !isLoading && onPressed != null;
    // A loading button keeps its colors, so only a disabled one looks disabled.
    final showsBusy = isLoading && !isDisabled && onPressed != null;
    final (disabledBackground, disabledForeground) = showsBusy
        ? (background, foreground)
        : _disabledFillOf(theme);

    return SizedBox(
      width: width ?? double.infinity,
      child: ElevatedButton(
        onPressed: canPress ? $pressHandler : null,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          minimumSize: Size(0, sizeConfig.height),
          padding: sizeConfig.padding,
          backgroundColor: background,
          foregroundColor: foreground,
          disabledBackgroundColor: disabledBackground,
          disabledForegroundColor: disabledForeground,
          shape: RoundedRectangleBorder(
            borderRadius: shape.radius(),
            side: _borderOf(theme),
          ),
        ),
        child: isLoading
            ? SizedBox.square(
                dimension: sizeConfig.iconSize,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: foreground,
                  semanticsLabel: label,
                ),
              )
            : _content(sizeConfig, foreground),
      ),
    );
  }

$pressMethod

  (Color background, Color foreground) _fillOf(ThemeData theme) {
    final colorScheme = theme.colorScheme;
    return switch (_effectiveType) {
      AppButtonType.filled when !_isAccented => (
        colorScheme.surfaceContainerHighest,
        colorScheme.onSurface,
      ),
      AppButtonType.filled => _colorsOf(theme),
      AppButtonType.outlined ||
      AppButtonType.ghost => (Colors.transparent, _colorsOf(theme).\$1),
    };
  }

  (Color background, Color foreground) _disabledFillOf(ThemeData theme) {
    final (background, foreground) = _fillOf(theme);
    return switch (_effectiveType) {
      AppButtonType.filled when !_isAccented => (
        background.withValues(alpha: 0.5),
        foreground.withValues(alpha: AppDesign.disabledOpacity),
      ),
      AppButtonType.filled => (
        background.withValues(alpha: 0.35),
        foreground.withValues(alpha: 0.9),
      ),
      AppButtonType.outlined || AppButtonType.ghost => (
        Colors.transparent,
        foreground.withValues(alpha: 0.4),
      ),
    };
  }

  BorderSide _borderOf(ThemeData theme) {
    if (_effectiveType != AppButtonType.outlined) return BorderSide.none;
    return BorderSide(
      color: _isAccented ? _colorsOf(theme).\$1 : theme.colorScheme.outline,
      width: 1.5,
    );
  }

  Widget _content(_ButtonSizeConfig sizeConfig, Color foreground) {
    Widget sideIcon(IconData icon) =>
        Icon(icon, size: sizeConfig.iconSize, color: foreground);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (prefixIcon != null) ...[
          sideIcon(prefixIcon!),
          const SizedBox(width: AppDesign.space4),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: sizeConfig.textStyle?.copyWith(color: foreground),
          ),
        ),
        if (suffixIcon != null) ...[
          const SizedBox(width: AppDesign.space4),
          sideIcon(suffixIcon!),
        ],
      ],
    );
  }
}
''');
  }

  /// Returns the generated appLeadingIcon template.
  static String appLeadingIcon() => r'''
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';
import '../app_variants.dart';

export '../app_variants.dart';

/// Fill treatment of [AppLeadingIcon].
enum AppLeadingIconType { filled, tonal, outlined, plain }

/// Corner shape of the container.
enum AppLeadingIconShape { square, rounded, circle }

typedef _LeadingIconSizeConfig = ({double container, double icon});

/// A colored, rounded box with one centered icon: a leading visual for tiles,
/// cards and dialogs.
class AppLeadingIcon extends StatelessWidget {
  const AppLeadingIcon({
    super.key,
    required this.icon,
    this.variant = AppVariant.primary,
    this.type = AppLeadingIconType.tonal,
    this.shape = AppLeadingIconShape.rounded,
    this.size = AppSize.medium,
  });

  final IconData icon;
  final AppVariant variant;
  final AppLeadingIconType type;
  final AppLeadingIconShape shape;
  final AppSize size;

  static const double _outlinedBorderWidth = 1.5;

  _LeadingIconSizeConfig _sizeConfig() => switch (size) {
    AppSize.small => (container: 32.0, icon: AppDesign.iconSmall),
    AppSize.medium => (
      container: AppDesign.touchTarget,
      icon: AppDesign.iconMedium,
    ),
    AppSize.large => (
      container: AppDesign.touchTarget + 16,
      icon: AppDesign.iconLarge,
    ),
  };

  (Color, Color) _colorsOf(ThemeData theme) => switch (variant) {
    AppVariant.primary => (
      theme.colorScheme.primary,
      theme.colorScheme.onPrimary,
    ),
    AppVariant.secondary => (
      theme.colorScheme.secondary,
      theme.colorScheme.onSecondary,
    ),
    AppVariant.tertiary => (
      theme.colorScheme.tertiary,
      theme.colorScheme.onTertiary,
    ),
    AppVariant.danger => (theme.colorScheme.error, theme.colorScheme.onError),
  };

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final sizeConfig = _sizeConfig();
    final (accent, onAccent) = _colorsOf(theme);

    if (type == AppLeadingIconType.plain) {
      return Icon(icon, size: sizeConfig.icon, color: accent);
    }

    final (backgroundColor, iconColor) = switch (type) {
      AppLeadingIconType.filled => (accent, onAccent),
      AppLeadingIconType.tonal => (
        Color.alphaBlend(
          accent.withValues(alpha: AppDesign.tonalOpacity),
          theme.colorScheme.surface,
        ),
        accent,
      ),
      AppLeadingIconType.outlined => (Colors.transparent, accent),
      AppLeadingIconType.plain => (Colors.transparent, accent),
    };

    final isCircle = shape == AppLeadingIconShape.circle;

    return Container(
      width: sizeConfig.container,
      height: sizeConfig.container,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircle
            ? null
            : shape == AppLeadingIconShape.square
            ? BorderRadius.zero
            : AppDesign.borderRadius12,
        border: type == AppLeadingIconType.outlined
            ? Border.all(color: accent, width: _outlinedBorderWidth)
            : null,
      ),
      child: Icon(icon, size: sizeConfig.icon, color: iconColor),
    );
  }
}
''';

  /// Returns the generated appInputConfig template.
  static String appInputConfig() => r'''
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_design.dart';
import '../app_variants.dart';

export '../app_variants.dart';

/// Fill treatment of an input.
enum AppInputType { filled, outlined, underline }

/// Where a field's label goes.
enum AppInputLabelMode { above, floating, placeholder, none }

/// Font, icon and padding metrics for one [AppSize].
typedef InputSizeConfig = ({
  double fontSize,
  double iconSize,
  double verticalPadding,
});

/// The input family's look and behaviour.
class AppInputConfig {
  const AppInputConfig({
    this.labelMode = AppInputLabelMode.above,
    this.variant,
    this.type = AppInputType.filled,
    this.shape = AppShape.rounded,
    this.size = AppSize.medium,
    this.showRequiredMarker = true,
    this.requiredMarker = ' *',
    this.requiredMessage = 'This field is required',
    this.labelGap = AppDesign.space8,
    this.floatingLabelBehavior = FloatingLabelBehavior.auto,
    this.showCounter = false,
    this.autovalidateMode,
    this.searchableThreshold = 30,
    this.idleBorderWidth = 1,
    this.focusedBorderWidth = 1.5,
    this.idleBorderOpacity = AppDesign.borderOpacity,
    this.fillOpacity = 0.06,
    this.disabledOpacity = AppDesign.disabledOpacity,
    this.hintOpacity = 0.35,
    this.smallMetrics = const (
      fontSize: AppDesign.fontSize14,
      iconSize: AppDesign.iconSmall,
      verticalPadding: AppDesign.space8,
    ),
    this.mediumMetrics = const (
      fontSize: AppDesign.fontSize16,
      iconSize: AppDesign.iconMedium,
      verticalPadding: (AppDesign.touchTarget - AppDesign.fontSize16) / 2,
    ),
    this.largeMetrics = const (
      fontSize: AppDesign.fontSize28,
      iconSize: AppDesign.iconLarge,
      verticalPadding: AppDesign.space16,
    ),
  });

  /// The config every input falls back to.
  static AppInputConfig defaults = const AppInputConfig();

  /// Where labels go by default.
  final AppInputLabelMode labelMode;

  /// Whether a `required: true` field is marked at all.
  final bool showRequiredMarker;

  /// What marks a required field — `' *'`, `' (required)'`, anything.
  final String requiredMarker;

  /// The message a required field shows when left empty.
  final String requiredMessage;

  /// Space between an [AppInputLabelMode.above] label and its field.
  final double labelGap;

  /// How an [AppInputLabelMode.floating] label floats.
  final FloatingLabelBehavior floatingLabelBehavior;

  /// The color role inputs take when the call site names none.
  final AppVariant? variant;

  final AppInputType type;
  final AppShape shape;
  final AppSize size;

  /// Whether a field with a `maxLength` shows its counter.
  final bool showCounter;

  /// When fields validate themselves.
  final AutovalidateMode? autovalidateMode;

  /// How many options an [AppDropdownInput] shows in a menu before switching to
  /// a searchable sheet.
  final int searchableThreshold;

  final double idleBorderWidth;
  final double focusedBorderWidth;

  /// How visible a resting border is, as a fraction of the variant color.
  final double idleBorderOpacity;

  /// How much of the variant color tints a filled input's background, blended
  /// into `inputDecorationTheme.fillColor`.
  final double fillOpacity;

  final double disabledOpacity;
  final double hintOpacity;

  final InputSizeConfig smallMetrics;
  final InputSizeConfig mediumMetrics;
  final InputSizeConfig largeMetrics;

  /// The metrics behind one [AppSize].
  InputSizeConfig metricsOf(AppSize size) => switch (size) {
    AppSize.small => smallMetrics,
    AppSize.medium => mediumMetrics,
    AppSize.large => largeMetrics,
  };

  AppInputConfig copyWith({
    AppInputLabelMode? labelMode,
    AppVariant? variant,
    AppInputType? type,
    AppShape? shape,
    AppSize? size,
    bool? showRequiredMarker,
    String? requiredMarker,
    String? requiredMessage,
    double? labelGap,
    FloatingLabelBehavior? floatingLabelBehavior,
    bool? showCounter,
    AutovalidateMode? autovalidateMode,
    int? searchableThreshold,
    double? idleBorderWidth,
    double? focusedBorderWidth,
    double? idleBorderOpacity,
    double? fillOpacity,
    double? disabledOpacity,
    double? hintOpacity,
    InputSizeConfig? smallMetrics,
    InputSizeConfig? mediumMetrics,
    InputSizeConfig? largeMetrics,
  }) {
    return AppInputConfig(
      labelMode: labelMode ?? this.labelMode,
      variant: variant ?? this.variant,
      type: type ?? this.type,
      shape: shape ?? this.shape,
      size: size ?? this.size,
      showRequiredMarker: showRequiredMarker ?? this.showRequiredMarker,
      requiredMarker: requiredMarker ?? this.requiredMarker,
      requiredMessage: requiredMessage ?? this.requiredMessage,
      labelGap: labelGap ?? this.labelGap,
      floatingLabelBehavior:
          floatingLabelBehavior ?? this.floatingLabelBehavior,
      showCounter: showCounter ?? this.showCounter,
      autovalidateMode: autovalidateMode ?? this.autovalidateMode,
      searchableThreshold: searchableThreshold ?? this.searchableThreshold,
      idleBorderWidth: idleBorderWidth ?? this.idleBorderWidth,
      focusedBorderWidth: focusedBorderWidth ?? this.focusedBorderWidth,
      idleBorderOpacity: idleBorderOpacity ?? this.idleBorderOpacity,
      fillOpacity: fillOpacity ?? this.fillOpacity,
      disabledOpacity: disabledOpacity ?? this.disabledOpacity,
      hintOpacity: hintOpacity ?? this.hintOpacity,
      smallMetrics: smallMetrics ?? this.smallMetrics,
      mediumMetrics: mediumMetrics ?? this.mediumMetrics,
      largeMetrics: largeMetrics ?? this.largeMetrics,
    );
  }
}
''';

  /// Returns the generated appInputStyle template.
  static String appInputStyle() => r'''
import 'package:material_ui/material_ui.dart';

import './app_input_config.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';

export './app_input_config.dart';

/// Resolves [AppVariant] + [AppInputType] into an [InputDecoration].
class AppInputStyle {
  const AppInputStyle._();

  /// The app-wide input config.
  static AppInputConfig get config => AppInputConfig.defaults;

  /// The field's variant, else [AppInputConfig.variant].
  static AppVariant? variantOf(AppVariant? variant) =>
      variant ?? config.variant;

  /// The variant's color, or null to leave the slot to the theme.
  static Color? accentOrNull(BuildContext context, AppVariant? variant) =>
      AppAccent.orNull(context, variantOf(variant));

  /// The variant's color, else [ColorScheme.primary].
  static Color accentOf(BuildContext context, AppVariant? variant) =>
      AppAccent.of(context, variantOf(variant));

  /// The color that reads on top of [accentOf] (a checked box's glyph, a
  /// selected segment's label).
  static Color onAccentOf(BuildContext context, AppVariant? variant) =>
      AppAccent.onOf(context, variantOf(variant));

  /// [onAccentOf], or null when no variant is in play.
  static Color? onAccentOrNull(BuildContext context, AppVariant? variant) =>
      AppAccent.onOrNull(context, variantOf(variant));

  /// A field's trailing icon color: the variant's, else the theme's suffix
  /// color.
  static Color? suffixIconColorOf(BuildContext context, AppVariant? variant) =>
      accentOrNull(context, variant) ??
      context.theme.inputDecorationTheme.suffixIconColor;

  /// Font, icon and padding metrics for a size.
  static InputSizeConfig configOf(AppSize? size) =>
      config.metricsOf(size ?? config.size);

  /// Style for the text the user types.
  static TextStyle? textStyle(BuildContext context, {AppSize? size}) => context
      .theme
      .textTheme
      .bodyMedium
      ?.copyWith(fontSize: configOf(size).fontSize);

  /// Style for a field's value.
  static TextStyle? valueStyle(
    BuildContext context, {
    AppSize? size,
    AppVariant? variant,
    bool enabled = true,
  }) {
    final accent = accentOrNull(context, variant);
    return textStyle(context, size: size)?.copyWith(
      color: enabled
          ? accent
          : context.colorScheme.onSurface.withValues(
              alpha: config.disabledOpacity,
            ),
      fontWeight: accent == null ? null : FontWeight.bold,
    );
  }

  /// [TextAlign] as an [AlignmentGeometry], for widgets that align a child box
  /// rather than a run of text — the dropdown's items and hint.
  static AlignmentGeometry alignmentOf(TextAlign textAlign) =>
      switch (textAlign) {
        TextAlign.center => Alignment.center,
        TextAlign.right || TextAlign.end => AlignmentDirectional.centerEnd,
        _ => AlignmentDirectional.centerStart,
      };

  /// The label with its required marker, for the in-field label modes.
  static String? markedLabel(String? label, {bool required = false}) {
    if (label == null) return null;
    return required && config.showRequiredMarker
        ? '$label${config.requiredMarker}'
        : label;
  }

  /// How a validation message is drawn.
  static TextStyle? errorStyle(BuildContext context) =>
      context.textTheme.bodySmall?.copyWith(color: context.colorScheme.error);

  /// A field's validation message, aligned with the field's left edge instead
  /// of its `contentPadding`.
  static Widget decorationError(
    BuildContext context,
    String errorText, {
    AppInputType? type,
  }) {
    final indent = _subtextIndentOf(type ?? config.type);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return Transform.translate(
      offset: Offset(isRtl ? indent : -indent, 0),
      child: Text(errorText, style: errorStyle(context)),
    );
  }

  /// [decorationError] for a message that may be absent — what a hand-built
  /// [FormField] hands straight to [InputDecoration.error].
  static Widget? decorationErrorOrNull(
    BuildContext context,
    String? errorText, {
    AppInputType? type,
  }) => errorText == null
      ? null
      : decorationError(context, errorText, type: type);

  static double _subtextIndentOf(AppInputType type) =>
      type == AppInputType.underline
      ? 0
      : AppDesign.space12 + _outlineGapPadding;

  static const double _outlineGapPadding = 4;

  static bool _isFilled(AppInputType type) => type == AppInputType.filled;

  /// The corners of a field, for one that draws its own box.
  static BorderRadius radiusOf({AppInputType? type, AppShape? shape}) =>
      (type ?? config.type) == AppInputType.underline
      ? BorderRadius.zero
      : (shape ?? config.shape).radius();

  static Color _themedBorderColor(InputBorder? border, Color fallback) {
    final side = border?.borderSide;
    if (side == null || side.style == BorderStyle.none) return fallback;
    return side.color;
  }

  static InputBorder _border(
    AppInputType type,
    AppShape shape,
    Color color,
    double width, {
    bool labelInside = false,
  }) {
    final side = BorderSide(color: color, width: width);
    if (type == AppInputType.underline) {
      return UnderlineInputBorder(borderSide: side);
    }
    final radius = radiusOf(type: type, shape: shape);
    return labelInside
        ? _LabelInsideBorder(borderRadius: radius, borderSide: side)
        : OutlineInputBorder(borderRadius: radius, borderSide: side);
  }

  /// Builds the decoration for an input.
  static InputDecoration decoration(
    BuildContext context, {
    AppVariant? variant,
    AppInputType? type,
    AppShape? shape,
    AppSize? size,
    String? label,
    AppInputLabelMode? labelMode,
    bool required = false,
    String? hint,
    Widget? prefixIcon,
    Widget? suffixIcon,
    bool enabled = true,
    bool? showCounter,
    bool alignLabelWithHint = false,
  }) {
    final theme = context.theme;
    final decorationTheme = theme.inputDecorationTheme;
    final resolvedType = type ?? config.type;
    final sizeConfig = configOf(size ?? config.size);
    final accent = accentOrNull(context, variant);
    final isFilled = _isFilled(resolvedType);

    final isLabelFloating =
        (labelMode ?? config.labelMode) == AppInputLabelMode.floating;
    final isLabelPlaceholder =
        (labelMode ?? config.labelMode) == AppInputLabelMode.placeholder;
    final markedLabelText = markedLabel(label, required: required);

    final errorColor = theme.colorScheme.error;
    final idleColor = _idleBorderColor(theme, accent, isFilled: isFilled);
    final disabledColor = theme.colorScheme.onSurface.withValues(
      alpha: config.disabledOpacity / 2,
    );
    final hintColor = accent?.withValues(alpha: config.hintOpacity);

    InputBorder border(Color color, double width) => _border(
      resolvedType,
      shape ?? config.shape,
      color,
      width,
      labelInside: isFilled && isLabelFloating,
    );

    return InputDecoration(
      labelText: isLabelFloating ? markedLabelText : null,
      floatingLabelBehavior: config.floatingLabelBehavior,
      alignLabelWithHint: alignLabelWithHint,
      hintText: isLabelPlaceholder ? (hint ?? markedLabelText) : hint,
      prefixIcon: _sizedIcon(prefixIcon, sizeConfig.iconSize),
      suffixIcon: _sizedIcon(suffixIcon, sizeConfig.iconSize),
      enabled: enabled,
      filled: isFilled,
      fillColor: isFilled ? _fillColor(theme, accent) : Colors.transparent,
      border: border(idleColor, config.idleBorderWidth),
      enabledBorder: border(idleColor, config.idleBorderWidth),
      focusedBorder: border(
        _focusedBorderColor(theme, accent),
        config.focusedBorderWidth,
      ),
      disabledBorder: border(disabledColor, config.idleBorderWidth),
      errorBorder: border(errorColor, config.idleBorderWidth),
      focusedErrorBorder: border(errorColor, config.focusedBorderWidth),
      prefixIconColor: enabled ? accent : disabledColor,
      suffixIconColor: enabled ? accent : disabledColor,
      labelStyle: (decorationTheme.labelStyle ?? theme.textTheme.bodyMedium)
          ?.copyWith(
            color: enabled ? hintColor : disabledColor,
            fontSize: sizeConfig.fontSize,
          ),
      floatingLabelStyle:
          (decorationTheme.floatingLabelStyle ?? theme.textTheme.bodyMedium)
              ?.copyWith(color: enabled ? accent : disabledColor),
      hintStyle: (decorationTheme.hintStyle ?? theme.textTheme.bodyMedium)
          ?.copyWith(color: hintColor, fontSize: sizeConfig.fontSize),
      counterText: (showCounter ?? config.showCounter) ? null : '',
      contentPadding: EdgeInsets.symmetric(
        vertical: sizeConfig.verticalPadding,
        horizontal: resolvedType == AppInputType.underline
            ? 0
            : AppDesign.space12,
      ),
    );
  }

  static Widget? _sizedIcon(Widget? icon, double iconSize) => icon == null
      ? null
      : IconTheme.merge(
          data: IconThemeData(size: iconSize),
          child: icon,
        );

  static Color _idleBorderColor(
    ThemeData theme,
    Color? accent, {
    required bool isFilled,
  }) {
    if (isFilled) return Colors.transparent;
    if (accent != null) {
      return accent.withValues(alpha: config.idleBorderOpacity);
    }
    final decorationTheme = theme.inputDecorationTheme;
    return _themedBorderColor(
      decorationTheme.enabledBorder ?? decorationTheme.border,
      theme.colorScheme.outline,
    );
  }

  static Color _focusedBorderColor(ThemeData theme, Color? accent) =>
      accent ??
      _themedBorderColor(
        theme.inputDecorationTheme.focusedBorder,
        theme.colorScheme.primary,
      );

  static Color _fillColor(ThemeData theme, Color? accent) {
    final baseFill =
        theme.inputDecorationTheme.fillColor ?? theme.colorScheme.surface;
    if (accent == null) return baseFill;
    return Color.alphaBlend(
      accent.withValues(alpha: config.fillOpacity),
      baseFill,
    );
  }
}

class _LabelInsideBorder extends OutlineInputBorder {
  const _LabelInsideBorder({super.borderRadius, super.borderSide});

  @override
  bool get isOutline => false;

  // Material restyles the border through these, and each would hand back a plain outline that cuts a gap for the label.
  @override
  _LabelInsideBorder copyWith({
    BorderSide? borderSide,
    BorderRadius? borderRadius,
    double? gapPadding,
  }) => _LabelInsideBorder(
    borderSide: borderSide ?? this.borderSide,
    borderRadius: borderRadius ?? this.borderRadius,
  );

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) =>
      _keep(super.lerpFrom(a, t));

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) => _keep(super.lerpTo(b, t));

  ShapeBorder? _keep(ShapeBorder? border) => border is OutlineInputBorder
      ? copyWith(
          borderSide: border.borderSide,
          borderRadius: border.borderRadius,
        )
      : border;

  /// Drops the label's gap, which Material measures for any labeled border.
  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0.0,
    double gapPercentage = 0.0,
    TextDirection? textDirection,
  }) => super.paint(canvas, rect, textDirection: textDirection);
}

/// Renders [child] as it looks when live, but inert: read-only, not disabled.
class ReadOnlyGate extends StatelessWidget {
  const ReadOnlyGate({super.key, required this.readOnly, required this.child});

  final bool readOnly;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!readOnly) return child;
    return Semantics(
      readOnly: true,
      child: ExcludeFocus(child: IgnorePointer(child: child)),
    );
  }
}
''';

  /// Returns the generated inputTitle template.
  static String inputTitle() => r'''
import 'package:material_ui/material_ui.dart';

import './app_input_style.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';

/// The label of an [AppInputLabelMode.above] field, with its required marker.
class InputTitle extends StatelessWidget {
  const InputTitle({
    super.key,
    required this.label,
    required this.required,
    this.variant,
    this.size,
    this.textAlign = TextAlign.start,
  });

  final String label;
  final bool required;

  /// Null follows [AppInputConfig.defaults].
  final AppVariant? variant;
  final AppSize? size;

  /// Kept in step with the field's own alignment so the label sits over the
  /// text it describes.
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final config = AppInputStyle.config;
    final fontSize = AppInputStyle.configOf(size).fontSize;

    return Text.rich(
      textAlign: textAlign,
      TextSpan(
        text: label,
        style: textTheme.bodyLarge?.copyWith(fontSize: fontSize),
        children: required && config.showRequiredMarker
            ? [
                TextSpan(
                  text: config.requiredMarker,
                  style: textTheme.bodyLarge?.copyWith(
                    color: AppInputStyle.accentOf(context, variant),
                    fontWeight: FontWeight.bold,
                    fontSize: fontSize,
                  ),
                ),
              ]
            : [],
      ),
    );
  }
}

/// Puts a field under its [InputTitle] in [AppInputLabelMode.above]; returns it
/// untouched otherwise.
class InputFieldLayout extends StatelessWidget {
  const InputFieldLayout({
    super.key,
    required this.label,
    required this.required,
    required this.field,
    this.labelMode,
    this.variant,
    this.size,
    this.textAlign = TextAlign.start,
  });

  final String label;
  final bool required;
  final Widget field;

  /// Null follows [AppInputConfig.defaults].
  final AppInputLabelMode? labelMode;
  final AppVariant? variant;
  final AppSize? size;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final config = AppInputStyle.config;
    if ((labelMode ?? config.labelMode) != AppInputLabelMode.above) {
      return field;
    }

    return Column(
      spacing: config.labelGap,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InputTitle(
          label: label,
          required: required,
          variant: variant,
          size: size,
          textAlign: textAlign,
        ),
        field,
      ],
    );
  }
}

/// Makes a control that carries its own selection — a checkbox, a radio group,
/// a chip row — validate like the rest of the family.
class SelectionFormField<T> extends StatelessWidget {
  const SelectionFormField({
    super.key,
    required this.value,
    required this.validator,
    required this.builder,
    this.enabled = true,
    this.autovalidateMode,
  });

  /// The control's current selection, read from the caller on every validate.
  final T value;

  /// Null leaves the control out of validation altogether, and no error line is
  /// ever built.
  final String? Function(T value)? validator;

  final Widget Function(FormFieldState<T> state) builder;
  final bool enabled;

  /// Null follows [AppInputConfig.defaults].
  final AutovalidateMode? autovalidateMode;

  @override
  Widget build(BuildContext context) {
    return FormField<T>(
      initialValue: value,
      enabled: enabled,
      autovalidateMode:
          autovalidateMode ?? AppInputStyle.config.autovalidateMode,
      validator: (_) => validator?.call(value),
      builder: (state) {
        final error = state.errorText;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            builder(state),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: AppDesign.space4),
                child: Text(error, style: AppInputStyle.errorStyle(context)),
              ),
          ],
        );
      },
    );
  }
}
''';

  /// Returns the generated appInputFormat template.
  static String appInputFormat() => r'''
import 'package:flutter/services.dart';

import '../../../core/security/validation_service.dart';

/// Separators the money formatter inserts.
const String moneyGroupSeparator = ',';
const String moneyDecimalSeparator = '.';

/// What a field holds: picks its keyboard, formatters, autofill hints and
/// validation in one go.
enum AppInputFormat {
  /// Free text, unfiltered.
  text,

  /// Free text over several lines — a notes or description box.
  multiline,

  /// A person's name: word capitalisation and name autofill.
  personName,

  /// An email address: lower-cased, no spaces.
  email,

  /// A secret: obscured by default, password autofill.
  password,

  /// A handle: letters, digits, `-` and `_` only.
  username,

  /// A link, no spaces.
  url,

  /// A phone number: digits and the punctuation phone numbers use.
  phone,

  /// A whole number.
  integer,

  /// A number with up to two decimal places.
  decimal,

  /// An amount: decimals plus thousands grouping as you type.
  money,

  /// A card number, grouped `#### #### #### ####`.
  creditCard,

  /// A card expiry, masked `MM/YY`.
  cardExpiry,

  /// A card security code: 3–4 digits.
  cvv;

  /// The keyboard to raise.
  TextInputType get keyboardType => switch (this) {
    AppInputFormat.multiline => TextInputType.multiline,
    AppInputFormat.personName => TextInputType.name,
    AppInputFormat.email => TextInputType.emailAddress,
    AppInputFormat.url => TextInputType.url,
    AppInputFormat.phone => TextInputType.phone,
    AppInputFormat.integer ||
    AppInputFormat.creditCard ||
    AppInputFormat.cardExpiry ||
    AppInputFormat.cvv => TextInputType.number,
    AppInputFormat.decimal || AppInputFormat.money =>
      const TextInputType.numberWithOptions(decimal: true),
    AppInputFormat.text ||
    AppInputFormat.password ||
    AppInputFormat.username => TextInputType.text,
  };

  /// Formatters applied on every keystroke.
  List<TextInputFormatter> get formatters => switch (this) {
    AppInputFormat.email => [_noSpaces, const LowerCaseInputFormatter()],
    AppInputFormat.url => [_noSpaces],
    AppInputFormat.username => [_usernameChars],
    AppInputFormat.phone => [_phoneChars],
    AppInputFormat.integer ||
    AppInputFormat.cvv => [FilteringTextInputFormatter.digitsOnly],
    AppInputFormat.decimal => [const DecimalInputFormatter()],
    AppInputFormat.money => [const MoneyInputFormatter()],
    AppInputFormat.creditCard => [
      const MaskedInputFormatter('#### #### #### ####'),
    ],
    AppInputFormat.cardExpiry => [const MaskedInputFormatter('##/##')],
    _ => const [],
  };

  /// The rule [ValidationService] checks the value against.
  InputType get validationType => switch (this) {
    AppInputFormat.email => InputType.email,
    AppInputFormat.password => InputType.password,
    AppInputFormat.username => InputType.username,
    AppInputFormat.url => InputType.url,
    AppInputFormat.phone => InputType.phone,
    AppInputFormat.creditCard => InputType.creditCard,
    AppInputFormat.cardExpiry => InputType.cardExpiry,
    AppInputFormat.cvv => InputType.cvv,
    AppInputFormat.integer ||
    AppInputFormat.decimal ||
    AppInputFormat.money => InputType.number,
    AppInputFormat.text ||
    AppInputFormat.multiline ||
    AppInputFormat.personName => InputType.text,
  };

  /// Whether the value is hidden until the user asks to see it.
  bool get isObscured => this == AppInputFormat.password;

  /// Whether the field should grow past one line.
  bool get isMultiline => this == AppInputFormat.multiline;

  /// The cap the format carries on its own — the mask's own width for cards and
  /// expiries.
  int? get maxLength => switch (this) {
    AppInputFormat.creditCard => 19,
    AppInputFormat.cardExpiry => 5,
    AppInputFormat.cvv => 4,
    _ => null,
  };

  /// How the keyboard capitalises what is typed.
  TextCapitalization get textCapitalization => switch (this) {
    AppInputFormat.personName => TextCapitalization.words,
    AppInputFormat.multiline => TextCapitalization.sentences,
    _ => TextCapitalization.none,
  };

  /// Hints that let the OS offer a saved value — keychain, address book, or the
  /// card scanner.
  List<String>? get autofillHints => switch (this) {
    AppInputFormat.personName => const [AutofillHints.name],
    AppInputFormat.email => const [AutofillHints.email],
    AppInputFormat.password => const [AutofillHints.password],
    AppInputFormat.username => const [AutofillHints.username],
    AppInputFormat.url => const [AutofillHints.url],
    AppInputFormat.phone => const [AutofillHints.telephoneNumber],
    AppInputFormat.creditCard => const [AutofillHints.creditCardNumber],
    AppInputFormat.cardExpiry => const [AutofillHints.creditCardExpirationDate],
    AppInputFormat.cvv => const [AutofillHints.creditCardSecurityCode],
    _ => null,
  };

  /// The value without this format's punctuation, for an API or `num.parse`.
  String unformat(String value) => switch (this) {
    AppInputFormat.money =>
      value
          .replaceAll(moneyGroupSeparator, '')
          .replaceAll(moneyDecimalSeparator, '.'),
    AppInputFormat.creditCard ||
    AppInputFormat.cardExpiry ||
    AppInputFormat.cvv => _digitsOnly(value),
    AppInputFormat.phone => value.replaceAll(RegExp(r'[^\d+]'), ''),
    _ => value,
  };

  /// The format a bare [TextInputType] implies — the bridge for fields written
  /// as `keyboardType:` before formats existed.
  static AppInputFormat? forKeyboardType(TextInputType? keyboardType) {
    if (keyboardType == null) return null;
    if (keyboardType == TextInputType.emailAddress) return AppInputFormat.email;
    if (keyboardType == TextInputType.phone) return AppInputFormat.phone;
    if (keyboardType == TextInputType.url) return AppInputFormat.url;
    if (keyboardType == TextInputType.name) return AppInputFormat.personName;
    if (keyboardType == TextInputType.multiline) {
      return AppInputFormat.multiline;
    }
    if (keyboardType == TextInputType.number) return AppInputFormat.integer;
    if (keyboardType == const TextInputType.numberWithOptions(decimal: true)) {
      return AppInputFormat.decimal;
    }
    return null;
  }
}

/// Keeps a decimal number well-formed as it is typed: digits, one [separator],
/// at most [decimalDigits] after it.
class DecimalInputFormatter extends TextInputFormatter {
  const DecimalInputFormatter({
    this.decimalDigits = 2,
    this.allowNegative = false,
    this.separator = moneyDecimalSeparator,
  });

  final int decimalDigits;
  final bool allowNegative;
  final String separator;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;

    // A 1:1 replacement, so the selection offsets stay valid.
    final text = newValue.text.replaceAll(RegExp(r'[.,]'), separator);
    final sign = allowNegative ? '-?' : '';
    final tail = decimalDigits > 0
        ? '(${RegExp.escape(separator)}\\d{0,$decimalDigits})?'
        : '';

    if (!RegExp('^$sign\\d*$tail\$').hasMatch(text)) return oldValue;
    return newValue.copyWith(text: text);
  }
}

/// Groups an amount as it is typed (`1234.5` → `1,234.5`), keeping the caret in
/// place.
class MoneyInputFormatter extends TextInputFormatter {
  const MoneyInputFormatter({
    this.decimalDigits = 2,
    this.allowNegative = false,
    this.maxIntegerDigits = 12,
    this.groupSeparator = moneyGroupSeparator,
    this.decimalSeparator = moneyDecimalSeparator,
  });

  final int decimalDigits;
  final bool allowNegative;
  final int maxIntegerDigits;
  final String groupSeparator;
  final String decimalSeparator;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;

    final trailingDigits = _digitsAfterCaret(newValue);

    final negative = allowNegative && newValue.text.startsWith('-');
    final stripped = newValue.text.replaceAll(groupSeparator, '');
    final split = decimalDigits > 0 ? stripped.indexOf(decimalSeparator) : -1;

    var whole = _digitsOnly(
      split == -1 ? stripped : stripped.substring(0, split),
    );
    var fraction = split == -1
        ? ''
        : _digitsOnly(stripped.substring(split + 1));

    if (whole.length > 1) {
      whole = whole.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    }
    if (whole.length > maxIntegerDigits) {
      whole = whole.substring(0, maxIntegerDigits);
    }
    if (fraction.length > decimalDigits) {
      fraction = fraction.substring(0, decimalDigits);
    }

    final buffer = StringBuffer(negative ? '-' : '')
      ..write(_group(whole, groupSeparator));
    if (split != -1) {
      buffer
        ..write(decimalSeparator)
        ..write(fraction);
    }

    final text = buffer.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: _offsetLeaving(text, trailingDigits),
      ),
    );
  }
}

/// Fills in punctuation as the user types: `#` is a digit slot, anything else
/// is a literal.
class MaskedInputFormatter extends TextInputFormatter {
  const MaskedInputFormatter(this.mask, {this.slot = '#'});

  final String mask;
  final String slot;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final trailingDigits = _digitsAfterCaret(newValue);
    final slots = slot.allMatches(mask).length;

    var digits = _digitsOnly(newValue.text);
    if (digits.length > slots) digits = digits.substring(0, slots);

    final buffer = StringBuffer();
    var next = 0;
    for (var i = 0; i < mask.length && next < digits.length; i++) {
      buffer.write(mask[i] == slot ? digits[next++] : mask[i]);
    }

    final text = buffer.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: _offsetLeaving(text, trailingDigits),
      ),
    );
  }
}

/// Lower-cases as the user types — emails and handles are case-insensitive, so
/// a capital from the keyboard's auto-shift shouldn't reach your API.
class LowerCaseInputFormatter extends TextInputFormatter {
  const LowerCaseInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.toLowerCase();
    // A few scripts change length when cased, which would invalidate the selection.
    return text.length == newValue.text.length
        ? newValue.copyWith(text: text)
        : newValue;
  }
}

/// Upper-cases as the user types — coupon codes, plates, reference numbers.
class UpperCaseInputFormatter extends TextInputFormatter {
  const UpperCaseInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.toUpperCase();
    return text.length == newValue.text.length
        ? newValue.copyWith(text: text)
        : newValue;
  }
}

final _noSpaces = FilteringTextInputFormatter.deny(RegExp(r'\s'));
final _usernameChars = FilteringTextInputFormatter.allow(
  RegExp(r'[a-zA-Z0-9_-]'),
);
final _phoneChars = FilteringTextInputFormatter.allow(RegExp(r'[\d()+\- ]'));
final _nonDigits = RegExp(r'\D');
final _digit = RegExp(r'\d');

String _digitsOnly(String value) => value.replaceAll(_nonDigits, '');

String _group(String digits, String separator) {
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i != 0 && (digits.length - i) % 3 == 0) buffer.write(separator);
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

int _digitsAfterCaret(TextEditingValue value) {
  final caret = value.selection.end;
  if (caret < 0 || caret > value.text.length) return 0;
  return _digitsOnly(value.text.substring(caret)).length;
}

int _offsetLeaving(String text, int digits) {
  if (digits <= 0) return text.length;
  var seen = 0;
  for (var i = text.length - 1; i >= 0; i--) {
    if (_digit.hasMatch(text[i])) {
      seen++;
      if (seen == digits) return i;
    }
  }
  return 0;
}
''';

  /// Returns the generated appInput template.
  static String appInput() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_input_format.dart';
import './app_input_style.dart';
import './input_title.dart';
import '../../../core/security/validation_service.dart';

/// A labeled text field.
class AppInput extends StatefulWidget {
  const AppInput({
    super.key,
    required this.label,
    this.format = AppInputFormat.text,
    this.controller,
    this.initialValue,
    this.hint,
    this.required = false,
    this.enabled = true,
    this.readOnly = false,
    this.autoFocus = false,
    this.focusNode,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.showCounter,
    this.obscureText,
    this.showPasswordToggle = true,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization,
    this.inputFormatters,
    this.autofillHints,
    this.prefixIcon,
    this.suffixIcon,
    this.validator,
    this.autovalidateMode,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.textAlign = TextAlign.start,
    this.labelMode,
    this.variant,
    this.type,
    this.shape,
    this.size,
  });

  final String label;

  /// What the field holds.
  final AppInputFormat format;

  final TextEditingController? controller;

  /// Seeds the field.
  final String? initialValue;

  final String? hint;

  /// Marks the label with an asterisk and rejects an empty value.
  final bool required;

  /// A disabled field is greyed out and cannot be focused.
  final bool enabled;

  /// Styled normally but not editable.
  final bool readOnly;

  final bool autoFocus;
  final FocusNode? focusNode;

  /// Lines shown.
  final int? maxLines;
  final int? minLines;

  /// Character cap.
  final int? maxLength;

  /// Whether [maxLength] shows its counter.
  final bool? showCounter;

  /// Hides the value.
  final bool? obscureText;

  /// Shows the reveal eye on an obscured field, unless [suffixIcon] is set.
  final bool showPasswordToggle;

  /// Overrides [AppInputFormat.keyboardType].
  final TextInputType? keyboardType;

  final TextInputAction? textInputAction;

  /// Overrides [AppInputFormat.textCapitalization].
  final TextCapitalization? textCapitalization;

  /// Replaces [AppInputFormat.formatters].
  final List<TextInputFormatter>? inputFormatters;

  /// Overrides [AppInputFormat.autofillHints].
  final List<String>? autofillHints;

  final Widget? prefixIcon;
  final Widget? suffixIcon;

  /// Replaces the built-in rule entirely.
  final String? Function(String? value)? validator;

  /// When the field validates itself.
  final AutovalidateMode? autovalidateMode;

  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;

  /// Alignment of the typed value and the hint.
  final TextAlign textAlign;

  /// Where this field's label goes.
  final AppInputLabelMode? labelMode;

  /// Null follows [AppInputConfig.defaults].
  final AppVariant? variant;
  final AppInputType? type;
  final AppShape? shape;
  final AppSize? size;

  /// The default rule when no [validator] is given: required, then the format's
  /// check.
  static String? validate(
    String? value, {
    AppInputFormat format = AppInputFormat.text,
    bool required = false,
  }) {
    final text = value ?? '';
    if (required && text.trim().isEmpty) {
      return AppInputStyle.config.requiredMessage;
    }
    if (text.isEmpty) return null;

    final result = ValidationService.validate(
      format.unformat(text),
      inputType: format.validationType,
    );
    return result.isValid ? null : result.error;
  }

  @override
  State<AppInput> createState() => _AppInputState();
}

class _AppInputState extends State<AppInput> {
  late bool _obscured;

  AppInputFormat get _format => widget.format != AppInputFormat.text
      ? widget.format
      : AppInputFormat.forKeyboardType(widget.keyboardType) ??
            AppInputFormat.text;

  bool get _obscurable => widget.obscureText ?? _format.isObscured;

  AppInputLabelMode get _labelMode =>
      widget.labelMode ?? AppInputStyle.config.labelMode;

  @override
  void initState() {
    super.initState();
    _obscured = _obscurable;

    final controller = widget.controller;
    if (controller != null &&
        controller.text.isEmpty &&
        widget.initialValue != null) {
      controller.text = widget.initialValue!;
    }
  }

  @override
  void didUpdateWidget(AppInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.obscureText != oldWidget.obscureText ||
        widget.format != oldWidget.format) {
      _obscured = _obscurable;
    }
  }

  int? get _maxLines {
    if (_obscured) return 1;
    if (_format.isMultiline && widget.maxLines == 1) return 5;
    return widget.maxLines;
  }

  Widget? get _suffixIcon {
    if (widget.suffixIcon != null) return widget.suffixIcon;
    if (!_obscurable || !widget.showPasswordToggle) return null;
    return IconButton(
      onPressed: () {
        HapticFeedback.selectionClick();
        setState(() => _obscured = !_obscured);
      },
      tooltip: _obscured ? 'Show' : 'Hide',
      icon: Icon(
        _obscured ? Icons.visibility_off_outlined : Icons.visibility_outlined,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final format = _format;
    final accent = AppInputStyle.accentOf(context, widget.variant);

    final field = TextFormField(
      controller: widget.controller,
      initialValue: widget.controller == null ? widget.initialValue : null,
      focusNode: widget.focusNode,
      autofocus: widget.autoFocus,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      obscureText: _obscured,
      maxLines: _maxLines,
      minLines: widget.minLines,
      maxLength: widget.maxLength ?? format.maxLength,
      keyboardType: widget.keyboardType ?? format.keyboardType,
      textInputAction: widget.textInputAction,
      textCapitalization:
          widget.textCapitalization ?? format.textCapitalization,
      textAlign: widget.textAlign,
      inputFormatters: widget.inputFormatters ?? format.formatters,
      autofillHints: widget.autofillHints ?? format.autofillHints,
      autovalidateMode:
          widget.autovalidateMode ?? AppInputStyle.config.autovalidateMode,
      validator:
          widget.validator ??
          (value) => AppInput.validate(
            value,
            format: format,
            required: widget.required,
          ),
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onSubmitted,
      onTap: widget.onTap,
      // Flush with the field, not at the indent Flutter puts it.
      errorBuilder: (context, error) =>
          AppInputStyle.decorationError(context, error, type: widget.type),
      cursorColor: accent,
      style: AppInputStyle.valueStyle(
        context,
        size: widget.size,
        variant: widget.variant,
        enabled: widget.enabled,
      ),
      decoration: AppInputStyle.decoration(
        context,
        variant: widget.variant,
        type: widget.type,
        shape: widget.shape,
        size: widget.size,
        label: widget.label,
        labelMode: _labelMode,
        required: widget.required,
        hint: widget.hint,
        enabled: widget.enabled,
        showCounter: widget.showCounter,
        alignLabelWithHint: _maxLines != 1,
        prefixIcon: widget.prefixIcon,
        suffixIcon: _suffixIcon,
      ),
    );

    return InputFieldLayout(
      label: widget.label,
      required: widget.required,
      labelMode: _labelMode,
      variant: widget.variant,
      size: widget.size,
      textAlign: widget.textAlign,
      field: widget.readOnly && widget.onTap == null
          ? IgnorePointer(child: field)
          : field,
    );
  }
}
''';

  /// Returns the generated cupertinoPickerSheet template.
  static String cupertinoPickerSheet() => r'''
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';

/// The iOS convention for a wheel picker: a Cancel / Done bar above the wheel,
/// on a sheet the caller pops with whatever the wheel was showing.
class CupertinoPickerSheet extends StatelessWidget {
  const CupertinoPickerSheet({
    super.key,
    required this.child,
    required this.accent,
    required this.onCancel,
    required this.onDone,
    this.wheelHeight = _defaultWheelHeight,
  });

  /// The wheel itself — a [CupertinoDatePicker] or a [CupertinoPicker].
  final Widget child;

  /// Colors the confirm action.
  final Color accent;

  /// Dismiss without a value.
  final VoidCallback onCancel;

  /// Confirm.
  final VoidCallback onDone;

  /// A wheel is not laid out from its content, so it needs a height.
  final double wheelHeight;

  static const double _defaultWheelHeight = 216;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final localizations = MaterialLocalizations.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDesign.radius24),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CupertinoButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    onCancel();
                  },
                  child: Text(
                    localizations.cancelButtonLabel,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                CupertinoButton(
                  onPressed: onDone,
                  child: Text(
                    localizations.okButtonLabel,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            Divider(height: 1, color: theme.colorScheme.outlineVariant),
            SizedBox(
              height: wheelHeight,
              child: MediaQuery(
                // The wheel has a fixed height, so a large text scale would clip its rows.
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.noScaling,
                  alwaysUse24HourFormat: true,
                ),
                child: CupertinoTheme(
                  // The wheel paints its labels from the Cupertino theme: without this they stay dark in dark mode.
                  data: CupertinoThemeData(
                    brightness: theme.brightness,
                    primaryColor: accent,
                  ),
                  child: child,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
''';

  /// Returns the generated dateInput template.
  static String dateInput() => r'''
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_input_style.dart';
import './cupertino_picker_sheet.dart';
import './input_title.dart';
import '../../../core/utils/extensions.dart';

/// A read-only field that opens whichever date picker its platform is used to:
/// the Material calendar dialog on Android, the iOS wheel in a bottom sheet
/// anywhere else.
class AppDateInput extends StatefulWidget {
  const AppDateInput({
    super.key,
    this.controller,
    required this.label,
    this.hint,
    this.initialValue,
    this.enabled = true,
    this.readOnly = false,
    this.prefixIcon,
    this.suffixIcon,
    this.focusNode,
    this.autoFocus = false,
    this.required = false,
    this.validator,
    this.autovalidateMode,
    this.labelMode,
    this.variant,
    this.type,
    this.shape,
    this.size,
    this.textAlign = TextAlign.start,
    this.onChanged,
  });

  /// Optional external controller — pass one to read or clear the date from
  /// outside.
  final TextEditingController? controller;
  final String label;
  final String? hint;
  final DateTime? initialValue;

  /// A disabled field is greyed out and opens nothing.
  final bool enabled;

  /// Styled normally but opens no picker — for a date that is displayed rather
  /// than chosen.
  final bool readOnly;

  final Widget? prefixIcon;

  /// Defaults to a calendar, so the field reads as a picker.
  final Widget? suffixIcon;
  final FocusNode? focusNode;
  final bool autoFocus;

  /// Marks the label, and — unless [validator] replaces the rule — rejects an
  /// empty field when the form validates.
  final bool required;

  /// Replaces the built-in rule entirely.
  final String? Function(String? value)? validator;

  /// When the field validates itself.
  final AutovalidateMode? autovalidateMode;

  /// Null follows [AppInputConfig.defaults].
  final AppInputLabelMode? labelMode;
  final AppVariant? variant;
  final AppInputType? type;
  final AppShape? shape;
  final AppSize? size;

  /// Alignment of the displayed date and the hint.
  final TextAlign textAlign;

  /// Fires with the picked date.
  final ValueChanged<DateTime>? onChanged;

  /// The rule applied when no [validator] is given: a required field has to
  /// hold a date.
  static String? validate(String? value, {bool required = false}) =>
      required && (value == null || value.trim().isEmpty)
      ? AppInputStyle.config.requiredMessage
      : null;

  @override
  State<AppDateInput> createState() => _AppDateInputState();
}

class _AppDateInputState extends State<AppDateInput> {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController();

  late final bool _ownsController = widget.controller == null;

  DateTime _lastSelectedDate = DateTime.now();

  static final DateTime _firstDate = DateTime.now().subtract(
    const Duration(days: 365 * 100),
  );
  static final DateTime _lastDate = DateTime.now().add(
    const Duration(days: 365 * 100),
  );

  @override
  void initState() {
    super.initState();
    if (widget.initialValue != null) {
      _lastSelectedDate = widget.initialValue!;
      if (_controller.text.isEmpty) {
        _controller.text = widget.initialValue!.formattedDate;
      }
    }
  }

  @override
  void dispose() {
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    HapticFeedback.selectionClick();
    // Chosen before any await, so the context is never carried across the gap.
    final picker = Platform.isAndroid
        ? _showMaterialPicker(context)
        : _showCupertinoPicker(context);

    final picked = await picker;
    if (picked == null || !mounted) return;

    HapticFeedback.selectionClick();
    setState(() {
      _lastSelectedDate = picked;
      _controller.text = picked.formattedDate;
    });
    widget.onChanged?.call(picked);
  }

  Future<DateTime?> _showMaterialPicker(BuildContext context) {
    return showDatePicker(
      context: context,
      initialDate: _lastSelectedDate,
      firstDate: _firstDate,
      lastDate: _lastDate,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.noScaling,
            alwaysUse24HourFormat: true,
          ),
          child: child!,
        );
      },
    );
  }

  Future<DateTime?> _showCupertinoPicker(BuildContext context) {
    final accent = AppInputStyle.accentOf(context, widget.variant);

    // The wheel reports every date it rolls past; only the one showing on Done counts.
    var pending = _lastSelectedDate;

    return showModalBottomSheet<DateTime>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => CupertinoPickerSheet(
        accent: accent,
        onCancel: () => Navigator.pop(sheetContext),
        onDone: () => Navigator.pop(sheetContext, pending),
        child: CupertinoDatePicker(
          mode: CupertinoDatePickerMode.date,
          initialDateTime: _lastSelectedDate,
          minimumDate: _firstDate,
          maximumDate: _lastDate,
          onDateTimeChanged: (value) => pending = value,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppInputStyle.accentOf(context, widget.variant);

    return InputFieldLayout(
      label: widget.label,
      required: widget.required,
      labelMode: widget.labelMode,
      variant: widget.variant,
      size: widget.size,
      textAlign: widget.textAlign,
      field: TextFormField(
        onTap: widget.readOnly ? null : () => _selectDate(context),
        focusNode: widget.focusNode,
        autofocus: widget.autoFocus,
        enabled: widget.enabled,
        readOnly: true,
        controller: _controller,
        autovalidateMode:
            widget.autovalidateMode ?? AppInputStyle.config.autovalidateMode,
        validator:
            widget.validator ??
            (value) => AppDateInput.validate(value, required: widget.required),
        errorBuilder: (context, error) =>
            AppInputStyle.decorationError(context, error, type: widget.type),
        style: AppInputStyle.valueStyle(
          context,
          size: widget.size,
          variant: widget.variant,
          enabled: widget.enabled,
        ),
        textAlign: widget.textAlign,
        cursorColor: accent,
        decoration: AppInputStyle.decoration(
          context,
          variant: widget.variant,
          type: widget.type,
          shape: widget.shape,
          size: widget.size,
          label: widget.label,
          labelMode: widget.labelMode,
          required: widget.required,
          hint: widget.hint,
          enabled: widget.enabled,
          prefixIcon: widget.prefixIcon,
          suffixIcon:
              widget.suffixIcon ?? const Icon(Icons.calendar_today_outlined),
        ),
      ),
    );
  }
}
''';

  /// Returns the generated timeInput template.
  static String timeInput() => r'''
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_input_style.dart';
import './cupertino_picker_sheet.dart';
import './input_title.dart';
import '../../../core/utils/extensions.dart';

/// A read-only field that opens whichever time picker its platform is used to:
/// the Material clock dialog on Android, the iOS wheel in a bottom sheet
/// anywhere else.
class AppTimeInput extends StatefulWidget {
  const AppTimeInput({
    super.key,
    this.controller,
    required this.label,
    this.hint,
    this.initialValue,
    this.enabled = true,
    this.readOnly = false,
    this.prefixIcon,
    this.suffixIcon,
    this.focusNode,
    this.autoFocus = false,
    this.required = false,
    this.validator,
    this.autovalidateMode,
    this.labelMode,
    this.variant,
    this.type,
    this.shape,
    this.size,
    this.textAlign = TextAlign.start,
    this.onChanged,
  });

  /// Optional external controller — pass one to read or clear the time from
  /// outside.
  final TextEditingController? controller;
  final String label;
  final String? hint;
  final TimeOfDay? initialValue;

  /// A disabled field is greyed out and opens nothing.
  final bool enabled;

  /// Styled normally but opens no picker — for a time that is displayed rather
  /// than chosen.
  final bool readOnly;

  final Widget? prefixIcon;

  /// Defaults to a clock, so the field reads as a picker.
  final Widget? suffixIcon;
  final FocusNode? focusNode;
  final bool autoFocus;

  /// Marks the label, and — unless [validator] replaces the rule — rejects an
  /// empty field when the form validates.
  final bool required;

  /// Replaces the built-in rule entirely.
  final String? Function(String? value)? validator;

  /// When the field validates itself.
  final AutovalidateMode? autovalidateMode;

  /// Null follows [AppInputConfig.defaults].
  final AppInputLabelMode? labelMode;
  final AppVariant? variant;
  final AppInputType? type;
  final AppShape? shape;
  final AppSize? size;

  /// Alignment of the displayed time and the hint.
  final TextAlign textAlign;

  /// Fires with the picked time.
  final ValueChanged<TimeOfDay>? onChanged;

  /// The rule applied when no [validator] is given: a required field has to
  /// hold a time.
  static String? validate(String? value, {bool required = false}) =>
      required && (value == null || value.trim().isEmpty)
      ? AppInputStyle.config.requiredMessage
      : null;

  @override
  State<AppTimeInput> createState() => _AppTimeInputState();
}

class _AppTimeInputState extends State<AppTimeInput> {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController();

  late final bool _ownsController = widget.controller == null;

  TimeOfDay _lastSelectedTime = TimeOfDay.now();

  @override
  void initState() {
    super.initState();
    if (widget.initialValue != null) {
      _lastSelectedTime = widget.initialValue!;
      if (_controller.text.isEmpty) {
        _controller.text = widget.initialValue!.formattedTime;
      }
    }
  }

  @override
  void dispose() {
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  Future<void> _selectTime(BuildContext context) async {
    HapticFeedback.selectionClick();
    // Chosen before any await, so the context is never carried across the gap.
    final picker = Platform.isAndroid
        ? _showMaterialPicker(context)
        : _showCupertinoPicker(context);

    final picked = await picker;
    if (picked == null || !mounted) return;

    HapticFeedback.selectionClick();
    setState(() {
      _lastSelectedTime = picked;
      _controller.text = picked.formattedTime;
    });
    widget.onChanged?.call(picked);
  }

  Future<TimeOfDay?> _showMaterialPicker(BuildContext context) {
    return showTimePicker(
      context: context,
      initialTime: _lastSelectedTime,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.noScaling,
            alwaysUse24HourFormat: true,
          ),
          child: child!,
        );
      },
    );
  }

  Future<TimeOfDay?> _showCupertinoPicker(BuildContext context) {
    final accent = AppInputStyle.accentOf(context, widget.variant);

    // The wheel reports every time it rolls past; only the one showing on Done counts.
    var pending = _lastSelectedTime;

    return showModalBottomSheet<TimeOfDay>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => CupertinoPickerSheet(
        accent: accent,
        onCancel: () => Navigator.pop(sheetContext),
        onDone: () => Navigator.pop(sheetContext, pending),
        child: CupertinoDatePicker(
          mode: CupertinoDatePickerMode.time,
          // The wheel only works in DateTime; only the time is read back.
          initialDateTime: _lastSelectedTime.onDate(DateTime.now()),
          use24hFormat: true,
          onDateTimeChanged: (value) => pending = TimeOfDay.fromDateTime(value),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppInputStyle.accentOf(context, widget.variant);

    return InputFieldLayout(
      label: widget.label,
      required: widget.required,
      labelMode: widget.labelMode,
      variant: widget.variant,
      size: widget.size,
      textAlign: widget.textAlign,
      field: TextFormField(
        onTap: widget.readOnly ? null : () => _selectTime(context),
        focusNode: widget.focusNode,
        autofocus: widget.autoFocus,
        enabled: widget.enabled,
        readOnly: true,
        controller: _controller,
        autovalidateMode:
            widget.autovalidateMode ?? AppInputStyle.config.autovalidateMode,
        validator:
            widget.validator ??
            (value) => AppTimeInput.validate(value, required: widget.required),
        errorBuilder: (context, error) =>
            AppInputStyle.decorationError(context, error, type: widget.type),
        style: AppInputStyle.valueStyle(
          context,
          size: widget.size,
          variant: widget.variant,
          enabled: widget.enabled,
        ),
        textAlign: widget.textAlign,
        cursorColor: accent,
        decoration: AppInputStyle.decoration(
          context,
          variant: widget.variant,
          type: widget.type,
          shape: widget.shape,
          size: widget.size,
          label: widget.label,
          labelMode: widget.labelMode,
          required: widget.required,
          hint: widget.hint,
          enabled: widget.enabled,
          prefixIcon: widget.prefixIcon,
          suffixIcon: widget.suffixIcon ?? const Icon(Icons.schedule_outlined),
        ),
      ),
    );
  }
}
''';

  /// Returns the generated searchPickerSheet template.
  static String searchPickerSheet() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_input_style.dart';
import './app_search_field.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';

/// A bottom sheet that picks one row out of a long list, with a search field
/// pinned above it.
class SearchPickerSheet<T> extends StatefulWidget {
  /// Creates the sheet.
  const SearchPickerSheet({
    super.key,
    required this.title,
    required this.items,
    required this.idOf,
    required this.labelOf,
    this.selectedId,
    this.selectedIds = const [],
    this.multiSelect = false,
    this.maxSelected,
    this.doneLabel = 'Done',
    this.searchHint = 'Search',
    this.leadingOf,
    this.trailingLabelOf,
    this.filter,
    this.emptyLabel = 'Nothing matches that search',
    this.variant,
  });

  /// Heading over the search field.
  final String title;

  /// Rows to choose from.
  final List<T> items;

  /// Extracts the id used to mark the current selection.
  final String Function(T item) idOf;

  /// Extracts the row's display text — and, unless [matches] says otherwise,
  /// the text the query is compared against.
  final String Function(T item) labelOf;

  /// The row to mark as current and to open the list scrolled to.
  final String? selectedId;

  /// The rows already ticked, when [multiSelect].
  final List<String> selectedIds;

  /// Puts a checkbox on every row and a Done button under the list.
  final bool multiSelect;

  /// Ceiling on how many may be ticked.
  final int? maxSelected;

  /// Copy on the confirm button.
  final String doneLabel;

  /// Placeholder in the search field.
  final String searchHint;

  /// Optional leading widget per row — a flag, an avatar, an icon.
  final Widget Function(T item)? leadingOf;

  /// Optional dimmed text at the end of a row, for a secondary value like a
  /// calling code.
  final String Function(T item)? trailingLabelOf;

  /// Replaces the default filter, which is a case-insensitive `contains` over
  /// [labelOf].
  final List<T> Function(List<T> items, String query)? filter;

  /// Shown in place of the list when nothing matches.
  final String emptyLabel;

  /// Null follows [AppInputConfig.defaults].
  final AppVariant? variant;

  /// Opens the sheet and resolves to the picked item, or null if dismissed.
  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    required List<T> items,
    required String Function(T item) idOf,
    required String Function(T item) labelOf,
    String? selectedId,
    String searchHint = 'Search',
    Widget Function(T item)? leadingOf,
    String Function(T item)? trailingLabelOf,
    List<T> Function(List<T> items, String query)? filter,
    String emptyLabel = 'Nothing matches that search',
    AppVariant? variant,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SearchPickerSheet<T>(
        title: title,
        items: items,
        idOf: idOf,
        labelOf: labelOf,
        selectedId: selectedId,
        searchHint: searchHint,
        leadingOf: leadingOf,
        trailingLabelOf: trailingLabelOf,
        filter: filter,
        emptyLabel: emptyLabel,
        variant: variant,
      ),
    );
  }

  /// Opens the sheet in multi-select mode and resolves to everything ticked
  /// when Done was tapped, or null if it was dismissed.
  static Future<List<T>?> showMulti<T>(
    BuildContext context, {
    required String title,
    required List<T> items,
    required String Function(T item) idOf,
    required String Function(T item) labelOf,
    List<String> selectedIds = const [],
    int? maxSelected,
    String doneLabel = 'Done',
    String searchHint = 'Search',
    Widget Function(T item)? leadingOf,
    String Function(T item)? trailingLabelOf,
    List<T> Function(List<T> items, String query)? filter,
    String emptyLabel = 'Nothing matches that search',
    AppVariant? variant,
  }) {
    return showModalBottomSheet<List<T>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SearchPickerSheet<T>(
        title: title,
        items: items,
        idOf: idOf,
        labelOf: labelOf,
        selectedIds: selectedIds,
        multiSelect: true,
        maxSelected: maxSelected,
        doneLabel: doneLabel,
        searchHint: searchHint,
        leadingOf: leadingOf,
        trailingLabelOf: trailingLabelOf,
        filter: filter,
        emptyLabel: emptyLabel,
        variant: variant,
      ),
    );
  }

  @override
  State<SearchPickerSheet<T>> createState() => _SearchPickerSheetState<T>();
}

class _SearchPickerSheetState<T> extends State<SearchPickerSheet<T>> {
  late final ScrollController _scrollController = ScrollController(
    initialScrollOffset: _initialOffset,
  );
  String _query = '';

  late final Set<String> _picked = {...widget.selectedIds};

  double get _initialOffset {
    final selectedId =
        widget.selectedId ??
        (widget.selectedIds.isEmpty ? null : widget.selectedIds.first);
    if (selectedId == null) return 0;
    final index = widget.items.indexWhere(
      (item) => widget.idOf(item) == selectedId,
    );
    return index <= 0 ? 0 : index * _rowHeight;
  }

  bool get _atLimit =>
      widget.maxSelected != null && _picked.length >= widget.maxSelected!;

  List<T> get _pickedItems => [
    for (final item in widget.items)
      if (_picked.contains(widget.idOf(item))) item,
  ];

  void _toggle(String id) {
    HapticFeedback.selectionClick();
    setState(() {
      if (!_picked.remove(id)) _picked.add(id);
    });
  }

  List<T> get _filtered {
    final filter = widget.filter;
    if (filter != null) return filter(widget.items, _query);

    final searchText = _query.trim().toLowerCase();
    if (searchText.isEmpty) return widget.items;
    return [
      for (final item in widget.items)
        if (widget.labelOf(item).toLowerCase().contains(searchText)) item,
    ];
  }

  void _onQueryChanged(String query) {
    setState(() => _query = query);
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final mediaQuery = MediaQuery.of(context);
    final accent = AppInputStyle.accentOf(context, widget.variant);

    return Padding(
      padding: EdgeInsets.only(bottom: mediaQuery.viewInsets.bottom),
      child: Material(
        color: theme.colorScheme.surface,
        clipBehavior: Clip.antiAlias,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDesign.radius24),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: mediaQuery.size.height * _maxHeightFactor,
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _header(theme),
                Divider(height: 1, color: theme.colorScheme.outlineVariant),
                Flexible(child: _results(theme, accent)),
                if (widget.multiSelect) _confirmBar(theme, accent),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(ThemeData theme) => Padding(
    padding: AppDesign.padding16,
    child: Column(
      children: [
        Text(
          widget.title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppDesign.space12),
        AppSearchField(
          hint: widget.searchHint,
          autofocus: true,
          variant: widget.variant,
          onChanged: _onQueryChanged,
        ),
      ],
    ),
  );

  Widget _results(ThemeData theme, Color accent) {
    final matches = _filtered;
    if (matches.isEmpty) return _emptyMessage(theme);
    return ListView.builder(
      controller: _scrollController,
      itemExtent: _rowHeight,
      padding: EdgeInsets.zero,
      itemCount: matches.length,
      itemBuilder: (context, index) => _row(matches[index], theme, accent),
    );
  }

  Widget _emptyMessage(ThemeData theme) => Padding(
    padding: AppDesign.padding24,
    child: Text(
      widget.emptyLabel,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    ),
  );

  Widget _row(T item, ThemeData theme, Color accent) {
    final id = widget.idOf(item);
    final isSelected = widget.multiSelect
        ? _picked.contains(id)
        : id == widget.selectedId;
    final canTap = !widget.multiSelect || isSelected || !_atLimit;

    return ListTile(
      enabled: canTap,
      selected: isSelected,
      selectedColor: accent,
      leading: widget.leadingOf?.call(item),
      title: Text(
        widget.labelOf(item),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: isSelected ? const TextStyle(fontWeight: FontWeight.bold) : null,
      ),
      trailing: _rowTrailing(
        theme: theme,
        accent: accent,
        trailingLabel: widget.trailingLabelOf?.call(item),
        selected: isSelected,
        enabled: canTap,
        id: id,
      ),
      onTap: canTap ? () => _pick(item) : null,
    );
  }

  void _pick(T item) {
    if (widget.multiSelect) {
      _toggle(widget.idOf(item));
      return;
    }
    HapticFeedback.selectionClick();
    Navigator.pop(context, item);
  }

  Widget? _rowTrailing({
    required ThemeData theme,
    required Color accent,
    required String? trailingLabel,
    required bool selected,
    required bool enabled,
    required String id,
  }) {
    final label = trailingLabel == null
        ? null
        : Text(
            trailingLabel,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: selected ? accent : theme.colorScheme.onSurfaceVariant,
            ),
          );

    if (!widget.multiSelect) return label;

    final checkbox = Checkbox(
      value: selected,
      activeColor: accent,
      onChanged: enabled ? (_) => _toggle(id) : null,
    );

    if (label == null) return checkbox;
    return Row(mainAxisSize: MainAxisSize.min, children: [label, checkbox]);
  }

  Widget _confirmBar(ThemeData theme, Color accent) {
    final max = widget.maxSelected;
    return Container(
      padding: AppDesign.padding16,
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        spacing: AppDesign.space12,
        children: [
          Expanded(
            child: Text(
              max == null
                  ? '${_picked.length} selected'
                  : '${_picked.length} of $max selected',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: accent),
            onPressed: () {
              HapticFeedback.selectionClick();
              Navigator.pop(context, _pickedItems);
            },
            child: Text(widget.doneLabel),
          ),
        ],
      ),
    );
  }
}

const double _rowHeight = 56;

const double _maxHeightFactor = 0.85;
''';

  /// Returns the generated appDropdown template.
  static String appDropdown() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_input_style.dart';
import './input_title.dart';
import './search_picker_sheet.dart';
import '../../../core/constants/app_design.dart';

// Usage with a model:
//  AppDropdownInput<CategoryModel>(
//     label: 'Category',
//     items: categories,
//     selectedId: _selectedCategoryId,
//     idOf: (item) => item.id,
//     labelOf: (item) => item.name,
//     onChanged: (id) => setState(() => _selectedCategoryId = id),
//  )
class AppDropdownInput<T> extends StatelessWidget {
  const AppDropdownInput({
    super.key,
    required this.label,
    required this.items,
    required this.idOf,
    required this.labelOf,
    this.onChanged,
    this.onSelected,
    this.onCleared,
    this.selectedId,
    this.hint = 'Select an option',
    this.enabled = true,
    this.required = false,
    this.validator,
    this.autovalidateMode,
    this.searchable,
    this.searchHint = 'Search',
    this.searchTitle,
    this.leadingOf,
    this.trailingLabelOf,
    this.filter,
    this.emptyLabel,
    this.prefixIcon,
    this.suffixIcon,
    this.labelMode,
    this.variant,
    this.type,
    this.shape,
    this.size,
    this.textAlign = TextAlign.start,
    this.readOnly = false,
  });

  final String label;
  final List<T> items;

  /// Extract the id from an item — always a String, used as the dropdown value.
  final String Function(T item) idOf;

  /// Extract the display label from an item.
  final String Function(T item) labelOf;

  /// Called with the selected id when the user picks an option.
  final ValueChanged<String>? onChanged;

  /// Called with the item itself, alongside [onChanged] or in its place.
  final ValueChanged<T>? onSelected;

  /// Called when the user clears the field.
  final VoidCallback? onCleared;

  final String? selectedId;
  final String hint;
  final bool enabled;

  /// Shows the selection at full strength but refuses to reopen the list — see
  /// [ReadOnlyGate].
  final bool readOnly;

  /// Marks the label, and — unless [validator] replaces the rule — rejects an
  /// empty selection when the form validates.
  final bool required;

  /// Replaces the built-in rule entirely.
  final String? Function(String? id)? validator;

  /// When the field validates itself.
  final AutovalidateMode? autovalidateMode;

  /// Swaps the menu for a [SearchPickerSheet] — a bottom sheet with a search
  /// field over the same options.
  final bool? searchable;

  /// Placeholder in the sheet's search field.
  final String searchHint;

  /// Heading over the sheet.
  final String? searchTitle;

  /// Optional leading widget per row in the sheet — a flag, an avatar, an icon.
  final Widget Function(T item)? leadingOf;

  /// Optional dimmed text at the end of a sheet row, for a secondary value.
  final String Function(T item)? trailingLabelOf;

  /// Replaces the sheet's default filter, which is a case-insensitive
  /// `contains` over [labelOf].
  final List<T> Function(List<T> items, String query)? filter;

  /// Shown in the sheet in place of the list when there is nothing to show.
  final String? emptyLabel;

  final Widget? prefixIcon;

  /// Replaces the chevron — and, with it, the clear button.
  final Widget? suffixIcon;

  /// Null follows [AppInputConfig.defaults].
  final AppInputLabelMode? labelMode;
  final AppVariant? variant;
  final AppInputType? type;
  final AppShape? shape;
  final AppSize? size;

  /// Alignment of the selected value and the hint.
  final TextAlign textAlign;

  /// The rule applied when no [validator] is given: a required field has to
  /// hold a selection.
  static String? validate(String? id, {bool required = false}) =>
      required && (id == null || id.isEmpty)
      ? AppInputStyle.config.requiredMessage
      : null;

  T? _itemFor(String? id) {
    if (id == null) return null;
    for (final item in items) {
      if (idOf(item) == id) return item;
    }
    return null;
  }

  T? get _selected => _itemFor(selectedId);

  bool get _searchable =>
      searchable ?? items.length >= AppInputStyle.config.searchableThreshold;

  String? _validate(String? id) {
    final rule = validator;
    return rule != null ? rule(id) : validate(id, required: required);
  }

  InputDecoration _decoration(
    BuildContext context, {
    Widget? suffix,
    String? errorText,
  }) =>
      AppInputStyle.decoration(
        context,
        variant: variant,
        type: type,
        shape: shape,
        size: size,
        label: label,
        labelMode: labelMode,
        required: required,
        hint: hint,
        prefixIcon: prefixIcon,
        suffixIcon: suffix,
        enabled: enabled,
      ).copyWith(
        error: AppInputStyle.decorationErrorOrNull(
          context,
          errorText,
          type: type,
        ),
      );

  Widget? _trailing(T? selected) {
    if (suffixIcon != null) return suffixIcon;
    if (!enabled) return null;

    const chevron = Icon(Icons.keyboard_arrow_down);
    if (onCleared == null || selected == null) return chevron;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: () {
            HapticFeedback.selectionClick();
            onCleared!();
          },
          tooltip: 'Clear',
          icon: const Icon(Icons.close),
        ),
        chevron,
      ],
    );
  }

  void _pick(T item, {bool haptic = true}) {
    if (haptic) HapticFeedback.selectionClick();
    onChanged?.call(idOf(item));
    onSelected?.call(item);
  }

  Future<void> _openSheet(
    BuildContext context,
    FormFieldState<String> state,
  ) async {
    final picked = await SearchPickerSheet.show<T>(
      context,
      title: searchTitle ?? label,
      searchHint: searchHint,
      items: items,
      idOf: idOf,
      labelOf: labelOf,
      selectedId: selectedId,
      leadingOf: leadingOf,
      trailingLabelOf: trailingLabelOf,
      filter: filter,
      emptyLabel:
          emptyLabel ??
          (items.isEmpty
              ? 'Nothing to choose from'
              : 'Nothing matches that search'),
      variant: variant,
    );
    if (picked == null) return;
    state.didChange(idOf(picked));
    _pick(picked, haptic: false);
  }

  @override
  Widget build(BuildContext context) {
    assert(
      items.map(idOf).toSet().length == items.length,
      'AppDropdownInput<$T>: idOf returned the same id for more than one item. '
      'Ids are what pick the selection, so they have to be unique.',
    );
    assert(
      onChanged != null || onSelected != null || readOnly || !enabled,
      'AppDropdownInput<$T>: a field the user can pick in needs an onChanged '
      'or an onSelected. Pass readOnly: true for one that only shows what was '
      'picked.',
    );

    final selected = _selected;
    final alignment = AppInputStyle.alignmentOf(textAlign);

    return InputFieldLayout(
      label: label,
      required: required,
      labelMode: labelMode,
      variant: variant,
      size: size,
      textAlign: textAlign,
      field: ReadOnlyGate(
        readOnly: readOnly,
        child: _searchable
            ? _searchableField(context, selected, alignment)
            : _menuField(context, selected, alignment),
      ),
    );
  }

  Widget _searchableField(
    BuildContext context,
    T? selected,
    AlignmentGeometry alignment,
  ) {
    return FormField<String>(
      initialValue: selectedId,
      enabled: enabled,
      autovalidateMode:
          autovalidateMode ?? AppInputStyle.config.autovalidateMode,
      // Judged on [selectedId]: the caller owns the selection, even before a rebuild reaches here.
      validator: (_) => _validate(selectedId),
      builder: (state) => MergeSemantics(
        // An InkWell announces nothing on its own.
        child: Semantics(
          button: true,
          enabled: enabled,
          child: InkWell(
            onTap: enabled ? () => _openSheet(context, state) : null,
            borderRadius: AppDesign.borderRadius12,
            child: InputDecorator(
              decoration: _decoration(
                context,
                suffix: _trailing(selected),
                errorText: state.errorText,
              ),
              isEmpty: selected == null,
              child: selected == null
                  ? null
                  : Align(
                      alignment: alignment,
                      child: Text(
                        labelOf(selected),
                        textAlign: textAlign,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppInputStyle.valueStyle(
                          context,
                          size: size,
                          variant: variant,
                          enabled: enabled,
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _menuField(
    BuildContext context,
    T? selected,
    AlignmentGeometry alignment,
  ) {
    return DropdownButtonFormField<String>(
      // A dropdown asserts that exactly one item carries its value, so an id not loaded yet would throw.
      initialValue: selected == null ? null : selectedId,
      style: AppInputStyle.valueStyle(
        context,
        size: size,
        variant: variant,
        enabled: enabled,
      ),
      decoration: _decoration(context),
      isExpanded: true,
      // A dropdown has no textAlign.
      alignment: alignment,
      autovalidateMode:
          autovalidateMode ?? AppInputStyle.config.autovalidateMode,
      validator: _validate,
      errorBuilder: (context, error) =>
          AppInputStyle.decorationError(context, error, type: type),
      // A null onChanged is the only way to disable a dropdown.
      onChanged: enabled ? _onMenuChanged : null,
      // A dropdown draws this itself, not through the decoration.
      iconEnabledColor: AppInputStyle.suffixIconColorOf(context, variant),
      iconSize: AppInputStyle.configOf(size).iconSize,
      // A dropdown drops anything left in `suffixIcon`: `icon` is the slot it reads.
      icon: _trailing(selected) ?? const SizedBox.shrink(),
      items: items
          .map(
            (item) => DropdownMenuItem<String>(
              value: idOf(item),
              alignment: alignment,
              child: Text(labelOf(item), textAlign: textAlign),
            ),
          )
          .toList(),
    );
  }

  void _onMenuChanged(String? id) {
    final item = _itemFor(id);
    if (item != null) _pick(item);
  }
}
''';

  /// Returns the generated appCheckbox template.
  static String appCheckbox() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_input_style.dart';

/// A [Checkbox] sized from [AppSize] so it reads as part of the same input
/// family.
class AppCheckbox extends StatelessWidget {
  const AppCheckbox({
    super.key,
    required this.value,
    this.onChanged,
    this.variant,
    this.size,
    this.shape,
    this.tristate = false,
    this.readOnly = false,
    this.dense = false,
  });

  final bool? value;

  /// Drops the 48dp tap target down to the box.
  final bool dense;

  /// Leave it out — or pass null — to render the box disabled.
  final ValueChanged<bool?>? onChanged;

  final AppVariant? variant;
  final AppSize? size;

  /// [AppShape.pill] is a circular checkbox and [AppShape.rounded] leaves the
  /// corners to `checkboxTheme`.
  final AppShape? shape;
  final bool tristate;

  /// Shows the value at full strength but refuses to change it — see
  /// [ReadOnlyGate].
  final bool readOnly;

  bool get _live => onChanged != null || readOnly;

  static const double _borderWidth = 1.5;
  static const double _idleBorderOpacity = 0.6;

  double _scaleOf(AppSize size) => switch (size) {
    AppSize.small => 0.85,
    AppSize.medium => 1,
    AppSize.large => 1.15,
  };

  @override
  Widget build(BuildContext context) {
    final config = AppInputStyle.config;
    final accent = AppInputStyle.accentOrNull(context, variant);

    return ReadOnlyGate(
      readOnly: readOnly,
      child: Transform.scale(
        scale: _scaleOf(size ?? config.size),
        child: Checkbox(
          value: value,
          tristate: tristate,
          onChanged: _live
              ? (isChecked) {
                  HapticFeedback.selectionClick();
                  onChanged?.call(isChecked);
                }
              : null,
          activeColor: accent,
          checkColor: AppInputStyle.onAccentOrNull(context, variant),
          side: accent == null
              ? null
              : BorderSide(
                  color: accent.withValues(alpha: _idleBorderOpacity),
                  width: _borderWidth,
                ),
          shape: switch (shape ?? config.shape) {
            AppShape.square => const RoundedRectangleBorder(),
            AppShape.rounded => null,
            AppShape.pill => const CircleBorder(),
          },
          materialTapTargetSize: dense
              ? MaterialTapTargetSize.shrinkWrap
              : MaterialTapTargetSize.padded,
          visualDensity: dense ? VisualDensity.compact : null,
        ),
      ),
    );
  }
}
''';

  /// Returns the generated appCheckboxLabel template.
  static String appCheckboxLabel() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_checkbox.dart';
import './app_input_style.dart';
import './input_title.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';

/// [AppCheckbox] paired with a tappable label (and optional subtitle), the
/// whole row toggling the value — not just the checkbox square.
class AppCheckboxLabel extends StatelessWidget {
  const AppCheckboxLabel({
    super.key,
    required this.label,
    required this.value,
    this.onChanged,
    this.subtitle,
    this.required = false,
    this.requiredError = 'This box must be ticked',
    this.validator,
    this.autovalidateMode,
    this.variant,
    this.size,
    this.shape,
    this.readOnly = false,
  });

  final String label;
  final String? subtitle;
  final bool value;

  /// Leave it out — or pass null — to render the whole row disabled.
  final ValueChanged<bool>? onChanged;

  /// Marks the row and refuses to validate until it is ticked.
  final bool required;

  /// What a [required] row says when it is still unticked.
  final String requiredError;

  /// Replaces the built-in rule entirely.
  final String? Function(bool value)? validator;

  /// When the row validates itself.
  final AutovalidateMode? autovalidateMode;

  final AppVariant? variant;
  final AppSize? size;
  final AppShape? shape;

  /// Shows the row at full strength but refuses to toggle it — see
  /// [ReadOnlyGate].
  final bool readOnly;

  bool get _live => onChanged != null || readOnly;

  String? Function(bool value)? get _rule {
    if (validator != null) return validator;
    if (!required) return null;
    return (value) => value ? null : requiredError;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final fontSize = AppInputStyle.configOf(size).fontSize;
    final live = _live;
    final dimmed = context.colorScheme.onSurface.withValues(
      alpha: AppInputStyle.config.disabledOpacity,
    );

    return SelectionFormField<bool>(
      value: value,
      validator: _rule,
      enabled: live,
      autovalidateMode: autovalidateMode,
      builder: (state) {
        void toggle(bool isChecked) {
          HapticFeedback.selectionClick();
          state.didChange(isChecked);
          onChanged?.call(isChecked);
        }

        return ReadOnlyGate(
          readOnly: readOnly,
          child: MergeSemantics(
            child: InkWell(
              borderRadius: AppDesign.borderRadius8,
              onTap: live ? () => toggle(!value) : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppDesign.space4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    AppCheckbox(
                      value: value,
                      onChanged: live
                          ? (isChecked) => toggle(isChecked ?? false)
                          : null,
                      variant: variant,
                      size: size,
                      shape: shape,
                      dense: true,
                    ),
                    const SizedBox(width: AppDesign.space8),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: textTheme.bodyLarge?.copyWith(
                              fontSize: fontSize,
                              color: live ? null : dimmed,
                            ),
                          ),
                          if (subtitle != null)
                            Text(
                              subtitle!,
                              style: textTheme.bodySmall?.copyWith(
                                color: context.colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
''';

  /// Returns the generated appSwitch template.
  static String appSwitch() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_input_style.dart';

/// An on/off toggle for settings rows.
class AppSwitch extends StatelessWidget {
  const AppSwitch({
    super.key,
    required this.value,
    this.onChanged,
    this.variant,
    this.readOnly = false,
  });

  final bool value;

  /// Leave it out — or pass null — to render the switch disabled.
  final ValueChanged<bool>? onChanged;

  final AppVariant? variant;

  /// Shows the state at full strength but refuses to change it — see
  /// [ReadOnlyGate].
  final bool readOnly;

  bool get _live => onChanged != null || readOnly;

  @override
  Widget build(BuildContext context) {
    final accent = AppInputStyle.accentOrNull(context, variant);
    return ReadOnlyGate(
      readOnly: readOnly,
      child: Switch(
        value: value,
        activeTrackColor: accent,
        activeThumbColor: AppInputStyle.onAccentOrNull(context, variant),
        onChanged: _live
            ? (isOn) {
                HapticFeedback.selectionClick();
                onChanged?.call(isOn);
              }
            : null,
      ),
    );
  }
}
''';

  /// Returns the generated appSegmented template.
  static String appSegmented() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_input_style.dart';
import '../../../core/constants/app_design.dart';

/// An exclusive single-choice segmented control (2-4 options), for
/// Day/Week/Month-style switches.
class AppSegmented<T> extends StatelessWidget {
  const AppSegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.labelOf,
    this.onChanged,
    this.iconOf,
    this.variant,
    this.shape = AppShape.rounded,
    this.size,
    this.readOnly = false,
  });

  final List<T> segments;

  /// The chosen segment.
  final T selected;

  final String Function(T value) labelOf;
  final IconData? Function(T value)? iconOf;

  /// Leave it out — or pass null — to render the whole control disabled.
  final ValueChanged<T>? onChanged;

  final AppVariant? variant;
  final AppShape shape;

  /// Null leaves the text to `segmentedButtonTheme`.
  final AppSize? size;

  /// Shows the choice at full strength but refuses to change it — see
  /// [ReadOnlyGate].
  final bool readOnly;

  bool get _live => onChanged != null || readOnly;

  @override
  Widget build(BuildContext context) {
    assert(
      segments.contains(selected),
      'AppSegmented<$T>: selected is not one of segments, so the control would '
      'render with nothing highlighted.',
    );

    final accent = AppInputStyle.accentOrNull(context, variant);
    final onAccent = AppInputStyle.onAccentOrNull(context, variant);

    return ReadOnlyGate(
      readOnly: readOnly,
      child: SegmentedButton<T>(
        showSelectedIcon: false,
        selected: {selected},
        // Null is what disables a SegmentedButton; there is no `enabled` flag.
        onSelectionChanged: _live
            ? (set) {
                HapticFeedback.selectionClick();
                onChanged?.call(set.first);
              }
            : null,
        segments: [
          for (final segment in segments)
            ButtonSegment<T>(
              value: segment,
              label: Text(labelOf(segment)),
              icon: iconOf?.call(segment) == null
                  ? null
                  : Icon(iconOf!.call(segment)),
            ),
        ],
        style: ButtonStyle(
          textStyle: size == null
              ? null
              : WidgetStatePropertyAll(
                  Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontSize: AppInputStyle.configOf(size).fontSize,
                  ),
                ),
          iconSize: size == null
              ? null
              : WidgetStatePropertyAll(AppInputStyle.configOf(size).iconSize),
          side: accent == null
              ? null
              : const WidgetStatePropertyAll(BorderSide.none),
          backgroundColor: accent == null
              ? null
              : WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.selected)
                      ? accent
                      : Colors.transparent,
                ),
          foregroundColor: accent == null
              ? null
              : WidgetStateProperty.resolveWith(
                  (states) =>
                      states.contains(WidgetState.selected) ? onAccent : accent,
                ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: shape.radius(rounded: AppDesign.borderRadius8),
            ),
          ),
        ),
      ),
    );
  }
}
''';

  /// Returns the generated appChoiceChip template.
  static String appChoiceChip() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_input_style.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';

/// Fill treatment of an unselected [AppChoiceChip].
enum AppChipType { filled, outlined }

/// A single selectable chip.
class AppChoiceChip extends StatelessWidget {
  const AppChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    this.onSelected,
    this.icon,
    this.variant,
    this.type = AppChipType.filled,
    this.shape = AppShape.pill,
    this.size,
    this.readOnly = false,
  });

  final String label;
  final bool selected;

  /// Leave it out — or pass null — to render the chip disabled.
  final ValueChanged<bool>? onSelected;

  final IconData? icon;
  final AppVariant? variant;
  final AppChipType type;
  final AppShape shape;

  /// Null leaves the text to `chipTheme`.
  final AppSize? size;

  /// Shows the chip at full strength but refuses to toggle it — see
  /// [ReadOnlyGate].
  final bool readOnly;

  bool get _live => onSelected != null || readOnly;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final accent = AppInputStyle.accentOrNull(context, variant);
    final onAccent = AppInputStyle.onAccentOrNull(context, variant);

    final fontSize = size == null
        ? null
        : AppInputStyle.configOf(size).fontSize;
    final isOutlined = type == AppChipType.outlined;

    return ReadOnlyGate(
      readOnly: readOnly,
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        avatar: icon == null
            ? null
            : Icon(
                icon,
                size: AppDesign.iconSmall,
                color: selected ? onAccent : accent,
              ),
        labelStyle: accent == null
            ? theme.chipTheme.labelStyle?.copyWith(fontSize: fontSize)
            : theme.textTheme.labelLarge?.copyWith(
                color: selected ? onAccent : theme.colorScheme.onSurface,
                fontSize: fontSize,
              ),
        selectedColor: accent,
        backgroundColor: isOutlined ? Colors.transparent : null,
        side: isOutlined
            ? BorderSide(color: accent ?? theme.colorScheme.outline)
            : accent == null
            ? null
            : BorderSide.none,
        shape: RoundedRectangleBorder(
          borderRadius: shape.radius(rounded: AppDesign.borderRadius8),
        ),
        // Null is what disables a ChoiceChip; there is no `enabled` flag.
        onSelected: _live
            ? (isSelected) {
                HapticFeedback.selectionClick();
                onSelected?.call(isSelected);
              }
            : null,
      ),
    );
  }
}
''';

  /// Returns the generated appRadioGroup template.
  static String appRadioGroup() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_input_style.dart';
import './input_title.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';

/// A vertical single-select list of labeled radio options.
class AppRadioGroup<T> extends StatelessWidget {
  const AppRadioGroup({
    super.key,
    required this.values,
    required this.groupValue,
    required this.labelOf,
    this.onChanged,
    this.subtitleOf,
    this.required = false,
    this.requiredError = 'Please choose an option',
    this.validator,
    this.autovalidateMode,
    this.variant,
    this.size,
    this.readOnly = false,
  });

  final List<T> values;

  /// The chosen option, or null while nothing is chosen.
  final T? groupValue;

  final String Function(T value) labelOf;
  final String? Function(T value)? subtitleOf;

  /// Leave it out — or pass null — to render the whole group disabled.
  final ValueChanged<T>? onChanged;

  /// Refuses to validate until an option is chosen.
  final bool required;

  /// What a [required] group says while nothing is chosen.
  final String requiredError;

  /// Replaces the built-in rule entirely.
  final String? Function(T? value)? validator;

  /// When the group validates itself.
  final AutovalidateMode? autovalidateMode;

  final AppVariant? variant;
  final AppSize? size;

  /// Shows the choice at full strength but refuses to change it — see
  /// [ReadOnlyGate], and needs no [onChanged] of its own.
  final bool readOnly;

  bool get _live => onChanged != null || readOnly;

  String? Function(T? value)? get _rule {
    if (validator != null) return validator;
    if (!required) return null;
    return (value) => value == null ? requiredError : null;
  }

  @override
  Widget build(BuildContext context) {
    assert(
      groupValue == null || values.contains(groupValue),
      'AppRadioGroup<$T>: groupValue is not one of values, so the list would '
      'render with nothing selected.',
    );

    final accent = AppInputStyle.accentOrNull(context, variant);
    final live = _live;

    return SelectionFormField<T?>(
      value: groupValue,
      validator: _rule,
      enabled: live,
      autovalidateMode: autovalidateMode,
      builder: (state) {
        void select(T value) {
          HapticFeedback.selectionClick();
          state.didChange(value);
          onChanged?.call(value);
        }

        return ReadOnlyGate(
          readOnly: readOnly,
          child: RadioGroup<T>(
            groupValue: groupValue,
            onChanged: (value) {
              if (value != null && live) select(value);
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final value in values)
                  MergeSemantics(
                    child: InkWell(
                      borderRadius: AppDesign.borderRadius8,
                      onTap: live ? () => select(value) : null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppDesign.space4,
                        ),
                        child: Row(
                          children: [
                            IgnorePointer(
                              child: Radio<T>(
                                value: value,
                                activeColor: accent,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                            const SizedBox(width: AppDesign.space8),
                            Expanded(
                              child: _RadioLabel(
                                label: labelOf(value),
                                subtitle: subtitleOf?.call(value),
                                enabled: live,
                                size: size,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RadioLabel extends StatelessWidget {
  const _RadioLabel({
    required this.label,
    required this.subtitle,
    required this.enabled,
    required this.size,
  });

  final String label;
  final String? subtitle;
  final bool enabled;
  final AppSize? size;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    final disabled = colorScheme.onSurface.withValues(
      alpha: AppInputStyle.config.disabledOpacity,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.bodyLarge?.copyWith(
            color: enabled ? null : disabled,
            fontSize: AppInputStyle.configOf(size).fontSize,
          ),
        ),
        if (subtitle != null)
          Text(
            subtitle!,
            style: textTheme.bodySmall?.copyWith(
              color: enabled ? colorScheme.onSurfaceVariant : disabled,
            ),
          ),
      ],
    );
  }
}
''';

  /// Returns the generated appSlider template.
  static String appSlider() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_design.dart';
import './app_input_style.dart';

/// A [Slider] with an optional value label shown while dragging (set
/// [divisions] to snap to steps).
class AppSlider extends StatelessWidget {
  const AppSlider({
    super.key,
    required this.value,
    this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.label,
    this.variant,
    this.readOnly = false,
  });

  final double value;

  /// Leave it out — or pass null — to render the slider disabled.
  final ValueChanged<double>? onChanged;

  final double min;
  final double max;
  final int? divisions;
  final String? label;
  final AppVariant? variant;

  /// Shows the value at full strength but refuses to drag — see [ReadOnlyGate].
  final bool readOnly;

  bool get _live => onChanged != null || readOnly;

  @override
  Widget build(BuildContext context) {
    final accent = AppInputStyle.accentOrNull(context, variant);
    // Slider announces its value but never what the value is of.
    return Semantics(
      label: label,
      child: ReadOnlyGate(
        readOnly: readOnly,
        child: SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: accent,
            inactiveTrackColor: accent?.withValues(alpha: 0.15),
            thumbColor: accent,
            overlayColor: accent?.withValues(alpha: AppDesign.tonalOpacity),
            valueIndicatorColor: accent,
          ),
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            label: label,
            onChangeStart: _live
                ? (_) => HapticFeedback.selectionClick()
                : null,
            onChanged: _live
                ? (newValue) {
                    if (divisions != null && newValue != value) {
                      HapticFeedback.selectionClick();
                    }
                    onChanged?.call(newValue);
                  }
                : null,
          ),
        ),
      ),
    );
  }
}
''';

  /// Returns the generated appListTile template.
  static String appListTile() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';
import '../app_variants.dart';

export '../app_variants.dart';

/// A settings/menu row: an optional leading widget (e.g. AppLeadingIcon), a
/// title with optional subtitle, and an optional trailing widget (a value Text,
/// an AppSwitch, a chevron...).
class AppListTile extends StatelessWidget {
  const AppListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.showChevron = false,
    this.danger = false,
    this.variant,
    this.shape = AppShape.rounded,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Appends a trailing chevron when [trailing] is null - the usual "drills
  /// into another screen" affordance.
  final bool showChevron;

  /// Tints the title in the error color, for destructive rows like "Delete
  /// account" / "Log out".
  final bool danger;

  /// Tints the title.
  final AppVariant? variant;

  /// Corners of the tap highlight.
  final AppShape shape;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    // Not a ListTile, so it reads `listTileTheme` itself.
    final tileTheme = theme.listTileTheme;
    final trailingWidget = trailing ?? (showChevron ? _chevron(theme) : null);

    final row = InkWell(
      borderRadius: shape.radius(),
      onTap: onTap == null ? null : _tap,
      child: Padding(
        padding:
            tileTheme.contentPadding ??
            const EdgeInsets.symmetric(
              horizontal: AppDesign.space12,
              vertical: AppDesign.space12,
            ),
        child: Row(
          children: [
            if (leading != null) ...[
              leading!,
              const SizedBox(width: AppDesign.space12),
            ],
            Expanded(child: _texts(context)),
            if (trailingWidget != null) ...[
              const SizedBox(width: AppDesign.space12),
              trailingWidget,
            ],
          ],
        ),
      ),
    );

    return MergeSemantics(
      child: onTap == null ? row : Semantics(button: true, child: row),
    );
  }

  void _tap() {
    HapticFeedback.selectionClick();
    onTap!();
  }

  Widget _chevron(ThemeData theme) => Icon(
    Icons.chevron_right,
    color: theme.listTileTheme.iconColor ?? theme.colorScheme.onSurfaceVariant,
    size: AppDesign.iconMedium,
  );

  Widget _texts(BuildContext context) {
    final theme = context.theme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          softWrap: true,
          maxLines: 2,
          style: theme.textTheme.bodyLarge?.copyWith(
            color:
                AppAccent.orNull(
                  context,
                  danger ? AppVariant.danger : variant,
                ) ??
                theme.colorScheme.onSurface,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}
''';

  /// Returns the generated appCard template.
  static String appCard() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../config/theme/app_shadows.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';
import '../app_variants.dart';

export '../app_variants.dart';

/// Fill treatment of [AppCard].
enum AppCardType { elevated, filled, outlined }

/// A themed surface container.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.type = AppCardType.filled,
    this.variant,
    this.shape,
    this.padding = AppDesign.padding16,
    this.margin,
    this.borderColor,
    this.onTap,
    this.clipBehavior = Clip.antiAlias,
  });

  final Widget child;
  final AppCardType type;

  /// Tints the surface, or colors the border of an [AppCardType.outlined] card.
  final AppVariant? variant;

  /// Null leaves the corners to `cardTheme`.
  final AppShape? shape;

  /// Inset between the card's edge and its content.
  final EdgeInsetsGeometry padding;

  /// Inset around the outside of the card — space between it and whatever it
  /// sits next to.
  final EdgeInsetsGeometry? margin;

  /// Color of the card's hairline border.
  final Color? borderColor;

  final VoidCallback? onTap;

  /// How the child is clipped to the card's rounded corners.
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final cardTheme = theme.cardTheme;

    final accent = AppAccent.orNull(context, variant);

    final baseSurface =
        cardTheme.color ?? theme.colorScheme.surfaceContainerLow;
    final surface = accent == null
        ? baseSurface
        : Color.alphaBlend(
            accent.withValues(alpha: AppDesign.tonalOpacity),
            baseSurface,
          );

    final themeShape = cardTheme.shape;
    final themeRadius = themeShape is RoundedRectangleBorder
        ? themeShape.borderRadius.resolve(Directionality.of(context))
        : AppDesign.borderRadius16;
    final radius = shape?.radius(rounded: themeRadius) ?? themeRadius;

    final border = borderColor == null && type != AppCardType.outlined
        ? null
        : Border.all(
            color: borderColor ?? accent ?? theme.colorScheme.outlineVariant,
          );

    final decoration = switch (type) {
      AppCardType.elevated => BoxDecoration(
        color: surface,
        borderRadius: radius,
        border: border,
        boxShadow: context.shadows.card,
      ),
      AppCardType.filled => BoxDecoration(
        color: surface,
        borderRadius: radius,
        border: border,
      ),
      AppCardType.outlined => BoxDecoration(
        color: Colors.transparent,
        borderRadius: radius,
        border: border,
      ),
    };

    final content = Container(
      clipBehavior: clipBehavior,
      decoration: decoration,
      child: Padding(padding: padding, child: child),
    );

    // Without the role a screen reader reads the card's contents and never offers the tap.
    final card = onTap == null
        ? content
        : Semantics(
            button: true,
            child: InkWell(
              borderRadius: radius,
              onTap: () {
                HapticFeedback.selectionClick();
                onTap!();
              },
              child: content,
            ),
          );

    if (margin == null) return card;
    return Padding(padding: margin!, child: card);
  }
}
''';

  /// Returns the generated appCardTile template.
  static String appCardTile() => r'''
import 'package:material_ui/material_ui.dart';

import '../cards/app_card.dart';
import 'app_list_tile.dart';

/// An [AppListTile] on its own [AppCard] surface — a standalone, card-backed
/// row.
class AppCardTile extends StatelessWidget {
  const AppCardTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.showChevron = false,
    this.danger = false,
    this.variant,
    this.cardType = AppCardType.filled,
    this.cardVariant,
    this.shape,
    this.margin,
    this.borderColor,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Appends a trailing chevron when [trailing] is null — the usual "drills
  /// into another screen" affordance.
  final bool showChevron;

  /// Tints the title in the error color, for destructive rows.
  final bool danger;

  /// Tints the title.
  final AppVariant? variant;

  /// Surface treatment of the enclosing card.
  final AppCardType cardType;

  /// Color role of the enclosing card.
  final AppVariant? cardVariant;

  /// Corners of the enclosing card.
  final AppShape? shape;

  /// Inset around the outside of the card — space between this row and the one
  /// next to it, when a stack of these is standing in for a list.
  final EdgeInsetsGeometry? margin;

  /// Color of the card's border.
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      type: cardType,
      variant: cardVariant,
      shape: shape,
      padding: EdgeInsets.zero,
      margin: margin,
      borderColor: borderColor,
      onTap: onTap,
      child: AppListTile(
        title: title,
        subtitle: subtitle,
        leading: leading,
        trailing: trailing,
        showChevron: showChevron,
        danger: danger,
        variant: variant,
      ),
    );
  }
}
''';

  /// Returns the generated appBadge template.
  static String appBadge() => r'''
import 'package:material_ui/material_ui.dart';

import '../app_variants.dart';

/// Wraps [child] with a notification [Badge] — a small count or dot in the
/// top-end corner.
class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.child,
    this.count,
    this.showDot = false,
    this.variant,
    this.color,
  });

  final Widget child;
  final int? count;
  final bool showDot;

  /// Null leaves the badge to `badgeTheme`, which is where an app changes what
  /// all of its badges look like.
  final AppVariant? variant;

  /// Overrides [variant]'s color.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    if (count == null && !showDot) return child;
    if (count != null && count! <= 0) return child;

    final background = color ?? AppAccent.orNull(context, variant);

    if (count == null) {
      return Badge(backgroundColor: background, smallSize: 8, child: child);
    }

    return Badge(
      backgroundColor: background,
      textColor: color == null ? AppAccent.onOrNull(context, variant) : null,
      label: Text(count! > 99 ? '99+' : '$count'),
      child: child,
    );
  }
}
''';

  /// Returns the generated appTag template.
  static String appTag() => r'''
import 'package:material_ui/material_ui.dart';

import '../../../config/theme/app_status_colors.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';
import '../app_variants.dart';

export '../app_variants.dart';

/// Status role of an [AppTag].
enum AppTagStatus { neutral, success, warning, error, info }

/// Fill treatment of an [AppTag] or an AppBanner.
enum AppTagType { tonal, filled, outlined }

/// A small status pill — "Active", "Pending", "Failed".
class AppTag extends StatelessWidget {
  const AppTag({
    super.key,
    required this.label,
    this.status = AppTagStatus.neutral,
    this.type = AppTagType.tonal,
    this.shape = AppShape.pill,
    this.size = AppSize.medium,
    this.icon,
  });

  final String label;
  final AppTagStatus status;
  final AppTagType type;
  final AppShape shape;
  final AppSize size;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final color = switch (status) {
      AppTagStatus.neutral => theme.colorScheme.onSurfaceVariant,
      AppTagStatus.success => AppStatusColors.of(theme).success,
      AppTagStatus.warning => AppStatusColors.of(theme).warning,
      AppTagStatus.error => theme.colorScheme.error,
      AppTagStatus.info => AppStatusColors.of(theme).info,
    };

    final foreground = type == AppTagType.filled
        ? (color.computeLuminance() > 0.179 ? Colors.black : Colors.white)
        : color;
    final textStyle = size == AppSize.large
        ? theme.textTheme.labelLarge
        : theme.textTheme.labelMedium;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: size == AppSize.large
            ? AppDesign.space12
            : AppDesign.space8,
        vertical: size == AppSize.small ? 0 : AppDesign.space4,
      ),
      decoration: BoxDecoration(
        color: switch (type) {
          AppTagType.tonal => color.withValues(alpha: AppDesign.tonalOpacity),
          AppTagType.filled => color,
          AppTagType.outlined => Colors.transparent,
        },
        borderRadius: shape.radius(rounded: AppDesign.borderRadius4),
        border: type == AppTagType.outlined ? Border.all(color: color) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: AppDesign.space4),
          ],
          Text(
            label,
            style: textStyle?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
''';

  /// Returns the generated appSkeletonList template.
  static String appSkeletonList() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/constants/app_design.dart';

/// A shimmering placeholder list for content that is loading, built on
/// skeletonizer.
class AppSkeletonList extends StatelessWidget {
  const AppSkeletonList({
    super.key,
    this.itemCount = 6,
    this.hasLeading = true,
    this.padding = AppDesign.paddingPage,
  });

  final int itemCount;
  final bool hasLeading;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: true,
      child: ListView.separated(
        padding: padding,
        itemCount: itemCount,
        separatorBuilder: (context, index) =>
            const SizedBox(height: AppDesign.space12),
        itemBuilder: (context, index) => ListTile(
          contentPadding: EdgeInsets.zero,
          // Not a CircleAvatar: Skeletonizer keeps an avatar's own fill.
          leading: hasLeading ? const Bone.circle(size: 48) : null,
          title: const Text('Loading item title here'),
          subtitle: const Text('Secondary supporting line'),
          trailing: const Icon(Icons.chevron_right),
        ),
      ),
    );
  }
}
''';

  /// Returns the generated appToast template.
  static String appToast() {
    return DartSource.format('''
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../config/theme/app_shadows.dart';
import '../../../config/theme/app_status_colors.dart';
import '../../../core/constants/app_design.dart';
import '../app_variants.dart';

/// Feedback status for [AppToast].
enum AppToastType { success, error, warning, info }

/// One consistent feedback surface for the whole app.
class AppToast {
  const AppToast._();

  static const double _surfaceTint = 0.07;

  static const double _borderOpacity = 0.30;

  static const double _maxWidth = 480;

  static const Duration _enterDuration = AppDesign.duration300;
  static const Duration _exitDuration = AppDesign.duration200;

  static const double _rise = 0.35;

  static const double _enterScale = 0.94;

  static OverlayEntry? _entry;
  static ValueNotifier<_ToastSpec>? _live;

  static VoidCallback? _hideCurrent;

  static void show(
    BuildContext context,
    String message, {
    AppToastType type = AppToastType.info,
    String? title,
    Duration duration = const Duration(seconds: 4),
    String? actionLabel,
    VoidCallback? onAction,
    bool showClose = false,
    AppShape shape = AppShape.rounded,
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    _feedback(type);

    final spec = _ToastSpec(
      message: message,
      title: title,
      type: type,
      duration: duration,
      actionLabel: actionLabel,
      onAction: onAction,
      showClose: showClose,
      shape: shape,
    );

    final live = _live;
    if (_entry != null && live != null) {
      live.value = spec;
      return;
    }

    final notifier = ValueNotifier<_ToastSpec>(spec);
    final entry = OverlayEntry(
      builder: (_) => _ToastOverlay(spec: notifier, onGone: _release),
    );
    _live = notifier;
    _entry = entry;
    overlay.insert(entry);
  }

  static void success(BuildContext context, String message, {String? title}) =>
      show(context, message, title: title, type: AppToastType.success);

  static void error(BuildContext context, String message, {String? title}) =>
      show(context, message, title: title, type: AppToastType.error);

  static void warning(BuildContext context, String message, {String? title}) =>
      show(context, message, title: title, type: AppToastType.warning);

  static void info(BuildContext context, String message, {String? title}) =>
      show(context, message, title: title, type: AppToastType.info);

  /// Dismisses the current toast early, animated.
  static void dismiss() => _hideCurrent?.call();

  static void _release() {
    // Cleared first: a swipe and a timer on the same frame would remove it twice.
    final entry = _entry;
    _entry = null;
    _live = null;
    entry?.remove();
  }

  static void _forget(ValueNotifier<_ToastSpec> spec) {
    if (!identical(_live, spec)) return;
    _entry = null;
    _live = null;
  }

  static void _feedback(AppToastType type) => switch (type) {
    AppToastType.success => HapticFeedback.lightImpact(),
    AppToastType.warning => HapticFeedback.mediumImpact(),
    AppToastType.error => HapticFeedback.heavyImpact(),
    AppToastType.info => HapticFeedback.selectionClick(),
  };

  static (Color, IconData) _resolve(
    AppToastType type,
    AppStatusColors status,
    Color error,
  ) =>
      switch (type) {
        AppToastType.success => (
            status.success,
            Icons.check_circle_outline,
          ),
        AppToastType.error => (
            error,
            Icons.error_outline,
          ),
        AppToastType.warning => (
            status.warning,
            Icons.warning_amber_rounded,
          ),
        AppToastType.info => (
            status.info,
            Icons.info_outline,
          ),
      };
}

class _ToastSpec {
  const _ToastSpec({
    required this.message,
    required this.title,
    required this.type,
    required this.duration,
    required this.actionLabel,
    required this.onAction,
    required this.showClose,
    required this.shape,
  });

  final String message;
  final String? title;
  final AppToastType type;
  final Duration duration;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool showClose;
  final AppShape shape;
}

class _ToastOverlay extends StatefulWidget {
  const _ToastOverlay({required this.spec, required this.onGone});

  /// Listened to rather than passed by value, so [AppToast.show] can swap the
  /// content of a card that is already up without rebuilding the entry.
  final ValueNotifier<_ToastSpec> spec;

  /// Called once the card is off screen and the entry can be pulled.
  final VoidCallback onGone;

  @override
  State<_ToastOverlay> createState() => _ToastOverlayState();
}

class _ToastOverlayState extends State<_ToastOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curve;
  Timer? _timer;
  bool _entered = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this)
      ..addStatusListener(_handleStatus);
    _curve = CurvedAnimation(
      parent: _controller,
      curve: AppDesign.curveEnter,
      reverseCurve: AppDesign.curveExit,
    );
    widget.spec.addListener(_handleSpecChanged);
    AppToast._hideCurrent = _hide;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Not in initState: MediaQuery cannot be read there.
    final reduced = MediaQuery.disableAnimationsOf(context);
    _controller
      ..duration = reduced ? Duration.zero : AppToast._enterDuration
      ..reverseDuration = reduced ? Duration.zero : AppToast._exitDuration;
    if (!_entered) {
      _entered = true;
      _controller.forward();
      _restartTimer();
    }
  }

  @override
  void dispose() {
    if (AppToast._hideCurrent == _hide) AppToast._hideCurrent = null;
    AppToast._forget(widget.spec);
    _timer?.cancel();
    widget.spec.removeListener(_handleSpecChanged);
    widget.spec.dispose();
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _handleSpecChanged() {
    _restartTimer();
    _controller.forward();
    setState(() {});
  }

  void _handleStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed) widget.onGone();
  }

  void _restartTimer() {
    _timer?.cancel();
    _timer = Timer(widget.spec.value.duration, _hide);
  }

  void _hide() {
    _timer?.cancel();
    if (mounted) _controller.reverse();
  }

  void _handleSwipe() {
    _timer?.cancel();
    widget.onGone();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final bottomInset = media.viewInsets.bottom > 0
        ? media.viewInsets.bottom
        : media.viewPadding.bottom;

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppDesign.space12,
          0,
          AppDesign.space12,
          bottomInset + AppDesign.space12,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppToast._maxWidth),
            child: _animatedIn(_swipeableCard(widget.spec.value)),
          ),
        ),
      ),
    );
  }

  Widget _animatedIn(Widget card) => FadeTransition(
    opacity: _curve,
    child: SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, AppToast._rise),
        end: Offset.zero,
      ).animate(_curve),
      child: ScaleTransition(
        scale: Tween<double>(
          begin: AppToast._enterScale,
          end: 1,
        ).animate(_curve),
        alignment: Alignment.bottomCenter,
        child: card,
      ),
    ),
  );

  Widget _swipeableCard(_ToastSpec spec) => Dismissible(
    // A new key per content, or Dismissible keeps an abandoned swipe offset.
    key: ObjectKey(spec),
    direction: DismissDirection.horizontal,
    resizeDuration: null,
    onDismissed: (_) => _handleSwipe(),
    child: Semantics(
      container: true,
      liveRegion: true,
      child: Material(
        // The overlay is outside the app's Material, which the action button inks into.
        type: MaterialType.transparency,
        child: _ToastCard(spec),
      ),
    ),
  );
}

class _ToastCard extends StatelessWidget {
  const _ToastCard(this.spec);

  final _ToastSpec spec;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final (accent, icon) = AppToast._resolve(
      spec.type,
      context.statusColors,
      colorScheme.error,
    );

    return Container(
      padding: const EdgeInsets.all(AppDesign.space12),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          accent.withValues(alpha: AppToast._surfaceTint),
          theme.brightness == Brightness.dark
              ? colorScheme.surfaceContainerHighest
              : colorScheme.surfaceContainerLowest,
        ),
        borderRadius: spec.shape.radius(rounded: AppDesign.borderRadius16),
        border: Border.all(
          color: accent.withValues(alpha: AppToast._borderOpacity),
        ),
        boxShadow: context.shadows.overlay,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _statusIcon(icon, accent),
          const SizedBox(width: AppDesign.space12),
          Expanded(child: _texts(theme)),
          if (spec.actionLabel != null && spec.onAction != null) ...[
            const SizedBox(width: AppDesign.space8),
            _actionButton(theme, accent),
          ],
          if (spec.showClose)
            IconButton(
              onPressed: AppToast.dismiss,
              icon: const Icon(Icons.close, size: AppDesign.iconSmall),
              color: colorScheme.onSurfaceVariant,
              visualDensity: VisualDensity.compact,
              tooltip: 'Dismiss',
            ),
        ],
      ),
    );
  }

  Widget _statusIcon(IconData icon, Color accent) => Container(
    padding: const EdgeInsets.all(AppDesign.space8),
    decoration: BoxDecoration(
      color: accent.withValues(alpha: AppDesign.tonalOpacity),
      borderRadius: AppDesign.borderRadius8,
    ),
    child: Icon(icon, color: accent, size: AppDesign.iconSmall),
  );

  Widget _texts(ThemeData theme) {
    final title = spec.title;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppDesign.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null)
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
          Text(
            spec.message,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: title == null
                  ? theme.colorScheme.onSurface
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton(ThemeData theme, Color accent) => TextButton(
    onPressed: _runAction,
    style: TextButton.styleFrom(
      foregroundColor: accent,
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.symmetric(horizontal: AppDesign.space12),
      shape: RoundedRectangleBorder(borderRadius: AppDesign.borderRadius8),
    ),
    child: Text(
      spec.actionLabel!,
      style: theme.textTheme.labelLarge?.copyWith(
        color: accent,
        fontWeight: FontWeight.bold,
      ),
    ),
  );

  void _runAction() {
    HapticFeedback.selectionClick();
    AppToast.dismiss();
    spec.onAction!();
  }
}
''');
  }

  /// Returns the generated appBottomSheetScaffold template.
  static String appBottomSheetScaffold() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';
import '../app_variants.dart';

export '../app_variants.dart';

/// Fill treatment of the sheet's close button.
enum AppSheetCloseType { filled, tonal, outlined, ghost }

/// The standard inside of a bottom sheet: a rounded panel with a drag handle,
/// an optional [title] and close button, and your [child].
class AppBottomSheetScaffold extends StatelessWidget {
  const AppBottomSheetScaffold({
    super.key,
    required this.child,
    this.title,
    this.shape = AppShape.rounded,
    this.showHandle = true,
    this.padding = AppDesign.paddingPage,
    this.titleAlign = TextAlign.center,
    this.handleWidth = 40,
    this.handleHeight = 4,
    this.handleColor,
    this.showClose = false,
    this.onClose,
    this.closeIcon = Icons.close,
    this.closeType = AppSheetCloseType.tonal,
    this.closeShape,
    this.closeColor,
  });

  final Widget child;
  final String? title;

  /// The sheet's top corners; a pill reads as rounded.
  final AppShape shape;
  final bool showHandle;
  final EdgeInsetsGeometry padding;

  /// Centered reads as a modal, [TextAlign.start] as a panel.
  final TextAlign titleAlign;

  final double handleWidth;
  final double handleHeight;

  /// Defaults to a muted `onSurfaceVariant`.
  final Color? handleColor;

  /// Shows a close button in the sheet's top corner, for tall sheets.
  final bool showClose;

  /// Overrides the default `Navigator.maybePop` — e.g. to confirm unsaved work.
  final VoidCallback? onClose;

  final IconData closeIcon;

  /// How the close button wears [closeColor].
  final AppSheetCloseType closeType;

  /// Null is a circle, or a square in a square app.
  final AppShape? closeShape;

  /// Defaults to `onSurfaceVariant` — a close button is chrome, not an action,
  /// so it stays neutral unless you say otherwise.
  final Color? closeColor;

  static const double _closeDimension = 32;
  static const double _closeBorderWidth = 1.5;
  static const double _handleOpacity = 0.4;

  Widget _buildClose(BuildContext context, ThemeData theme) {
    final accent = closeColor ?? theme.colorScheme.onSurfaceVariant;
    final (background, foreground) = switch (closeType) {
      AppSheetCloseType.filled => (accent, theme.colorScheme.surface),
      AppSheetCloseType.tonal => (
        Color.alphaBlend(
          accent.withValues(alpha: AppDesign.tonalOpacity),
          theme.colorScheme.surface,
        ),
        accent,
      ),
      AppSheetCloseType.outlined ||
      AppSheetCloseType.ghost => (Colors.transparent, accent),
    };

    return Tooltip(
      message: MaterialLocalizations.of(context).closeButtonTooltip,
      child: Material(
        color: background,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: (closeShape ?? AppShape.pill).radius(
            rounded: AppDesign.borderRadius8,
          ),
          side: closeType == AppSheetCloseType.outlined
              ? BorderSide(color: accent, width: _closeBorderWidth)
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            if (onClose != null) {
              onClose!();
            } else {
              Navigator.maybePop(context);
            }
          },
          child: SizedBox.square(
            dimension: _closeDimension,
            child: Icon(
              closeIcon,
              size: AppDesign.iconSmall,
              color: foreground,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: shape == AppShape.square
            ? null
            : const BorderRadius.vertical(
                top: Radius.circular(AppDesign.radius24),
              ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showHandle)
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: AppDesign.space12),
                  width: handleWidth,
                  height: handleHeight,
                  decoration: BoxDecoration(
                    color:
                        handleColor ??
                        theme.colorScheme.onSurfaceVariant.withValues(
                          alpha: _handleOpacity,
                        ),
                    borderRadius: AppDesign.borderRadiusFull,
                  ),
                ),
              ),
            Padding(
              padding: padding,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (title != null || showClose) ...[
                    Stack(
                      alignment: AlignmentDirectional.centerEnd,
                      children: [
                        if (title != null)
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: showClose ? _closeDimension : 0,
                            ),
                            child: SizedBox(
                              width: double.infinity,
                              child: Text(
                                title!,
                                style: theme.textTheme.titleLarge,
                                textAlign: titleAlign,
                              ),
                            ),
                          ),
                        if (showClose) _buildClose(context, theme),
                      ],
                    ),
                    const SizedBox(height: AppDesign.space16),
                  ],
                  child,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
''';

  /// Returns the generated appOtpInput template.
  static String appOtpInput() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_input_style.dart';
import './input_title.dart';
import '../../../core/constants/app_design.dart';

/// Which characters an [AppOtpInput] accepts.
enum AppOtpCharset {
  /// Digits only, on the number keyboard.
  numeric,

  /// Letters and digits.
  alphanumeric,

  /// Anything.
  any,
}

/// Reads, sets or clears an [AppOtpInput]'s code from outside the tree — clear
/// it after a failed verification, or pre-fill it.
class AppOtpController extends ChangeNotifier {
  String _code = '';

  /// The current code, shorter than the field while it is being typed.
  String get code => _code;

  /// Replaces the code.
  void setCode(String value) {
    if (_code == value) return;
    _code = value;
    notifyListeners();
  }

  /// Empties every cell.
  void clear() => setCode('');
}

/// A one-time-code / OTP field: one character per cell, styled from
/// [AppVariant] + [AppInputType] so it matches the rest of the input
/// family and sits under an [InputTitle] like the other inputs.
class AppOtpInput extends StatelessWidget {
  const AppOtpInput({
    super.key,
    required this.label,
    this.controller,
    this.length = 6,
    this.charset = AppOtpCharset.numeric,
    this.onCompleted,
    this.onChanged,
    this.validator,
    this.autoFocus = true,
    this.obscureText = false,
    this.required = false,
    this.labelMode,
    this.variant,
    this.type,
    this.shape,
    this.size,
    this.readOnly = false,
  }) : assert(length > 0, 'length must be at least 1');

  final String label;
  final AppOtpController? controller;
  final int length;
  final AppOtpCharset charset;

  /// Called once every cell is filled, with the whole code.
  final ValueChanged<String>? onCompleted;

  /// Called on every change, with the code so far.
  final ValueChanged<String>? onChanged;
  final FormFieldValidator<String>? validator;
  final bool autoFocus;
  final bool obscureText;
  final bool required;

  /// Null follows [AppInputConfig.defaults].
  final AppInputLabelMode? labelMode;
  final AppVariant? variant;
  final AppInputType? type;
  final AppShape? shape;
  final AppSize? size;

  /// Shows the code at full strength but refuses to edit it — see
  /// [ReadOnlyGate].
  final bool readOnly;

  AppInputLabelMode get _labelMode =>
      (labelMode ?? AppInputStyle.config.labelMode) == AppInputLabelMode.none
      ? AppInputLabelMode.none
      : AppInputLabelMode.above;

  @override
  Widget build(BuildContext context) {
    return InputFieldLayout(
      label: label,
      required: required,
      labelMode: _labelMode,
      variant: variant,
      size: size,
      field: ReadOnlyGate(
        readOnly: readOnly,
        child: _OtpField(
          length: length,
          controller: controller,
          charset: charset,
          autoFocus: autoFocus && !readOnly,
          obscureText: obscureText,
          readOnly: readOnly,
          variant: variant,
          type: type,
          shape: shape,
          size: size,
          onChanged: onChanged,
          onCompleted: onCompleted,
          validator: validator,
        ),
      ),
    );
  }
}

class _OtpField extends FormField<String> {
  _OtpField({
    required this.length,
    required this.controller,
    required this.charset,
    required this.autoFocus,
    required this.obscureText,
    required this.readOnly,
    required this.variant,
    required this.type,
    required this.shape,
    required this.size,
    this.onChanged,
    this.onCompleted,
    super.validator,
  }) : super(
         initialValue: controller?.code ?? '',
         builder: (field) => (field as _OtpFieldState)._build(),
       );

  final int length;
  final AppOtpController? controller;
  final AppOtpCharset charset;
  final bool autoFocus;
  final bool obscureText;
  final bool readOnly;
  final AppVariant? variant;
  final AppInputType? type;
  final AppShape? shape;
  final AppSize? size;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;

  @override
  FormFieldState<String> createState() => _OtpFieldState();
}

class _OtpFieldState extends FormFieldState<String> {
  late List<TextEditingController> _cells;
  late List<FocusNode> _nodes;

  _OtpField get _field => widget as _OtpField;

  String get _code => _cells.map((cell) => cell.text).join();

  @override
  void initState() {
    super.initState();
    _createCells();
    _field.controller?.addListener(_onControllerChanged);
    final initial = _field.controller?.code ?? '';
    if (initial.isNotEmpty) {
      _applyCode(initial, moveFocus: false, notify: false);
    }
  }

  @override
  void didUpdateWidget(covariant FormField<String> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldField = oldWidget as _OtpField;
    if (_field.controller != oldField.controller) {
      oldField.controller?.removeListener(_onControllerChanged);
      _field.controller?.addListener(_onControllerChanged);
    }
    if (_field.length != oldField.length) {
      final code = _code;
      _disposeCells();
      _createCells();
      _applyCode(code, moveFocus: false, notify: false);
    }
  }

  @override
  void dispose() {
    _field.controller?.removeListener(_onControllerChanged);
    _disposeCells();
    super.dispose();
  }

  @override
  void reset() {
    for (final cell in _cells) {
      cell.clear();
    }
    _field.controller?._code = '';
    super.reset();
  }

  void _createCells() {
    _cells = List.generate(_field.length, (_) => TextEditingController());
    _nodes = List.generate(
      _field.length,
      (index) => FocusNode(onKeyEvent: (_, event) => _onKeyEvent(event, index)),
    );
    for (var index = 0; index < _field.length; index++) {
      _nodes[index].addListener(() => _onFocusChanged(index));
    }
  }

  void _disposeCells() {
    for (final cell in _cells) {
      cell.dispose();
    }
    for (final node in _nodes) {
      node.dispose();
    }
  }

  void _onFocusChanged(int index) {
    final cell = _cells[index];
    if (_nodes[index].hasFocus && cell.text.isNotEmpty) {
      cell.selection = TextSelection(
        baseOffset: 0,
        extentOffset: cell.text.length,
      );
    }
  }

  String _sanitize(String raw) {
    final text = raw.trim();
    return switch (_field.charset) {
      AppOtpCharset.numeric => text.replaceAll(RegExp(r'[^0-9]'), ''),
      AppOtpCharset.alphanumeric => text.replaceAll(
        RegExp(r'[^a-zA-Z0-9]'),
        '',
      ),
      AppOtpCharset.any => text,
    };
  }

  void _onCellChanged(String value, int index) {
    if (value.isEmpty) {
      _notifyChanged();
      if (index > 0) _nodes[index - 1].requestFocus();
      return;
    }

    final text = _sanitize(value);
    if (text.isEmpty) {
      _cells[index].clear();
      return;
    }

    HapticFeedback.selectionClick();

    if (text.length > 1) {
      _applyCode(text, from: index);
      return;
    }

    _cells[index].value = TextEditingValue(
      text: text,
      selection: const TextSelection.collapsed(offset: 1),
    );
    _notifyChanged();

    if (index < _field.length - 1) {
      _nodes[index + 1].requestFocus();
    } else {
      _nodes[index].unfocus();
    }
  }

  KeyEventResult _onKeyEvent(KeyEvent event, int index) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _cells[index].text.isEmpty &&
        index > 0) {
      _cells[index - 1].clear();
      _nodes[index - 1].requestFocus();
      _notifyChanged();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _applyCode(
    String raw, {
    int from = 0,
    bool moveFocus = true,
    bool notify = true,
  }) {
    final code = _sanitize(raw);
    final overwrite = code.length >= _field.length || from == 0;
    final start = overwrite ? 0 : from;

    for (var i = 0; i < _field.length; i++) {
      if (i >= start && i - start < code.length) {
        _cells[i].text = code[i - start];
      } else if (overwrite) {
        _cells[i].clear();
      }
    }

    if (moveFocus) {
      final firstEmpty = _cells.indexWhere((cell) => cell.text.isEmpty);
      if (firstEmpty == -1) {
        FocusManager.instance.primaryFocus?.unfocus();
      } else {
        _nodes[firstEmpty].requestFocus();
      }
    }

    if (notify) _notifyChanged();
  }

  void _notifyChanged() {
    final code = _code;
    _field.controller?._code = code;
    didChange(code);
    _field.onChanged?.call(code);
    if (code.length == _field.length) _field.onCompleted?.call(code);
  }

  void _onControllerChanged() {
    final code = _field.controller!.code;
    if (code == _code) return;
    final hadFocus = _nodes.any((node) => node.hasFocus);
    _applyCode(code, moveFocus: hadFocus);
  }

  Widget _build() {
    final base = AppInputStyle.decoration(
      context,
      variant: _field.variant,
      type: _field.type,
      shape: _field.shape,
      size: _field.size,
      enabled: _field.enabled,
    ).copyWith(counterText: '', contentPadding: EdgeInsets.zero);
    final decoration = hasError
        ? base.copyWith(
            enabledBorder: base.errorBorder,
            focusedBorder: base.focusedErrorBorder,
          )
        : base;

    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppDesign.space8,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: AppDesign.space12,
          children: [
            for (var index = 0; index < _field.length; index++)
              _OtpCell(
                controller: _cells[index],
                focusNode: _nodes[index],
                decoration: decoration,
                size: _field.size ?? AppInputStyle.config.size,
                charset: _field.charset,
                enabled: _field.enabled,
                readOnly: _field.readOnly,
                obscureText: _field.obscureText,
                autoFocus: _field.autoFocus && index == 0,
                autofill: index == 0,
                onText: (value) => _onCellChanged(value, index),
              ),
          ],
        ),
        if (hasError)
          Text(
            errorText!,
            textAlign: TextAlign.center,
            style: AppInputStyle.errorStyle(context),
          ),
      ],
    );
  }
}

class _OtpCell extends StatelessWidget {
  const _OtpCell({
    required this.controller,
    required this.focusNode,
    required this.decoration,
    required this.size,
    required this.charset,
    required this.enabled,
    required this.readOnly,
    required this.obscureText,
    required this.autoFocus,
    required this.autofill,
    required this.onText,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final InputDecoration decoration;
  final AppSize size;
  final AppOtpCharset charset;
  final bool enabled;
  final bool readOnly;
  final bool obscureText;
  final bool autoFocus;
  final bool autofill;
  final ValueChanged<String> onText;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (width, textStyle) = switch (size) {
      AppSize.small => (
        AppDesign.space32 + AppDesign.space8,
        textTheme.titleMedium,
      ),
      AppSize.medium => (AppDesign.space48, textTheme.titleLarge),
      AppSize.large => (
        AppDesign.space48 + AppDesign.space8,
        textTheme.headlineSmall,
      ),
    };

    return SizedBox(
      width: width,
      height: width + AppDesign.space8,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        enabled: enabled,
        readOnly: readOnly,
        autofocus: autoFocus,
        textAlign: TextAlign.center,
        textAlignVertical: TextAlignVertical.center,
        style: textStyle,
        keyboardType: charset == AppOtpCharset.numeric
            ? TextInputType.number
            : TextInputType.text,
        obscureText: obscureText,
        autocorrect: false,
        enableSuggestions: false,
        autofillHints: autofill ? const [AutofillHints.oneTimeCode] : null,
        decoration: decoration,
        onChanged: onText,
      ),
    );
  }
}
''';

  /// Returns the generated appScreenLock template.
  static String appScreenLock() => r'''
import 'package:material_ui/material_ui.dart';

/// Wraps a screen (or any subtree) and, while [locked] is true, blocks both
/// back navigation (via [PopScope]) and all touch input (via [AbsorbPointer]) —
/// the reusable "freeze the screen while an action is in flight" widget.
class AppScreenLock extends StatelessWidget {
  const AppScreenLock({
    super.key,
    required this.locked,
    required this.child,
    this.dim = false,
    this.showProgress = false,
    this.onBlockedPop,
  });

  /// While true, back navigation and all pointer input are blocked.
  final bool locked;
  final Widget child;

  /// Paints a translucent scrim over [child] while locked.
  final bool dim;

  /// Centers a [CircularProgressIndicator] over [child] while locked.
  final bool showProgress;

  /// Called when the user tries to leave (back gesture / button) but [locked]
  /// blocked it — e.g. to flash a "Please wait..." toast.
  final VoidCallback? onBlockedPop;

  @override
  Widget build(BuildContext context) {
    Widget content = AbsorbPointer(absorbing: locked, child: child);

    if (locked && (dim || showProgress)) {
      content = Stack(
        children: [
          content,
          Positioned.fill(
            child: ColoredBox(
              color: dim
                  ? Theme.of(context).colorScheme.scrim.withValues(alpha: 0.4)
                  : Colors.transparent,
              child: showProgress
                  ? const Center(child: CircularProgressIndicator())
                  : null,
            ),
          ),
        ],
      );
    }

    return PopScope(
      canPop: !locked,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onBlockedPop?.call();
      },
      child: content,
    );
  }
}
''';

  /// Returns the generated appLoadingData template.
  static String appLoadingData() => r'''
import 'package:material_ui/material_ui.dart';

class AppLoadingData extends StatelessWidget {
  const AppLoadingData({super.key, this.appBar});
  final bool? appBar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar == true ? AppBar() : null,
      body: const Center(child: CircularProgressIndicator.adaptive()),
    );
  }
}
''';

  /// Returns the generated appLoadingAction template.
  static String appLoadingAction() => r'''
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_design.dart';

const _kWaitingMessages = [
  'We are processing your request...',
  'Still processing...',
  'Almost done...',
  'Thank you for your patience...',
];

class AppLoadingActionOverlay extends StatefulWidget {
  const AppLoadingActionOverlay({
    super.key,
    required this.isLoading,
    required this.child,
  });

  final bool isLoading;
  final Widget child;

  @override
  State<AppLoadingActionOverlay> createState() =>
      _AppLoadingActionOverlayState();
}

class _AppLoadingActionOverlayState extends State<AppLoadingActionOverlay> {
  Timer? _initialTimer;
  Timer? _cycleTimer;
  String? _currentMessage;
  int _messageIndex = 0;

  @override
  void initState() {
    super.initState();
    // Mounted already loading: didUpdateWidget only sees a false-to-true change.
    if (widget.isLoading) _startTimers();
  }

  @override
  void didUpdateWidget(AppLoadingActionOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.isLoading && !oldWidget.isLoading) {
      _startTimers();
    } else if (!widget.isLoading && oldWidget.isLoading) {
      _clearTimers();
    }
  }

  @override
  void dispose() {
    _clearTimers();
    super.dispose();
  }

  void _startTimers() {
    _messageIndex = 0;
    _currentMessage = null;

    _initialTimer = Timer(const Duration(seconds: 4), () {
      if (!mounted) return;
      setState(() => _currentMessage = _kWaitingMessages[_messageIndex]);

      _cycleTimer = Timer.periodic(const Duration(seconds: 3), (_) {
        if (!mounted) return;
        _messageIndex = (_messageIndex + 1) % _kWaitingMessages.length;
        setState(() => _currentMessage = _kWaitingMessages[_messageIndex]);
      });
    });
  }

  void _clearTimers() {
    _initialTimer?.cancel();
    _cycleTimer?.cancel();
    _initialTimer = null;
    _cycleTimer = null;
    _currentMessage = null;
    _messageIndex = 0;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (widget.isLoading) ...[
          ModalBarrier(
            dismissible: false,
            color: Theme.of(context).colorScheme.scrim.withValues(alpha: 0.54),
          ),
          Center(
            child: Card(
              margin: AppDesign.padding24,
              child: Padding(
                padding: AppDesign.padding24,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppDesign.space16,
                  children: [
                    const CircularProgressIndicator(),
                    if (_currentMessage != null)
                      AnimatedSwitcher(
                        duration: AppDesign.duration300,
                        child: Text(
                          _currentMessage!,
                          key: ValueKey(_currentMessage),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
''';

  /// Returns the generated emptyView template.
  static String emptyView() => r'''
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_design.dart';

class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    this.title = 'Nothing here yet',
    this.message = 'No items are available right now.',
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
    this.onRefresh,
  });

  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Reloads when the user pulls down.
  final RefreshCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onRefresh = this.onRefresh;

    return LayoutBuilder(
      builder: (context, constraints) {
        final content = Padding(
          padding: AppDesign.padding24,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: AppDesign.iconLarge * 2,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: AppDesign.space16),
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppDesign.space8),
              Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: AppDesign.space24),
                FilledButton(onPressed: onAction, child: Text(actionLabel!)),
              ],
            ],
          ),
        );
        if (onRefresh != null && constraints.hasBoundedHeight) {
          return RefreshIndicator.adaptive(
            onRefresh: onRefresh,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(child: content),
              ),
            ),
          );
        }
        return Center(
          child: constraints.hasBoundedHeight
              ? SingleChildScrollView(child: content)
              : content,
        );
      },
    );
  }
}
''';

  /// Returns the generated errorView template.
  static String errorView() => r'''
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_design.dart';

/// Inline error state — a centered icon, title, message and optional retry.
class ErrorView extends StatelessWidget {
  const ErrorView({
    super.key,
    this.title = 'Something went wrong',
    this.message,
    this.icon = Icons.error_outline,
    this.onRetry,
  });

  final String title;
  final String? message;
  final IconData icon;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final content = Padding(
          padding: AppDesign.padding24,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: AppDesign.iconLarge * 2,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: AppDesign.space16),
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppDesign.space8),
              Text(
                message ?? 'An unknown error occurred',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              if (onRetry != null) ...[
                const SizedBox(height: AppDesign.space24),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Try again'),
                ),
              ],
            ],
          ),
        );
        return Center(
          child: constraints.hasBoundedHeight
              ? SingleChildScrollView(child: content)
              : content,
        );
      },
    );
  }
}
''';

  /// Returns the generated appIconButton template.
  static String appIconButton() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';
import '../app_variants.dart';

export '../app_variants.dart';

/// Fill treatment of [AppIconButton] — how the variant color is applied.
enum AppIconButtonType { filled, tonal, outlined, ghost }

/// Corner shape of the tap target.
enum AppIconButtonShape { square, rounded, circle }

typedef _IconButtonSizeConfig = ({double container, double icon});

/// A tappable icon — [AppLeadingIcon]'s interactive sibling.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.variant = AppVariant.primary,
    this.type = AppIconButtonType.ghost,
    this.shape,
    this.size = AppSize.medium,
    this.tooltip,
    this.semanticLabel,
    this.isLoading = false,
    this.color,
  });

  final IconData icon;

  /// Tap handler; null disables the button.
  final VoidCallback? onPressed;
  final AppVariant variant;
  final AppIconButtonType type;

  /// Null: a circle, or a square in a square app.
  final AppIconButtonShape? shape;
  final AppSize size;

  AppIconButtonShape get _shape =>
      shape ??
      (AppDesign.squareCorners
          ? AppIconButtonShape.square
          : AppIconButtonShape.circle);

  /// Long-press label.
  final String? tooltip;

  /// What a screen reader announces.
  final String? semanticLabel;

  /// Replaces the icon with a spinner and ignores taps, keeping the same size
  /// so the surrounding layout doesn't jump.
  final bool isLoading;

  /// Overrides [variant]'s accent color.
  final Color? color;

  static const double _outlinedBorderWidth = 1.5;

  /// The painted dimension for [size] — the colored circle or rounded square
  /// the eye sees, which at [AppSize.small] is deliberately smaller
  /// than what a finger can hit.
  static double dimensionOf(AppSize size) => switch (size) {
    AppSize.small => 32.0,
    AppSize.medium => AppDesign.touchTarget,
    AppSize.large => AppDesign.touchTarget + 16,
  };

  /// The space the button actually occupies: [dimensionOf], or Material's
  /// minimum touch target when the painted shape is smaller than that.
  static double tapTargetOf(AppSize size) {
    final painted = dimensionOf(size);
    return painted < AppDesign.touchTarget ? AppDesign.touchTarget : painted;
  }

  _IconButtonSizeConfig _sizeConfig() => (
    container: dimensionOf(size),
    icon: switch (size) {
      AppSize.small => AppDesign.iconSmall,
      AppSize.medium => AppDesign.iconMedium,
      AppSize.large => AppDesign.iconLarge,
    },
  );

  (Color, Color) _colorsOf(ThemeData theme) {
    final override = color;
    if (override != null) {
      return (
        override,
        override.computeLuminance() > 0.179 ? Colors.black : Colors.white,
      );
    }
    return switch (variant) {
      AppVariant.primary => (
        theme.colorScheme.primary,
        theme.colorScheme.onPrimary,
      ),
      AppVariant.secondary => (
        theme.colorScheme.onSurface,
        theme.colorScheme.surface,
      ),
      AppVariant.tertiary => (
        theme.colorScheme.onSurfaceVariant,
        theme.colorScheme.surface,
      ),
      AppVariant.danger => (theme.colorScheme.error, theme.colorScheme.onError),
    };
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: _isEnabled,
    label: semanticLabel ?? tooltip,
    child: _withTapTarget(_withTooltip(_button(context.theme))),
  );

  bool get _isEnabled => onPressed != null && !isLoading;

  void _press() {
    HapticFeedback.selectionClick();
    onPressed!();
  }

  Widget _button(ThemeData theme) {
    final sizeConfig = _sizeConfig();
    final (background, foreground) = _fillOf(theme);

    return Material(
      color: background,
      clipBehavior: Clip.antiAlias,
      shape: _outlineOf(foreground),
      child: InkWell(
        onTap: _isEnabled ? _press : null,
        child: SizedBox.square(
          dimension: sizeConfig.container,
          child: isLoading
              ? Center(
                  child: SizedBox.square(
                    dimension: sizeConfig.icon,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: foreground,
                    ),
                  ),
                )
              : Icon(icon, size: sizeConfig.icon, color: foreground),
        ),
      ),
    );
  }

  (Color background, Color foreground) _fillOf(ThemeData theme) {
    final (accent, onAccent) = _colorsOf(theme);
    final (background, foreground) = switch (type) {
      AppIconButtonType.filled => (accent, onAccent),
      AppIconButtonType.tonal => (
        Color.alphaBlend(
          accent.withValues(alpha: AppDesign.tonalOpacity),
          theme.colorScheme.surface,
        ),
        accent,
      ),
      AppIconButtonType.outlined ||
      AppIconButtonType.ghost => (Colors.transparent, accent),
    };
    if (_isEnabled) return (background, foreground);
    return (
      // Scaled, not set: setting an alpha on Colors.transparent paints black.
      background.withValues(alpha: background.a * AppDesign.disabledOpacity),
      foreground.withValues(alpha: AppDesign.disabledOpacity),
    );
  }

  ShapeBorder _outlineOf(Color foreground) {
    final side = type == AppIconButtonType.outlined
        ? BorderSide(color: foreground, width: _outlinedBorderWidth)
        : BorderSide.none;
    return switch (_shape) {
      AppIconButtonShape.circle => CircleBorder(side: side),
      AppIconButtonShape.square => RoundedRectangleBorder(side: side),
      AppIconButtonShape.rounded => RoundedRectangleBorder(
        borderRadius: AppDesign.borderRadius12,
        side: side,
      ),
    };
  }

  Widget _withTooltip(Widget button) => tooltip == null
      ? button
      : Tooltip(
          message: tooltip!,
          // The name is already read from Semantics.
          excludeFromSemantics: true,
          child: button,
        );

  /// Grows a small button's touch area without growing the button.
  Widget _withTapTarget(Widget button) {
    final target = tapTargetOf(size);
    if (target == _sizeConfig().container) return button;
    return SizedBox.square(
      dimension: target,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: _isEnabled ? _press : null,
        child: Center(child: button),
      ),
    );
  }
}
''';

  /// Returns the generated appFab template.
  static String appFab() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_button.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';

/// The screen's one primary action, wearing [AppVariant] so it matches
/// the buttons inside the screen it floats over.
class AppFab extends StatelessWidget {
  const AppFab({
    super.key,
    required this.icon,
    this.onPressed,
    this.label,
    this.variant = AppVariant.primary,
    this.type = AppButtonType.filled,
    this.shape = AppShape.rounded,
    this.isLoading = false,
    this.mini = false,
    this.tooltip,
    this.heroTag,
  });

  final IconData icon;

  /// Pass null to render the FAB disabled.
  final VoidCallback? onPressed;

  /// Turns the circle into an extended pill.
  final String? label;

  final AppVariant variant;

  /// [AppButtonType.filled] is the FAB Material describes;
  /// [AppButtonType.outlined] and [AppButtonType.ghost] give the quieter
  /// version a screen with its own strong content sometimes wants.
  final AppButtonType type;
  final AppShape shape;

  final bool isLoading;

  /// The smaller circle, for a dense screen.
  final bool mini;

  /// Falls back to [label] on the extended form.
  final String? tooltip;

  /// Only needed when two FABs can be on screen at once, or across a route
  /// transition: Flutter animates same-tag heroes into each other and throws if
  /// it finds two.
  final Object? heroTag;

  (Color, Color) _colorsOf(BuildContext context) {
    final colorScheme = context.colorScheme;
    final (accent, onAccent) = switch (variant) {
      AppVariant.primary => (colorScheme.primary, colorScheme.onPrimary),
      AppVariant.secondary => (colorScheme.secondary, colorScheme.onSecondary),
      AppVariant.tertiary => (colorScheme.tertiary, colorScheme.onTertiary),
      AppVariant.danger => (colorScheme.error, colorScheme.onError),
    };

    return switch (type) {
      AppButtonType.filled => (accent, onAccent),
      AppButtonType.outlined ||
      AppButtonType.ghost => (colorScheme.surfaceContainerLowest, accent),
    };
  }

  @override
  Widget build(BuildContext context) {
    final enabled = !isLoading && onPressed != null;
    final (background, foreground) = _colorsOf(context);
    final disabled = onPressed == null;
    final resolvedBackground = disabled
        ? background.withValues(alpha: background.a * 0.35)
        : background;
    final elevation = type == AppButtonType.ghost || disabled ? 0.0 : null;

    final child = isLoading
        ? SizedBox.square(
            dimension: AppDesign.iconMedium,
            child: CircularProgressIndicator(strokeWidth: 2, color: foreground),
          )
        : Icon(icon, color: foreground);

    void handlePress() {
      HapticFeedback.selectionClick();
      onPressed!();
    }

    final border = RoundedRectangleBorder(
      borderRadius: shape.radius(rounded: AppDesign.borderRadius16),
      side: type == AppButtonType.outlined
          ? BorderSide(color: foreground, width: 1.5)
          : BorderSide.none,
    );

    final resolvedLabel = label;
    if (resolvedLabel == null) {
      return FloatingActionButton(
        onPressed: enabled ? handlePress : null,
        backgroundColor: resolvedBackground,
        foregroundColor: foreground,
        elevation: elevation,
        disabledElevation: elevation,
        mini: mini,
        shape: border,
        tooltip: tooltip,
        heroTag: heroTag,
        child: child,
      );
    }

    return FloatingActionButton.extended(
      onPressed: enabled ? handlePress : null,
      backgroundColor: resolvedBackground,
      foregroundColor: foreground,
      elevation: elevation,
      disabledElevation: elevation,
      shape: border,
      tooltip: tooltip ?? resolvedLabel,
      heroTag: heroTag,
      icon: child,
      label: Text(
        resolvedLabel,
        style: context.textTheme.titleSmall?.copyWith(
          color: foreground,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
''';

  /// Returns the generated appAppBar template.
  static String appAppBar() => r'''
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';
import '../buttons/app_icon_button.dart';

/// The app's [AppBar]: one title treatment, an optional supporting line, and a
/// back button that only appears when there is something to go back to.
class AppAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AppAppBar({
    super.key,
    this.title,
    this.subtitle,
    this.leading,
    this.actions = const [],
    this.centerTitle = false,
    this.showBack = true,
    this.onBack,
    this.bottom,
    this.backgroundColor,
    this.backIcon = Icons.arrow_back,
    this.backVariant = AppVariant.primary,
    this.backType = AppIconButtonType.tonal,
    this.backShape,
    this.backSize = AppSize.medium,
  });

  final String? title;

  /// Small supporting line under [title] — a count, a status, a date.
  final String? subtitle;

  /// Replaces the automatic back button entirely.
  final Widget? leading;
  final List<Widget> actions;
  final bool centerTitle;

  /// Shows a back button when the route can actually pop.
  final bool showBack;

  /// Overrides the default `Navigator.maybePop` — e.g. to confirm unsaved work.
  final VoidCallback? onBack;

  /// A [TabBar] or any other bar below the toolbar.
  final PreferredSizeWidget? bottom;

  /// Null leaves the bar to `appBarTheme`, which is where an app decides what
  /// all of its bars look like.
  final Color? backgroundColor;

  /// Swap for `Icons.arrow_back_ios_new` on an iOS-leaning design, or
  /// `Icons.close` when the screen reads as a dismissable sheet.
  final IconData backIcon;

  /// Color role of the back button.
  final AppVariant backVariant;

  /// How the back button wears its color.
  final AppIconButtonType backType;
  final AppIconButtonShape? backShape;
  final AppSize backSize;

  @override
  Size get preferredSize => Size.fromHeight(
    kToolbarHeight +
        (subtitle == null ? 0 : AppDesign.space12) +
        (bottom?.preferredSize.height ?? 0),
  );

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final canPop = Navigator.of(context).canPop();
    final showsOwnBack = leading == null && showBack && canPop;

    return AppBar(
      backgroundColor: backgroundColor,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0.5,
      centerTitle: centerTitle,
      toolbarHeight: preferredSize.height - (bottom?.preferredSize.height ?? 0),
      automaticallyImplyLeading: false,
      // The default 56pt leading slot clips the larger button sizes.
      leadingWidth: showsOwnBack
          ? AppIconButton.tapTargetOf(backSize) + AppDesign.space16
          : null,
      leading:
          leading ??
          (showsOwnBack
              ? Center(
                  child: AppIconButton(
                    icon: backIcon,
                    onPressed: onBack ?? () => Navigator.maybePop(context),
                    variant: backVariant,
                    type: backType,
                    shape: backShape,
                    size: backSize,
                    tooltip: MaterialLocalizations.of(context)
                        .backButtonTooltip,
                  ),
                )
              : null),
      title: title == null
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: centerTitle
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: [
                Text(
                  title!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge,
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
      actions: actions,
      bottom: bottom,
    );
  }
}
''';

  /// Returns the generated appBanner template.
  static String appBanner() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../config/theme/app_status_colors.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';
import '../buttons/app_icon_button.dart';
import '../indicators/app_tag.dart';

/// An inline status message — the calm, persistent counterpart to AppToast.
class AppBanner extends StatelessWidget {
  const AppBanner({
    super.key,
    required this.message,
    this.title,
    this.status = AppTagStatus.info,
    this.type = AppTagType.tonal,
    this.shape = AppShape.rounded,
    this.icon,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
    this.dismissIcon = Icons.close,
    this.dismissType = AppIconButtonType.ghost,
    this.dismissShape,
  });

  final String message;

  /// Optional bold first line.
  final String? title;
  final AppTagStatus status;
  final AppTagType type;
  final AppShape shape;

  /// Overrides the status's default icon.
  final IconData? icon;

  /// Inline text action — "Retry", "Verify now".
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Shows a close button when set.
  final VoidCallback? onDismiss;

  final IconData dismissIcon;

  /// How the dismiss button wears the [status] color.
  final AppIconButtonType dismissType;
  final AppIconButtonShape? dismissShape;

  static const double _fillOpacity = 0.10;
  static const double _borderOpacity = 0.35;

  Color _colorOf(ThemeData theme) => switch (status) {
    AppTagStatus.neutral => theme.colorScheme.onSurfaceVariant,
    AppTagStatus.success => AppStatusColors.of(theme).success,
    AppTagStatus.warning => AppStatusColors.of(theme).warning,
    AppTagStatus.error => theme.colorScheme.error,
    AppTagStatus.info => AppStatusColors.of(theme).info,
  };

  IconData _iconOf() => switch (status) {
    AppTagStatus.neutral => Icons.info_outline,
    AppTagStatus.success => Icons.check_circle_outline,
    AppTagStatus.warning => Icons.warning_amber_outlined,
    AppTagStatus.error => Icons.error_outline,
    AppTagStatus.info => Icons.info_outline,
  };

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final color = _colorOf(theme);
    final foreground = type == AppTagType.filled ? _onFill(color) : color;

    return Container(
      padding: AppDesign.padding12,
      decoration: BoxDecoration(
        color: switch (type) {
          AppTagType.tonal => color.withValues(alpha: _fillOpacity),
          AppTagType.filled => color,
          AppTagType.outlined => Colors.transparent,
        },
        borderRadius: shape.radius(),
        border: Border.all(
          color: type == AppTagType.tonal
              ? color.withValues(alpha: _borderOpacity)
              : color,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon ?? _iconOf(),
            color: foreground,
            size: AppDesign.iconMedium,
          ),
          const SizedBox(width: AppDesign.space12),
          Expanded(child: _texts(theme, foreground)),
          if (onDismiss != null) ...[
            const SizedBox(width: AppDesign.space4),
            AppIconButton(
              icon: dismissIcon,
              onPressed: onDismiss,
              color: foreground,
              type: dismissType,
              shape: dismissShape,
              size: AppSize.small,
              tooltip: 'Dismiss',
            ),
          ],
        ],
      ),
    );
  }

  static Color _onFill(Color fill) =>
      fill.computeLuminance() > 0.179 ? Colors.black : Colors.white;

  Widget _texts(ThemeData theme, Color foreground) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (title != null) ...[
        Text(
          title!,
          style: theme.textTheme.titleSmall?.copyWith(color: foreground),
        ),
        const SizedBox(height: 2),
      ],
      Text(
        message,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: type == AppTagType.filled
              ? foreground
              : theme.colorScheme.onSurface,
        ),
      ),
      if (actionLabel != null && onAction != null) ...[
        const SizedBox(height: AppDesign.space4),
        _actionButton(foreground),
      ],
    ],
  );

  Widget _actionButton(Color foreground) => TextButton(
    onPressed: () {
      HapticFeedback.selectionClick();
      onAction!();
    },
    style: TextButton.styleFrom(
      foregroundColor: foreground,
      padding: const EdgeInsets.symmetric(horizontal: AppDesign.space8),
      visualDensity: VisualDensity.compact,
    ),
    child: Text(actionLabel!),
  );
}
''';

  /// Returns the generated appProgressBar template.
  static String appProgressBar() => r'''
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';
import '../app_variants.dart';

export '../app_variants.dart';

/// A linear progress bar colored from [AppVariant].
class AppProgressBar extends StatelessWidget {
  const AppProgressBar({
    super.key,
    this.value,
    this.label,
    this.variant,
    this.size = AppSize.medium,
    this.shape = AppShape.pill,
    this.showPercent = false,
  });

  /// 0..1 (clamped), or null for an indeterminate bar.
  final double? value;

  /// Caption above the bar, e.g. "Uploading photo".
  final String? label;
  final AppVariant? variant;
  final AppSize size;
  final AppShape shape;

  /// Shows the rounded percentage at the end of the caption row.
  final bool showPercent;

  static const double _trackOpacity = 0.15;

  double get _thickness => switch (size) {
    AppSize.small => 4,
    AppSize.medium => 8,
    AppSize.large => 12,
  };

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final accent = AppAccent.orNull(context, variant);
    final progress = value?.clamp(0.0, 1.0).toDouble();
    final percent = progress == null ? null : (progress * 100).round();

    final bar = ClipRRect(
      borderRadius: shape.radius(rounded: AppDesign.borderRadius4),
      child: LinearProgressIndicator(
        value: progress,
        minHeight: _thickness,
        color: accent,
        backgroundColor: accent?.withValues(alpha: _trackOpacity),
        semanticsLabel: label,
        semanticsValue: percent == null ? null : '$percent%',
      ),
    );

    final showsCaption = label != null || (showPercent && percent != null);
    if (!showsCaption) return bar;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Excluded: the bar above already says both, so a screen reader would read them twice.
        ExcludeSemantics(
          child: Row(
            children: [
              if (label != null)
                Expanded(
                  child: Text(
                    label!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              if (showPercent && percent != null)
                Text(
                  '$percent%',
                  style: theme.textTheme.labelMedium?.copyWith(color: accent),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppDesign.space4),
        bar,
      ],
    );
  }
}
''';

  /// Returns the generated appSearchField template.
  ///
  /// [stateManagement] only decides where the class doc sends a remote search
  /// to throttle keystrokes: a bloc does it in an `EventTransformer` on the
  /// event, so pointing it at `DebouncerService` too would debounce twice.
  static String appSearchField({
    StateManagement stateManagement = StateManagement.riverpod,
  }) {
    final debounceDoc = stateManagement.isBloc
        ? '''/// search, debounce the event rather than the callback: pass an
/// `EventTransformer` to the `on<...>` that runs the query — the bloc your
/// feature was generated with carries the sketch.'''
        : '''/// search, put a debouncer between them (see
/// core/services/debouncer_service.dart) so you aren't firing a request per
/// keystroke.''';

    return '''
import 'package:material_ui/material_ui.dart';

import '../buttons/app_icon_button.dart';
import './app_input_style.dart';

/// A search field: leading search icon, plus a clear button that appears only
/// once there is something to clear.
$debounceDoc
$_appSearchFieldBody''';
  }

  static const String _appSearchFieldBody =
      r'''class AppSearchField extends StatefulWidget {
  const AppSearchField({
    super.key,
    this.controller,
    this.hint = 'Search',
    this.onChanged,
    this.onSubmitted,
    this.variant,
    this.type,
    this.shape,
    this.size,
    this.autofocus = false,
    this.enabled = true,
    this.searchIcon = Icons.search,
    this.clearIcon = Icons.close,
    this.clearVariant = AppVariant.primary,
    this.clearType = AppIconButtonType.ghost,
    this.clearShape,
  });

  /// Optional external controller — pass one to read or clear the query from
  /// outside.
  final TextEditingController? controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final AppVariant? variant;
  final AppInputType? type;
  final AppShape? shape;
  final AppSize? size;
  final bool autofocus;
  final bool enabled;

  /// The leading icon.
  final IconData searchIcon;

  final IconData clearIcon;
  final AppVariant clearVariant;

  /// How the clear button wears its color.
  final AppIconButtonType clearType;
  final AppIconButtonShape? clearShape;

  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField> {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController();

  late final bool _ownsController = widget.controller == null;

  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _hasText = _controller.text.isNotEmpty;
    _controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final hasText = _controller.text.isNotEmpty;
    if (hasText != _hasText) setState(() => _hasText = hasText);
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      enabled: widget.enabled,
      autofocus: widget.autofocus,
      textInputAction: TextInputAction.search,
      style: AppInputStyle.textStyle(context, size: widget.size),
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      decoration: AppInputStyle.decoration(
        context,
        variant: widget.variant,
        type: widget.type,
        shape: widget.shape,
        size: widget.size,
        hint: widget.hint,
        enabled: widget.enabled,
        prefixIcon: Icon(widget.searchIcon),
        suffixIcon: _hasText
            ? AppIconButton(
                icon: widget.clearIcon,
                onPressed: _clear,
                variant: widget.clearVariant,
                type: widget.clearType,
                shape: widget.clearShape,
                size: AppSize.small,
                tooltip: 'Clear',
              )
            : null,
      ),
    );
  }
}
''';

  /// Returns the generated appStepper template.
  static String appStepper() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';
import './app_input_style.dart';

/// A quantity stepper — "− 2 +".
class AppStepper extends StatelessWidget {
  const AppStepper({
    super.key,
    required this.value,
    this.onChanged,
    this.min = 0,
    this.max = 99,
    this.step = 1,
    this.variant,
    this.type,
    this.shape = AppShape.pill,
    this.size,
    this.readOnly = false,
  });

  final int value;

  /// Leave it out — or pass null — to render the whole stepper disabled.
  final ValueChanged<int>? onChanged;

  final int min;
  final int max;

  /// How much one tap moves the value.
  final int step;
  final AppVariant? variant;

  /// Null draws both the fill and the border.
  final AppInputType? type;
  final AppShape shape;
  final AppSize? size;

  /// Shows the count at full strength but refuses to change it — see
  /// [ReadOnlyGate].
  final bool readOnly;

  bool get _live => onChanged != null || readOnly;

  static const double _fillOpacity = 0.06;
  static const double _borderOpacity = 0.25;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final accent = AppInputStyle.accentOrNull(context, variant);
    final sizeConfig = AppInputStyle.configOf(size);
    final live = _live;

    final foreground =
        accent ?? theme.iconTheme.color ?? theme.colorScheme.onSurface;
    final baseFill =
        theme.inputDecorationTheme.fillColor ?? theme.colorScheme.surface;
    final fill = accent == null
        ? baseFill
        : Color.alphaBlend(accent.withValues(alpha: _fillOpacity), baseFill);

    final edge = BorderSide(
      color: foreground.withValues(alpha: _borderOpacity),
    );

    void emit(int next) {
      HapticFeedback.selectionClick();
      onChanged?.call(next.clamp(min, max));
    }

    return ReadOnlyGate(
      readOnly: readOnly,
      child: Container(
        decoration: BoxDecoration(
          color: type == null || type == AppInputType.filled ? fill : null,
          borderRadius: type == AppInputType.underline ? null : shape.radius(),
          border: switch (type) {
            AppInputType.filled => null,
            AppInputType.underline => Border(bottom: edge),
            AppInputType.outlined || null => Border.fromBorderSide(edge),
          },
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StepButton(
              icon: Icons.remove,
              tooltip: 'Decrease',
              color: foreground,
              iconSize: sizeConfig.iconSize,
              disabledOpacity: AppDesign.disabledOpacity,
              onTap: live && value > min ? () => emit(value - step) : null,
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: AppDesign.space32),
              child: Text(
                '$value',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: sizeConfig.fontSize,
                  color: live
                      ? theme.colorScheme.onSurface
                      : theme.colorScheme.onSurface.withValues(
                          alpha: AppDesign.disabledOpacity,
                        ),
                ),
              ),
            ),
            _StepButton(
              icon: Icons.add,
              tooltip: 'Increase',
              color: foreground,
              iconSize: sizeConfig.iconSize,
              disabledOpacity: AppDesign.disabledOpacity,
              onTap: live && value < max ? () => emit(value + step) : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.iconSize,
    required this.disabledOpacity,
    required this.onTap,
  });

  final IconData icon;

  /// Names the button.
  final String tooltip;

  final Color color;
  final double iconSize;
  final double disabledOpacity;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: onTap != null,
        label: tooltip,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppDesign.touchTarget,
              minHeight: AppDesign.touchTarget,
            ),
            child: Icon(
              icon,
              size: iconSize,
              color: onTap == null
                  ? color.withValues(alpha: disabledOpacity)
                  : color,
            ),
          ),
        ),
      ),
    );
  }
}
''';

  /// Returns the generated appSectionHeader template.
  static String appSectionHeader() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';

/// A heading above a group of rows or cards: a title, an optional supporting
/// line, and an optional text action on the right ("See all", "Edit").
class AppSectionHeader extends StatelessWidget {
  const AppSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.padding = const EdgeInsets.symmetric(vertical: AppDesign.space8),
  });

  final String title;
  final String? subtitle;

  /// Trailing text action.
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;

    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                onAction!();
              },
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.primary,
                visualDensity: VisualDensity.compact,
              ),
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}
''';

  /// Returns the generated appExpansionTile template.
  static String appExpansionTile() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../config/theme/app_shadows.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';
import '../cards/app_card.dart';

export '../app_variants.dart';
export '../cards/app_card.dart' show AppCardType;

/// A collapsible section, themed to match [AppListTile] and [AppCard].
class AppExpansionTile extends StatelessWidget {
  const AppExpansionTile({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.leading,
    this.initiallyExpanded = false,
    this.onExpansionChanged,
    this.childrenPadding = AppDesign.padding12,
    this.type,
    this.variant,
    this.shape = AppShape.rounded,
  });

  final String title;
  final List<Widget> children;
  final String? subtitle;

  /// Usually an AppLeadingIcon.
  final Widget? leading;
  final bool initiallyExpanded;
  final ValueChanged<bool>? onExpansionChanged;
  final EdgeInsetsGeometry childrenPadding;

  /// Null draws no surface of its own.
  final AppCardType? type;

  /// Colors the title, the arrow and an [AppCardType.outlined] border.
  final AppVariant? variant;
  final AppShape shape;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final accent = AppAccent.orNull(context, variant);
    final radius = shape.radius();
    final border = RoundedRectangleBorder(
      borderRadius: radius,
      side: type == AppCardType.outlined
          ? BorderSide(color: accent ?? theme.colorScheme.outlineVariant)
          : BorderSide.none,
    );
    final background = switch (type) {
      AppCardType.elevated || AppCardType.filled =>
        theme.cardTheme.color ?? theme.colorScheme.surfaceContainerLow,
      AppCardType.outlined || null => Colors.transparent,
    };

    final tile = Theme(
      // ExpansionTile reads dividerColor only from the ambient theme.
      data: theme.copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        title: Text(
          title,
          style: theme.textTheme.bodyLarge?.copyWith(color: accent),
        ),
        subtitle: subtitle == null
            ? null
            : Text(
                subtitle!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
        leading: leading,
        initiallyExpanded: initiallyExpanded,
        onExpansionChanged: (expanded) {
          HapticFeedback.selectionClick();
          onExpansionChanged?.call(expanded);
        },
        shape: border,
        collapsedShape: border,
        backgroundColor: background,
        collapsedBackgroundColor: background,
        iconColor: accent,
        collapsedIconColor: accent,
        clipBehavior: Clip.antiAlias,
        tilePadding: const EdgeInsets.symmetric(horizontal: AppDesign.space12),
        childrenPadding: childrenPadding,
        expandedAlignment: AlignmentDirectional.centerStart,
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );

    if (type != AppCardType.elevated) return tile;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: context.shadows.card,
      ),
      child: tile,
    );
  }
}
''';

  /// Returns the generated appSingleScrollView template.
  static String appSingleScrollView() => r'''
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_design.dart';

/// The standard scrollable page body: one [SingleChildScrollView] with the safe
/// area, the page padding and the keyboard behaviour already decided, so
/// screens stop re-deciding them one at a time.
class AppSingleScrollView extends StatelessWidget {
  const AppSingleScrollView({
    super.key,
    required this.child,
    this.padding = AppDesign.paddingPage,
    this.safeArea = true,
    this.safeAreaTop = true,
    this.safeAreaBottom = true,
    this.safeAreaHorizontal = true,
    this.keyboardDismissBehavior = ScrollViewKeyboardDismissBehavior.onDrag,
    this.avoidKeyboard = false,
    this.fillViewport = false,
    this.alwaysScrollable = false,
    this.physics,
    this.controller,
    this.reverse = false,
  });

  final Widget child;

  /// Inset around [child], inside the safe area.
  final EdgeInsets padding;

  /// Master switch for the safe area.
  final bool safeArea;

  /// Whether the top inset is honoured.
  final bool safeAreaTop;

  /// Whether the bottom inset is honoured — the home indicator, mainly.
  final bool safeAreaBottom;

  /// Whether the side insets are honoured.
  final bool safeAreaHorizontal;

  /// What dragging does to an open keyboard.
  final ScrollViewKeyboardDismissBehavior keyboardDismissBehavior;

  /// Adds the keyboard's height to the bottom padding, so the content can
  /// scroll clear of it.
  final bool avoidKeyboard;

  /// Stretches [child] to at least the height of the viewport, so a short page
  /// can still push a footer down with a [Spacer] or an [Expanded] while a tall
  /// one scrolls as usual.
  final bool fillViewport;

  /// Lets the view scroll — and so bounce, and so drive a [RefreshIndicator] —
  /// even when the content is shorter than the viewport.
  final bool alwaysScrollable;

  final ScrollPhysics? physics;
  final ScrollController? controller;
  final bool reverse;

  Widget _scrollView(Widget content, EdgeInsets resolvedPadding) {
    return SingleChildScrollView(
      padding: resolvedPadding,
      controller: controller,
      reverse: reverse,
      keyboardDismissBehavior: keyboardDismissBehavior,
      physics:
          physics ??
          (alwaysScrollable ? const AlwaysScrollableScrollPhysics() : null),
      child: content,
    );
  }

  @override
  Widget build(BuildContext context) {
    final resolvedPadding = avoidKeyboard
        ? padding.copyWith(
            bottom: padding.bottom + MediaQuery.viewInsetsOf(context).bottom,
          )
        : padding;

    Widget scrollView = _scrollView(child, resolvedPadding);

    if (fillViewport) {
      scrollView = LayoutBuilder(
        builder: (context, constraints) {
          final available = constraints.hasBoundedHeight
              ? (constraints.maxHeight - resolvedPadding.vertical).clamp(
                  0.0,
                  double.infinity,
                )
              : 0.0;

          return _scrollView(
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: available),
              // A minimum height alone leaves an Expanded child unbounded, and it throws.
              child: IntrinsicHeight(child: child),
            ),
            resolvedPadding,
          );
        },
      );
    }

    if (!safeArea) return scrollView;

    return SafeArea(
      top: safeAreaTop,
      bottom: safeAreaBottom,
      left: safeAreaHorizontal,
      right: safeAreaHorizontal,
      // Otherwise the bottom inset collapses when the keyboard opens and the content jumps.
      maintainBottomViewPadding: true,
      child: scrollView,
    );
  }
}
''';

  /// Returns the generated appStepIndicator template.
  static String appStepIndicator() => r'''
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';
import '../app_variants.dart';

/// Shape of [AppStepIndicator].
enum AppStepIndicatorType { dots, bars, numbered }

/// Shows where the user is in a multi-step flow.
class AppStepIndicator extends StatelessWidget {
  const AppStepIndicator({
    super.key,
    required this.currentStep,
    required this.stepCount,
    this.labels = const [],
    this.type = AppStepIndicatorType.bars,
    this.variant,
    this.shape = AppShape.pill,
  });

  /// Zero-based index of the active step.
  final int currentStep;
  final int stepCount;

  /// Per-step captions.
  final List<String> labels;
  final AppStepIndicatorType type;
  final AppVariant? variant;

  /// Corners of the dots, the bars or the numbered steps.
  final AppShape shape;

  static const double _mutedOpacity = 0.2;

  @override
  Widget build(BuildContext context) {
    final accent = AppAccent.of(context, variant);

    final radius = shape.radius(rounded: AppDesign.borderRadius4);

    Color colorFor(int index) =>
        index <= currentStep ? accent : accent.withValues(alpha: _mutedOpacity);

    return switch (type) {
      AppStepIndicatorType.dots => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < stepCount; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppDesign.space4),
              child: AnimatedContainer(
                duration: AppDesign.duration200,
                height: AppDesign.space8,
                width: i == currentStep ? AppDesign.space24 : AppDesign.space8,
                decoration: BoxDecoration(
                  color: colorFor(i),
                  borderRadius: radius,
                ),
              ),
            ),
        ],
      ),
      AppStepIndicatorType.bars => Row(
        children: [
          for (var i = 0; i < stepCount; i++) ...[
            if (i > 0) const SizedBox(width: AppDesign.space4),
            Expanded(
              child: AnimatedContainer(
                duration: AppDesign.duration200,
                height: AppDesign.space4,
                decoration: BoxDecoration(
                  color: colorFor(i),
                  borderRadius: radius,
                ),
              ),
            ),
          ],
        ],
      ),
      AppStepIndicatorType.numbered => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < stepCount; i++)
            Expanded(
              child: _NumberedStep(
                index: i,
                currentStep: currentStep,
                accent: accent,
                radius: radius,
                label: i < labels.length ? labels[i] : null,
                lineBefore: i > 0 ? colorFor(i) : null,
                lineAfter: i < stepCount - 1 ? colorFor(i + 1) : null,
              ),
            ),
        ],
      ),
    };
  }
}

class _NumberedStep extends StatelessWidget {
  const _NumberedStep({
    required this.index,
    required this.currentStep,
    required this.accent,
    required this.radius,
    required this.label,
    required this.lineBefore,
    required this.lineAfter,
  });

  final int index;
  final int currentStep;
  final Color accent;
  final BorderRadius radius;
  final String? label;

  /// The connector halves either side of the circle; null at the ends.
  final Color? lineBefore;
  final Color? lineAfter;

  static Widget _line(Color? color) => Expanded(
    child: color == null
        ? const SizedBox.shrink()
        : Container(
            height: 2,
            margin: const EdgeInsets.symmetric(horizontal: AppDesign.space4),
            color: color,
          ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final isDone = index < currentStep;
    final isCurrent = index == currentStep;
    final reached = isDone || isCurrent;

    final onAccent = accent.computeLuminance() > 0.179
        ? Colors.black
        : Colors.white;

    final caption = label;
    final captionText = Text(
      caption ?? '',
      maxLines: 2,
      textAlign: TextAlign.center,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.labelSmall?.copyWith(
        color: reached
            ? theme.colorScheme.onSurface
            : theme.colorScheme.onSurfaceVariant,
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            _line(lineBefore),
            Container(
              width: AppDesign.space24,
              height: AppDesign.space24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: radius,
                color: reached ? accent : Colors.transparent,
                border: Border.all(
                  color: reached ? accent : accent.withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: isDone
                  ? Icon(Icons.check, size: 14, color: onAccent)
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${index + 1}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isCurrent
                              ? onAccent
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
            ),
            _line(lineAfter),
          ],
        ),
        if (caption != null) ...[
          const SizedBox(height: AppDesign.space4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppDesign.space4),
            child: caption.contains(' ')
                ? captionText
                : FittedBox(fit: BoxFit.scaleDown, child: captionText),
          ),
        ],
      ],
    );
  }
}
''';

  /// Returns the generated designSystemView template.
  ///
  /// [stateManagement] only decides whether the `AppAsyncView` section is
  /// there at all: the widget is Riverpod's, so a bloc project has no file to
  /// import and the section goes with it. The rest of the kit is
  /// stack-agnostic.
  static String designSystemView({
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
}
