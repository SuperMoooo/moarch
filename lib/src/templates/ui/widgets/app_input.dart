/// Returns the generated appInput template.
String appInputTemplate() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_input_format.dart';
import './app_input_style.dart';
import './input_title.dart';
import '../../../core/constants/app_texts.dart';
import '../../../core/security/validation_service.dart';

/// A labeled text field.
class AppInput extends StatefulWidget {
  const AppInput({
    super.key,
    required this.label,
    this.format = AppInputFormat.text,
    this.controller,
    this.initialValue,
    this.hint,
    this.required = false,
    this.enabled = true,
    this.readOnly = false,
    this.autoFocus = false,
    this.focusNode,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.showCounter,
    this.obscureText,
    this.showPasswordToggle = true,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization,
    this.inputFormatters,
    this.autofillHints,
    this.prefixIcon,
    this.suffixIcon,
    this.validator,
    this.autovalidateMode,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.textAlign = TextAlign.start,
    this.labelMode,
    this.variant,
    this.type,
    this.shape,
    this.size,
  });

  final String label;

  /// What the field holds.
  final AppInputFormat format;

  final TextEditingController? controller;

  /// Seeds the field.
  final String? initialValue;

  final String? hint;

  /// Marks the label with an asterisk and rejects an empty value.
  final bool required;

  /// A disabled field is greyed out and cannot be focused.
  final bool enabled;

  /// Styled normally but not editable.
  final bool readOnly;

  final bool autoFocus;
  final FocusNode? focusNode;

  /// Lines shown.
  final int? maxLines;
  final int? minLines;

  /// Character cap.
  final int? maxLength;

  /// Whether [maxLength] shows its counter.
  final bool? showCounter;

  /// Hides the value.
  final bool? obscureText;

  /// Shows the reveal eye on an obscured field, unless [suffixIcon] is set.
  final bool showPasswordToggle;

  /// Overrides [AppInputFormat.keyboardType].
  final TextInputType? keyboardType;

  final TextInputAction? textInputAction;

  /// Overrides [AppInputFormat.textCapitalization].
  final TextCapitalization? textCapitalization;

  /// Replaces [AppInputFormat.formatters].
  final List<TextInputFormatter>? inputFormatters;

  /// Overrides [AppInputFormat.autofillHints].
  final List<String>? autofillHints;

  final Widget? prefixIcon;
  final Widget? suffixIcon;

  /// Replaces the built-in rule entirely.
  final String? Function(String? value)? validator;

  /// When the field validates itself.
  final AutovalidateMode? autovalidateMode;

  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;

  /// Alignment of the typed value and the hint.
  final TextAlign textAlign;

  /// Where this field's label goes.
  final AppInputLabelMode? labelMode;

  /// Null follows [AppInputConfig.defaults].
  final AppVariant? variant;
  final AppInputType? type;
  final AppShape? shape;
  final AppSize? size;

  /// The default rule when no [validator] is given: required, then the format's
  /// check.
  static String? validate(
    String? value, {
    AppInputFormat format = AppInputFormat.text,
    bool required = false,
  }) {
    final text = value ?? '';
    if (required && text.trim().isEmpty) {
      return AppInputStyle.config.requiredMessage;
    }
    if (text.isEmpty) return null;

    final result = ValidationService.validate(
      format.unformat(text),
      inputType: format.validationType,
    );
    return result.isValid ? null : result.error;
  }

  @override
  State<AppInput> createState() => _AppInputState();
}

class _AppInputState extends State<AppInput> {
  late bool _obscured;

  AppInputFormat get _format => widget.format != AppInputFormat.text
      ? widget.format
      : AppInputFormat.forKeyboardType(widget.keyboardType) ??
            AppInputFormat.text;

  bool get _obscurable => widget.obscureText ?? _format.isObscured;

  AppInputLabelMode get _labelMode =>
      widget.labelMode ?? AppInputStyle.config.labelMode;

  @override
  void initState() {
    super.initState();
    _obscured = _obscurable;

    final controller = widget.controller;
    if (controller != null &&
        controller.text.isEmpty &&
        widget.initialValue != null) {
      controller.text = widget.initialValue!;
    }
  }

  @override
  void didUpdateWidget(AppInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.obscureText != oldWidget.obscureText ||
        widget.format != oldWidget.format) {
      _obscured = _obscurable;
    }
  }

  int? get _maxLines {
    if (_obscured) return 1;
    if (_format.isMultiline && widget.maxLines == 1) return 5;
    return widget.maxLines;
  }

  Widget? get _suffixIcon {
    if (widget.suffixIcon != null) return widget.suffixIcon;
    if (!_obscurable || !widget.showPasswordToggle) return null;
    return IconButton(
      onPressed: () {
        HapticFeedback.selectionClick();
        setState(() => _obscured = !_obscured);
      },
      tooltip: _obscured
          ? AppTexts.of(context).show
          : AppTexts.of(context).hide,
      icon: Icon(
        _obscured ? Icons.visibility_off_outlined : Icons.visibility_outlined,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final format = _format;
    final accent = AppInputStyle.accentOf(context, widget.variant);

    final field = TextFormField(
      controller: widget.controller,
      initialValue: widget.controller == null ? widget.initialValue : null,
      focusNode: widget.focusNode,
      autofocus: widget.autoFocus,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      obscureText: _obscured,
      maxLines: _maxLines,
      minLines: widget.minLines,
      maxLength: widget.maxLength ?? format.maxLength,
      keyboardType: widget.keyboardType ?? format.keyboardType,
      textInputAction: widget.textInputAction,
      textCapitalization:
          widget.textCapitalization ?? format.textCapitalization,
      textAlign: widget.textAlign,
      inputFormatters: widget.inputFormatters ?? format.formatters,
      autofillHints: widget.autofillHints ?? format.autofillHints,
      autovalidateMode:
          widget.autovalidateMode ?? AppInputStyle.config.autovalidateMode,
      validator:
          widget.validator ??
          (value) => AppInput.validate(
            value,
            format: format,
            required: widget.required,
          ),
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onSubmitted,
      onTap: widget.onTap,
      // Flush with the field, not at the indent Flutter puts it.
      errorBuilder: (context, error) =>
          AppInputStyle.decorationError(context, error, type: widget.type),
      cursorColor: accent,
      style: AppInputStyle.valueStyle(
        context,
        size: widget.size,
        variant: widget.variant,
        enabled: widget.enabled,
      ),
      decoration: AppInputStyle.decoration(
        context,
        variant: widget.variant,
        type: widget.type,
        shape: widget.shape,
        size: widget.size,
        label: widget.label,
        labelMode: _labelMode,
        required: widget.required,
        hint: widget.hint,
        enabled: widget.enabled,
        showCounter: widget.showCounter,
        alignLabelWithHint: _maxLines != 1,
        prefixIcon: widget.prefixIcon,
        suffixIcon: _suffixIcon,
      ),
    );

    return InputFieldLayout(
      label: widget.label,
      required: widget.required,
      labelMode: _labelMode,
      variant: widget.variant,
      size: widget.size,
      textAlign: widget.textAlign,
      field: widget.readOnly && widget.onTap == null
          ? IgnorePointer(child: field)
          : field,
    );
  }
}
''';
