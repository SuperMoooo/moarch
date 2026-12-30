/// Returns the generated appVariants template: the enums every widget's
/// `variant`, `shape` and `size` share, and the colors a variant stands for.
String appVariantsTemplate() => r'''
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
