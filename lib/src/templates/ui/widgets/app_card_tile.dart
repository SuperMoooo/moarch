/// Returns the generated appCardTile template.
String appCardTileTemplate() => r'''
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
