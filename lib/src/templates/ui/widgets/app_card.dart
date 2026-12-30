/// Returns the generated appCard template.
String appCardTemplate() => r'''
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
