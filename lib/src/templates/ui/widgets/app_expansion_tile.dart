/// Returns the generated appExpansionTile template.
String appExpansionTileTemplate() => r'''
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
