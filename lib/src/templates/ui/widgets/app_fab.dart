/// Returns the generated appFab template.
String appFabTemplate() => r'''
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
