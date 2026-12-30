/// Returns the generated appStepIndicator template.
String appStepIndicatorTemplate() => r'''
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';
import '../app_variants.dart';

/// Shape of [AppStepIndicator].
enum AppStepIndicatorType { dots, bars, numbered }

/// Shows where the user is in a multi-step flow.
class AppStepIndicator extends StatelessWidget {
  const AppStepIndicator({
    super.key,
    required this.currentStep,
    required this.stepCount,
    this.labels = const [],
    this.type = AppStepIndicatorType.bars,
    this.variant,
    this.shape = AppShape.pill,
  });

  /// Zero-based index of the active step.
  final int currentStep;
  final int stepCount;

  /// Per-step captions.
  final List<String> labels;
  final AppStepIndicatorType type;
  final AppVariant? variant;

  /// Corners of the dots, the bars or the numbered steps.
  final AppShape shape;

  static const double _mutedOpacity = 0.2;

  @override
  Widget build(BuildContext context) {
    final accent = AppAccent.of(context, variant);

    final radius = shape.radius(rounded: AppDesign.borderRadius4);

    Color colorFor(int index) =>
        index <= currentStep ? accent : accent.withValues(alpha: _mutedOpacity);

    return switch (type) {
      AppStepIndicatorType.dots => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < stepCount; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppDesign.space4),
              child: AnimatedContainer(
                duration: AppDesign.duration200,
                height: AppDesign.space8,
                width: i == currentStep ? AppDesign.space24 : AppDesign.space8,
                decoration: BoxDecoration(
                  color: colorFor(i),
                  borderRadius: radius,
                ),
              ),
            ),
        ],
      ),
      AppStepIndicatorType.bars => Row(
        children: [
          for (var i = 0; i < stepCount; i++) ...[
            if (i > 0) const SizedBox(width: AppDesign.space4),
            Expanded(
              child: AnimatedContainer(
                duration: AppDesign.duration200,
                height: AppDesign.space4,
                decoration: BoxDecoration(
                  color: colorFor(i),
                  borderRadius: radius,
                ),
              ),
            ),
          ],
        ],
      ),
      AppStepIndicatorType.numbered => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < stepCount; i++)
            Expanded(
              child: _NumberedStep(
                index: i,
                currentStep: currentStep,
                accent: accent,
                radius: radius,
                label: i < labels.length ? labels[i] : null,
                lineBefore: i > 0 ? colorFor(i) : null,
                lineAfter: i < stepCount - 1 ? colorFor(i + 1) : null,
              ),
            ),
        ],
      ),
    };
  }
}

class _NumberedStep extends StatelessWidget {
  const _NumberedStep({
    required this.index,
    required this.currentStep,
    required this.accent,
    required this.radius,
    required this.label,
    required this.lineBefore,
    required this.lineAfter,
  });

  final int index;
  final int currentStep;
  final Color accent;
  final BorderRadius radius;
  final String? label;

  /// The connector halves either side of the circle; null at the ends.
  final Color? lineBefore;
  final Color? lineAfter;

  static Widget _line(Color? color) => Expanded(
    child: color == null
        ? const SizedBox.shrink()
        : Container(
            height: 2,
            margin: const EdgeInsets.symmetric(horizontal: AppDesign.space4),
            color: color,
          ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final isDone = index < currentStep;
    final isCurrent = index == currentStep;
    final reached = isDone || isCurrent;

    final onAccent = accent.computeLuminance() > 0.179
        ? Colors.black
        : Colors.white;

    final caption = label;
    final captionText = Text(
      caption ?? '',
      maxLines: 2,
      textAlign: TextAlign.center,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.labelSmall?.copyWith(
        color: reached
            ? theme.colorScheme.onSurface
            : theme.colorScheme.onSurfaceVariant,
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            _line(lineBefore),
            Container(
              width: AppDesign.space24,
              height: AppDesign.space24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: radius,
                color: reached ? accent : Colors.transparent,
                border: Border.all(
                  color: reached ? accent : accent.withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: isDone
                  ? Icon(Icons.check, size: 14, color: onAccent)
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${index + 1}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isCurrent
                              ? onAccent
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
            ),
            _line(lineAfter),
          ],
        ),
        if (caption != null) ...[
          const SizedBox(height: AppDesign.space4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppDesign.space4),
            child: caption.contains(' ')
                ? captionText
                : FittedBox(fit: BoxFit.scaleDown, child: captionText),
          ),
        ],
      ],
    );
  }
}
''';
