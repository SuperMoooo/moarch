/// Returns the generated appCheckbox template.
String appCheckboxTemplate() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_input_style.dart';

/// A [Checkbox] sized from [AppSize] so it reads as part of the same input
/// family.
class AppCheckbox extends StatelessWidget {
  const AppCheckbox({
    super.key,
    required this.value,
    this.onChanged,
    this.variant,
    this.size,
    this.shape,
    this.tristate = false,
    this.readOnly = false,
    this.dense = false,
  });

  final bool? value;

  /// Drops the 48dp tap target down to the box.
  final bool dense;

  /// Leave it out — or pass null — to render the box disabled.
  final ValueChanged<bool?>? onChanged;

  final AppVariant? variant;
  final AppSize? size;

  /// [AppShape.pill] is a circular checkbox and [AppShape.rounded] leaves the
  /// corners to `checkboxTheme`.
  final AppShape? shape;
  final bool tristate;

  /// Shows the value at full strength but refuses to change it — see
  /// [ReadOnlyGate].
  final bool readOnly;

  bool get _live => onChanged != null || readOnly;

  static const double _borderWidth = 1.5;
  static const double _idleBorderOpacity = 0.6;

  double _scaleOf(AppSize size) => switch (size) {
    AppSize.small => 0.85,
    AppSize.medium => 1,
    AppSize.large => 1.15,
  };

  @override
  Widget build(BuildContext context) {
    final config = AppInputStyle.config;
    final accent = AppInputStyle.accentOrNull(context, variant);

    return ReadOnlyGate(
      readOnly: readOnly,
      child: Transform.scale(
        scale: _scaleOf(size ?? config.size),
        child: Checkbox(
          value: value,
          tristate: tristate,
          onChanged: _live
              ? (isChecked) {
                  HapticFeedback.selectionClick();
                  onChanged?.call(isChecked);
                }
              : null,
          activeColor: accent,
          checkColor: AppInputStyle.onAccentOrNull(context, variant),
          side: accent == null
              ? null
              : BorderSide(
                  color: accent.withValues(alpha: _idleBorderOpacity),
                  width: _borderWidth,
                ),
          shape: switch (shape ?? config.shape) {
            AppShape.square => const RoundedRectangleBorder(),
            AppShape.rounded => null,
            AppShape.pill => const CircleBorder(),
          },
          materialTapTargetSize: dense
              ? MaterialTapTargetSize.shrinkWrap
              : MaterialTapTargetSize.padded,
          visualDensity: dense ? VisualDensity.compact : null,
        ),
      ),
    );
  }
}
''';
