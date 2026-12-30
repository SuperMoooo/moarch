/// Returns the generated appLeadingIcon template.
String appLeadingIconTemplate() => r'''
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';
import '../app_variants.dart';

export '../app_variants.dart';

/// Fill treatment of [AppLeadingIcon].
enum AppLeadingIconType { filled, tonal, outlined, plain }

/// Corner shape of the container.
enum AppLeadingIconShape { square, rounded, circle }

typedef _LeadingIconSizeConfig = ({double container, double icon});

/// A colored, rounded box with one centered icon: a leading visual for tiles,
/// cards and dialogs.
class AppLeadingIcon extends StatelessWidget {
  const AppLeadingIcon({
    super.key,
    required this.icon,
    this.variant = AppVariant.primary,
    this.type = AppLeadingIconType.tonal,
    this.shape = AppLeadingIconShape.rounded,
    this.size = AppSize.medium,
  });

  final IconData icon;
  final AppVariant variant;
  final AppLeadingIconType type;
  final AppLeadingIconShape shape;
  final AppSize size;

  static const double _outlinedBorderWidth = 1.5;

  _LeadingIconSizeConfig _sizeConfig() => switch (size) {
    AppSize.small => (container: 32.0, icon: AppDesign.iconSmall),
    AppSize.medium => (
      container: AppDesign.touchTarget,
      icon: AppDesign.iconMedium,
    ),
    AppSize.large => (
      container: AppDesign.touchTarget + 16,
      icon: AppDesign.iconLarge,
    ),
  };

  (Color, Color) _colorsOf(ThemeData theme) => switch (variant) {
    AppVariant.primary => (
      theme.colorScheme.primary,
      theme.colorScheme.onPrimary,
    ),
    AppVariant.secondary => (
      theme.colorScheme.secondary,
      theme.colorScheme.onSecondary,
    ),
    AppVariant.tertiary => (
      theme.colorScheme.tertiary,
      theme.colorScheme.onTertiary,
    ),
    AppVariant.danger => (theme.colorScheme.error, theme.colorScheme.onError),
  };

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final sizeConfig = _sizeConfig();
    final (accent, onAccent) = _colorsOf(theme);

    if (type == AppLeadingIconType.plain) {
      return Icon(icon, size: sizeConfig.icon, color: accent);
    }

    final (backgroundColor, iconColor) = switch (type) {
      AppLeadingIconType.filled => (accent, onAccent),
      AppLeadingIconType.tonal => (
        Color.alphaBlend(
          accent.withValues(alpha: AppDesign.tonalOpacity),
          theme.colorScheme.surface,
        ),
        accent,
      ),
      AppLeadingIconType.outlined => (Colors.transparent, accent),
      AppLeadingIconType.plain => (Colors.transparent, accent),
    };

    final isCircle = shape == AppLeadingIconShape.circle;

    return Container(
      width: sizeConfig.container,
      height: sizeConfig.container,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircle
            ? null
            : shape == AppLeadingIconShape.square
            ? BorderRadius.zero
            : AppDesign.borderRadius12,
        border: type == AppLeadingIconType.outlined
            ? Border.all(color: accent, width: _outlinedBorderWidth)
            : null,
      ),
      child: Icon(icon, size: sizeConfig.icon, color: iconColor),
    );
  }
}
''';
