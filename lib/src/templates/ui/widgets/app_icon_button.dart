/// Returns the generated appIconButton template.
String appIconButtonTemplate() => r'''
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
