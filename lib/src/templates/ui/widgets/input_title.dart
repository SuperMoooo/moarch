/// Returns the generated inputTitle template.
String inputTitleTemplate() => r'''
import 'package:material_ui/material_ui.dart';

import './app_input_style.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';

/// The label of an [AppInputLabelMode.above] field, with its required marker.
class InputTitle extends StatelessWidget {
  const InputTitle({
    super.key,
    required this.label,
    required this.required,
    this.variant,
    this.size,
    this.textAlign = TextAlign.start,
  });

  final String label;
  final bool required;

  /// Null follows [AppInputConfig.defaults].
  final AppVariant? variant;
  final AppSize? size;

  /// Kept in step with the field's own alignment so the label sits over the
  /// text it describes.
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final config = AppInputStyle.config;
    final fontSize = AppInputStyle.configOf(size).fontSize;

    return Text.rich(
      textAlign: textAlign,
      TextSpan(
        text: label,
        style: textTheme.bodyLarge?.copyWith(fontSize: fontSize),
        children: required && config.showRequiredMarker
            ? [
                TextSpan(
                  text: config.requiredMarker,
                  style: textTheme.bodyLarge?.copyWith(
                    color: AppInputStyle.accentOf(context, variant),
                    fontWeight: FontWeight.bold,
                    fontSize: fontSize,
                  ),
                ),
              ]
            : [],
      ),
    );
  }
}

/// Puts a field under its [InputTitle] in [AppInputLabelMode.above]; returns it
/// untouched otherwise.
class InputFieldLayout extends StatelessWidget {
  const InputFieldLayout({
    super.key,
    required this.label,
    required this.required,
    required this.field,
    this.labelMode,
    this.variant,
    this.size,
    this.textAlign = TextAlign.start,
  });

  final String label;
  final bool required;
  final Widget field;

  /// Null follows [AppInputConfig.defaults].
  final AppInputLabelMode? labelMode;
  final AppVariant? variant;
  final AppSize? size;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final config = AppInputStyle.config;
    if ((labelMode ?? config.labelMode) != AppInputLabelMode.above) {
      return field;
    }

    return Column(
      spacing: config.labelGap,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InputTitle(
          label: label,
          required: required,
          variant: variant,
          size: size,
          textAlign: textAlign,
        ),
        field,
      ],
    );
  }
}

/// Makes a control that carries its own selection — a checkbox, a radio group,
/// a chip row — validate like the rest of the family.
class SelectionFormField<T> extends StatelessWidget {
  const SelectionFormField({
    super.key,
    required this.value,
    required this.validator,
    required this.builder,
    this.enabled = true,
    this.autovalidateMode,
  });

  /// The control's current selection, read from the caller on every validate.
  final T value;

  /// Null leaves the control out of validation altogether, and no error line is
  /// ever built.
  final String? Function(T value)? validator;

  final Widget Function(FormFieldState<T> state) builder;
  final bool enabled;

  /// Null follows [AppInputConfig.defaults].
  final AutovalidateMode? autovalidateMode;

  @override
  Widget build(BuildContext context) {
    return FormField<T>(
      initialValue: value,
      enabled: enabled,
      autovalidateMode:
          autovalidateMode ?? AppInputStyle.config.autovalidateMode,
      validator: (_) => validator?.call(value),
      builder: (state) {
        final error = state.errorText;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            builder(state),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: AppDesign.space4),
                child: Text(error, style: AppInputStyle.errorStyle(context)),
              ),
          ],
        );
      },
    );
  }
}
''';
