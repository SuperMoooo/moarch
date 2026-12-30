/// Returns the generated appChoiceChip template.
String appChoiceChipTemplate() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_input_style.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';

/// Fill treatment of an unselected [AppChoiceChip].
enum AppChipType { filled, outlined }

/// A single selectable chip.
class AppChoiceChip extends StatelessWidget {
  const AppChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    this.onSelected,
    this.icon,
    this.variant,
    this.type = AppChipType.filled,
    this.shape = AppShape.pill,
    this.size,
    this.readOnly = false,
  });

  final String label;
  final bool selected;

  /// Leave it out — or pass null — to render the chip disabled.
  final ValueChanged<bool>? onSelected;

  final IconData? icon;
  final AppVariant? variant;
  final AppChipType type;
  final AppShape shape;

  /// Null leaves the text to `chipTheme`.
  final AppSize? size;

  /// Shows the chip at full strength but refuses to toggle it — see
  /// [ReadOnlyGate].
  final bool readOnly;

  bool get _live => onSelected != null || readOnly;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final accent = AppInputStyle.accentOrNull(context, variant);
    final onAccent = AppInputStyle.onAccentOrNull(context, variant);

    final fontSize = size == null
        ? null
        : AppInputStyle.configOf(size).fontSize;
    final isOutlined = type == AppChipType.outlined;

    return ReadOnlyGate(
      readOnly: readOnly,
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        avatar: icon == null
            ? null
            : Icon(
                icon,
                size: AppDesign.iconSmall,
                color: selected ? onAccent : accent,
              ),
        labelStyle: accent == null
            ? theme.chipTheme.labelStyle?.copyWith(fontSize: fontSize)
            : theme.textTheme.labelLarge?.copyWith(
                color: selected ? onAccent : theme.colorScheme.onSurface,
                fontSize: fontSize,
              ),
        selectedColor: accent,
        backgroundColor: isOutlined ? Colors.transparent : null,
        side: isOutlined
            ? BorderSide(color: accent ?? theme.colorScheme.outline)
            : accent == null
            ? null
            : BorderSide.none,
        shape: RoundedRectangleBorder(
          borderRadius: shape.radius(rounded: AppDesign.borderRadius8),
        ),
        // Null is what disables a ChoiceChip; there is no `enabled` flag.
        onSelected: _live
            ? (isSelected) {
                HapticFeedback.selectionClick();
                onSelected?.call(isSelected);
              }
            : null,
      ),
    );
  }
}
''';
