/// Returns the generated appListTile template.
String appListTileTemplate() => r'''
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
