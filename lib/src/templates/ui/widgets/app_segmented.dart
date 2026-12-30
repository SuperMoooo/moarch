/// Returns the generated appSegmented template.
String appSegmentedTemplate() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_input_style.dart';
import '../../../core/constants/app_design.dart';

/// An exclusive single-choice segmented control (2-4 options), for
/// Day/Week/Month-style switches.
class AppSegmented<T> extends StatelessWidget {
  const AppSegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.labelOf,
    this.onChanged,
    this.iconOf,
    this.variant,
    this.shape = AppShape.rounded,
    this.size,
    this.readOnly = false,
  });

  final List<T> segments;

  /// The chosen segment.
  final T selected;

  final String Function(T value) labelOf;
  final IconData? Function(T value)? iconOf;

  /// Leave it out — or pass null — to render the whole control disabled.
  final ValueChanged<T>? onChanged;

  final AppVariant? variant;
  final AppShape shape;

  /// Null leaves the text to `segmentedButtonTheme`.
  final AppSize? size;

  /// Shows the choice at full strength but refuses to change it — see
  /// [ReadOnlyGate].
  final bool readOnly;

  bool get _live => onChanged != null || readOnly;

  @override
  Widget build(BuildContext context) {
    assert(
      segments.contains(selected),
      'AppSegmented<$T>: selected is not one of segments, so the control would '
      'render with nothing highlighted.',
    );

    final accent = AppInputStyle.accentOrNull(context, variant);
    final onAccent = AppInputStyle.onAccentOrNull(context, variant);

    return ReadOnlyGate(
      readOnly: readOnly,
      child: SegmentedButton<T>(
        showSelectedIcon: false,
        selected: {selected},
        // Null is what disables a SegmentedButton; there is no `enabled` flag.
        onSelectionChanged: _live
            ? (set) {
                HapticFeedback.selectionClick();
                onChanged?.call(set.first);
              }
            : null,
        segments: [
          for (final segment in segments)
            ButtonSegment<T>(
              value: segment,
              label: Text(labelOf(segment)),
              icon: iconOf?.call(segment) == null
                  ? null
                  : Icon(iconOf!.call(segment)),
            ),
        ],
        style: ButtonStyle(
          textStyle: size == null
              ? null
              : WidgetStatePropertyAll(
                  Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontSize: AppInputStyle.configOf(size).fontSize,
                  ),
                ),
          iconSize: size == null
              ? null
              : WidgetStatePropertyAll(AppInputStyle.configOf(size).iconSize),
          side: accent == null
              ? null
              : const WidgetStatePropertyAll(BorderSide.none),
          backgroundColor: accent == null
              ? null
              : WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.selected)
                      ? accent
                      : Colors.transparent,
                ),
          foregroundColor: accent == null
              ? null
              : WidgetStateProperty.resolveWith(
                  (states) =>
                      states.contains(WidgetState.selected) ? onAccent : accent,
                ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: shape.radius(rounded: AppDesign.borderRadius8),
            ),
          ),
        ),
      ),
    );
  }
}
''';
