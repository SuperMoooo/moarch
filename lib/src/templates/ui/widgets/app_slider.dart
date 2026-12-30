/// Returns the generated appSlider template.
String appSliderTemplate() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_design.dart';
import './app_input_style.dart';

/// A [Slider] with an optional value label shown while dragging (set
/// [divisions] to snap to steps).
class AppSlider extends StatelessWidget {
  const AppSlider({
    super.key,
    required this.value,
    this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.label,
    this.variant,
    this.readOnly = false,
  });

  final double value;

  /// Leave it out — or pass null — to render the slider disabled.
  final ValueChanged<double>? onChanged;

  final double min;
  final double max;
  final int? divisions;
  final String? label;
  final AppVariant? variant;

  /// Shows the value at full strength but refuses to drag — see [ReadOnlyGate].
  final bool readOnly;

  bool get _live => onChanged != null || readOnly;

  @override
  Widget build(BuildContext context) {
    final accent = AppInputStyle.accentOrNull(context, variant);
    // Slider announces its value but never what the value is of.
    return Semantics(
      label: label,
      child: ReadOnlyGate(
        readOnly: readOnly,
        child: SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: accent,
            inactiveTrackColor: accent?.withValues(alpha: 0.15),
            thumbColor: accent,
            overlayColor: accent?.withValues(alpha: AppDesign.tonalOpacity),
            valueIndicatorColor: accent,
          ),
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            label: label,
            onChangeStart: _live
                ? (_) => HapticFeedback.selectionClick()
                : null,
            onChanged: _live
                ? (newValue) {
                    if (divisions != null && newValue != value) {
                      HapticFeedback.selectionClick();
                    }
                    onChanged?.call(newValue);
                  }
                : null,
          ),
        ),
      ),
    );
  }
}
''';
