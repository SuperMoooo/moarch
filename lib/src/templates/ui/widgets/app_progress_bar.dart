/// Returns the generated appProgressBar template.
String appProgressBarTemplate() => r'''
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
