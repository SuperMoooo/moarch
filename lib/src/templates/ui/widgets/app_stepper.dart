/// Returns the generated appStepper template.
String appStepperTemplate() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_design.dart';
import '../../../core/constants/app_texts.dart';
import '../../../core/utils/extensions.dart';
import './app_input_style.dart';

/// A quantity stepper — "− 2 +".
class AppStepper extends StatelessWidget {
  const AppStepper({
    super.key,
    required this.value,
    this.onChanged,
    this.min = 0,
    this.max = 99,
    this.step = 1,
    this.variant,
    this.type,
    this.shape = AppShape.pill,
    this.size,
    this.readOnly = false,
  });

  final int value;

  /// Leave it out — or pass null — to render the whole stepper disabled.
  final ValueChanged<int>? onChanged;

  final int min;
  final int max;

  /// How much one tap moves the value.
  final int step;
  final AppVariant? variant;

  /// Null draws both the fill and the border.
  final AppInputType? type;
  final AppShape shape;
  final AppSize? size;

  /// Shows the count at full strength but refuses to change it — see
  /// [ReadOnlyGate].
  final bool readOnly;

  bool get _live => onChanged != null || readOnly;

  static const double _fillOpacity = 0.06;
  static const double _borderOpacity = 0.25;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final accent = AppInputStyle.accentOrNull(context, variant);
    final sizeConfig = AppInputStyle.configOf(size);
    final live = _live;

    final foreground =
        accent ?? theme.iconTheme.color ?? theme.colorScheme.onSurface;
    final baseFill =
        theme.inputDecorationTheme.fillColor ?? theme.colorScheme.surface;
    final fill = accent == null
        ? baseFill
        : Color.alphaBlend(accent.withValues(alpha: _fillOpacity), baseFill);

    final edge = BorderSide(
      color: foreground.withValues(alpha: _borderOpacity),
    );

    void emit(int next) {
      HapticFeedback.selectionClick();
      onChanged?.call(next.clamp(min, max));
    }

    return ReadOnlyGate(
      readOnly: readOnly,
      child: Container(
        decoration: BoxDecoration(
          color: type == null || type == AppInputType.filled ? fill : null,
          borderRadius: type == AppInputType.underline ? null : shape.radius(),
          border: switch (type) {
            AppInputType.filled => null,
            AppInputType.underline => Border(bottom: edge),
            AppInputType.outlined || null => Border.fromBorderSide(edge),
          },
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StepButton(
              icon: Icons.remove,
              tooltip: AppTexts.of(context).decrease,
              color: foreground,
              iconSize: sizeConfig.iconSize,
              disabledOpacity: AppDesign.disabledOpacity,
              onTap: live && value > min ? () => emit(value - step) : null,
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: AppDesign.space32),
              child: Text(
                '$value',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: sizeConfig.fontSize,
                  color: live
                      ? theme.colorScheme.onSurface
                      : theme.colorScheme.onSurface.withValues(
                          alpha: AppDesign.disabledOpacity,
                        ),
                ),
              ),
            ),
            _StepButton(
              icon: Icons.add,
              tooltip: AppTexts.of(context).increase,
              color: foreground,
              iconSize: sizeConfig.iconSize,
              disabledOpacity: AppDesign.disabledOpacity,
              onTap: live && value < max ? () => emit(value + step) : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.iconSize,
    required this.disabledOpacity,
    required this.onTap,
  });

  final IconData icon;

  /// Names the button.
  final String tooltip;

  final Color color;
  final double iconSize;
  final double disabledOpacity;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: onTap != null,
        label: tooltip,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppDesign.touchTarget,
              minHeight: AppDesign.touchTarget,
            ),
            child: Icon(
              icon,
              size: iconSize,
              color: onTap == null
                  ? color.withValues(alpha: disabledOpacity)
                  : color,
            ),
          ),
        ),
      ),
    );
  }
}
''';
