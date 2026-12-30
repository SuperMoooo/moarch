/// Returns the generated appBanner template.
String appBannerTemplate() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../config/theme/app_status_colors.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/constants/app_texts.dart';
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
              tooltip: AppTexts.of(context).dismiss,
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
