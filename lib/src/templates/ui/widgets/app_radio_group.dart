/// Returns the generated appRadioGroup template.
String appRadioGroupTemplate() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_input_style.dart';
import './input_title.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/constants/app_texts.dart';
import '../../../core/utils/extensions.dart';

/// A vertical single-select list of labeled radio options.
class AppRadioGroup<T> extends StatelessWidget {
  const AppRadioGroup({
    super.key,
    required this.values,
    required this.groupValue,
    required this.labelOf,
    this.onChanged,
    this.subtitleOf,
    this.required = false,
    this.requiredError,
    this.validator,
    this.autovalidateMode,
    this.variant,
    this.size,
    this.readOnly = false,
  });

  final List<T> values;

  /// The chosen option, or null while nothing is chosen.
  final T? groupValue;

  final String Function(T value) labelOf;
  final String? Function(T value)? subtitleOf;

  /// Leave it out — or pass null — to render the whole group disabled.
  final ValueChanged<T>? onChanged;

  /// Refuses to validate until an option is chosen.
  final bool required;

  /// What a [required] group says while nothing is chosen.
  final String? requiredError;

  /// Replaces the built-in rule entirely.
  final String? Function(T? value)? validator;

  /// When the group validates itself.
  final AutovalidateMode? autovalidateMode;

  final AppVariant? variant;
  final AppSize? size;

  /// Shows the choice at full strength but refuses to change it — see
  /// [ReadOnlyGate], and needs no [onChanged] of its own.
  final bool readOnly;

  bool get _live => onChanged != null || readOnly;

  String? Function(T? value)? get _rule {
    if (validator != null) return validator;
    if (!required) return null;
    return (value) =>
        value == null ? requiredError ?? AppTexts.current.requiredChoice : null;
  }

  @override
  Widget build(BuildContext context) {
    assert(
      groupValue == null || values.contains(groupValue),
      'AppRadioGroup<$T>: groupValue is not one of values, so the list would '
      'render with nothing selected.',
    );

    final accent = AppInputStyle.accentOrNull(context, variant);
    final live = _live;

    return SelectionFormField<T?>(
      value: groupValue,
      validator: _rule,
      enabled: live,
      autovalidateMode: autovalidateMode,
      builder: (state) {
        void select(T value) {
          HapticFeedback.selectionClick();
          state.didChange(value);
          onChanged?.call(value);
        }

        return ReadOnlyGate(
          readOnly: readOnly,
          child: RadioGroup<T>(
            groupValue: groupValue,
            onChanged: (value) {
              if (value != null && live) select(value);
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final value in values)
                  MergeSemantics(
                    child: InkWell(
                      borderRadius: AppDesign.borderRadius8,
                      onTap: live ? () => select(value) : null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppDesign.space4,
                        ),
                        child: Row(
                          children: [
                            IgnorePointer(
                              child: Radio<T>(
                                value: value,
                                activeColor: accent,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                            const SizedBox(width: AppDesign.space8),
                            Expanded(
                              child: _RadioLabel(
                                label: labelOf(value),
                                subtitle: subtitleOf?.call(value),
                                enabled: live,
                                size: size,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RadioLabel extends StatelessWidget {
  const _RadioLabel({
    required this.label,
    required this.subtitle,
    required this.enabled,
    required this.size,
  });

  final String label;
  final String? subtitle;
  final bool enabled;
  final AppSize? size;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    final disabled = colorScheme.onSurface.withValues(
      alpha: AppInputStyle.config.disabledOpacity,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.bodyLarge?.copyWith(
            color: enabled ? null : disabled,
            fontSize: AppInputStyle.configOf(size).fontSize,
          ),
        ),
        if (subtitle != null)
          Text(
            subtitle!,
            style: textTheme.bodySmall?.copyWith(
              color: enabled ? colorScheme.onSurfaceVariant : disabled,
            ),
          ),
      ],
    );
  }
}
''';
