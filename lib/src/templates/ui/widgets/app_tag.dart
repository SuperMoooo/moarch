/// Returns the generated appTag template.
String appTagTemplate() => r'''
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
