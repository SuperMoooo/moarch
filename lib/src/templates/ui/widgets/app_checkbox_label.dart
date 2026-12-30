/// Returns the generated appCheckboxLabel template.
String appCheckboxLabelTemplate() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_checkbox.dart';
import './app_input_style.dart';
import './input_title.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/constants/app_texts.dart';
import '../../../core/utils/extensions.dart';

/// [AppCheckbox] paired with a tappable label (and optional subtitle), the
/// whole row toggling the value — not just the checkbox square.
class AppCheckboxLabel extends StatelessWidget {
  const AppCheckboxLabel({
    super.key,
    required this.label,
    required this.value,
    this.onChanged,
    this.subtitle,
    this.required = false,
    this.requiredError,
    this.validator,
    this.autovalidateMode,
    this.variant,
    this.size,
    this.shape,
    this.readOnly = false,
  });

  final String label;
  final String? subtitle;
  final bool value;

  /// Leave it out — or pass null — to render the whole row disabled.
  final ValueChanged<bool>? onChanged;

  /// Marks the row and refuses to validate until it is ticked.
  final bool required;

  /// What a [required] row says when it is still unticked.
  final String? requiredError;

  /// Replaces the built-in rule entirely.
  final String? Function(bool value)? validator;

  /// When the row validates itself.
  final AutovalidateMode? autovalidateMode;

  final AppVariant? variant;
  final AppSize? size;
  final AppShape? shape;

  /// Shows the row at full strength but refuses to toggle it — see
  /// [ReadOnlyGate].
  final bool readOnly;

  bool get _live => onChanged != null || readOnly;

  String? Function(bool value)? get _rule {
    if (validator != null) return validator;
    if (!required) return null;
    return (value) =>
        value ? null : requiredError ?? AppTexts.current.requiredTick;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final fontSize = AppInputStyle.configOf(size).fontSize;
    final live = _live;
    final dimmed = context.colorScheme.onSurface.withValues(
      alpha: AppInputStyle.config.disabledOpacity,
    );

    return SelectionFormField<bool>(
      value: value,
      validator: _rule,
      enabled: live,
      autovalidateMode: autovalidateMode,
      builder: (state) {
        void toggle(bool isChecked) {
          HapticFeedback.selectionClick();
          state.didChange(isChecked);
          onChanged?.call(isChecked);
        }

        return ReadOnlyGate(
          readOnly: readOnly,
          child: MergeSemantics(
            child: InkWell(
              borderRadius: AppDesign.borderRadius8,
              onTap: live ? () => toggle(!value) : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppDesign.space4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    AppCheckbox(
                      value: value,
                      onChanged: live
                          ? (isChecked) => toggle(isChecked ?? false)
                          : null,
                      variant: variant,
                      size: size,
                      shape: shape,
                      dense: true,
                    ),
                    const SizedBox(width: AppDesign.space8),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: textTheme.bodyLarge?.copyWith(
                              fontSize: fontSize,
                              color: live ? null : dimmed,
                            ),
                          ),
                          if (subtitle != null)
                            Text(
                              subtitle!,
                              style: textTheme.bodySmall?.copyWith(
                                color: context.colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
''';
