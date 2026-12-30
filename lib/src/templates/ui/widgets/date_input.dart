/// Returns the generated dateInput template.
String dateInputTemplate() => r'''
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_input_style.dart';
import './cupertino_picker_sheet.dart';
import './input_title.dart';
import '../../../core/utils/extensions.dart';

/// A read-only field that opens whichever date picker its platform is used to:
/// the Material calendar dialog on Android, the iOS wheel in a bottom sheet
/// anywhere else.
class AppDateInput extends StatefulWidget {
  const AppDateInput({
    super.key,
    this.controller,
    required this.label,
    this.hint,
    this.initialValue,
    this.enabled = true,
    this.readOnly = false,
    this.prefixIcon,
    this.suffixIcon,
    this.focusNode,
    this.autoFocus = false,
    this.required = false,
    this.validator,
    this.autovalidateMode,
    this.labelMode,
    this.variant,
    this.type,
    this.shape,
    this.size,
    this.textAlign = TextAlign.start,
    this.onChanged,
  });

  /// Optional external controller — pass one to read or clear the date from
  /// outside.
  final TextEditingController? controller;
  final String label;
  final String? hint;
  final DateTime? initialValue;

  /// A disabled field is greyed out and opens nothing.
  final bool enabled;

  /// Styled normally but opens no picker — for a date that is displayed rather
  /// than chosen.
  final bool readOnly;

  final Widget? prefixIcon;

  /// Defaults to a calendar, so the field reads as a picker.
  final Widget? suffixIcon;
  final FocusNode? focusNode;
  final bool autoFocus;

  /// Marks the label, and — unless [validator] replaces the rule — rejects an
  /// empty field when the form validates.
  final bool required;

  /// Replaces the built-in rule entirely.
  final String? Function(String? value)? validator;

  /// When the field validates itself.
  final AutovalidateMode? autovalidateMode;

  /// Null follows [AppInputConfig.defaults].
  final AppInputLabelMode? labelMode;
  final AppVariant? variant;
  final AppInputType? type;
  final AppShape? shape;
  final AppSize? size;

  /// Alignment of the displayed date and the hint.
  final TextAlign textAlign;

  /// Fires with the picked date.
  final ValueChanged<DateTime>? onChanged;

  /// The rule applied when no [validator] is given: a required field has to
  /// hold a date.
  static String? validate(String? value, {bool required = false}) =>
      required && (value == null || value.trim().isEmpty)
      ? AppInputStyle.config.requiredMessage
      : null;

  @override
  State<AppDateInput> createState() => _AppDateInputState();
}

class _AppDateInputState extends State<AppDateInput> {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController();

  late final bool _ownsController = widget.controller == null;

  DateTime _lastSelectedDate = DateTime.now();

  static final DateTime _firstDate = DateTime.now().subtract(
    const Duration(days: 365 * 100),
  );
  static final DateTime _lastDate = DateTime.now().add(
    const Duration(days: 365 * 100),
  );

  @override
  void initState() {
    super.initState();
    if (widget.initialValue != null) {
      _lastSelectedDate = widget.initialValue!;
      if (_controller.text.isEmpty) {
        _controller.text = widget.initialValue!.formattedDate;
      }
    }
  }

  @override
  void dispose() {
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    HapticFeedback.selectionClick();
    // Chosen before any await, so the context is never carried across the gap.
    final picker = Platform.isAndroid
        ? _showMaterialPicker(context)
        : _showCupertinoPicker(context);

    final picked = await picker;
    if (picked == null || !mounted) return;

    HapticFeedback.selectionClick();
    setState(() {
      _lastSelectedDate = picked;
      _controller.text = picked.formattedDate;
    });
    widget.onChanged?.call(picked);
  }

  Future<DateTime?> _showMaterialPicker(BuildContext context) {
    return showDatePicker(
      context: context,
      initialDate: _lastSelectedDate,
      firstDate: _firstDate,
      lastDate: _lastDate,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.noScaling,
            alwaysUse24HourFormat: true,
          ),
          child: child!,
        );
      },
    );
  }

  Future<DateTime?> _showCupertinoPicker(BuildContext context) {
    final accent = AppInputStyle.accentOf(context, widget.variant);

    // The wheel reports every date it rolls past; only the one showing on Done counts.
    var pending = _lastSelectedDate;

    return showModalBottomSheet<DateTime>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => CupertinoPickerSheet(
        accent: accent,
        onCancel: () => Navigator.pop(sheetContext),
        onDone: () => Navigator.pop(sheetContext, pending),
        child: CupertinoDatePicker(
          mode: CupertinoDatePickerMode.date,
          initialDateTime: _lastSelectedDate,
          minimumDate: _firstDate,
          maximumDate: _lastDate,
          onDateTimeChanged: (value) => pending = value,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppInputStyle.accentOf(context, widget.variant);

    return InputFieldLayout(
      label: widget.label,
      required: widget.required,
      labelMode: widget.labelMode,
      variant: widget.variant,
      size: widget.size,
      textAlign: widget.textAlign,
      field: TextFormField(
        onTap: widget.readOnly ? null : () => _selectDate(context),
        focusNode: widget.focusNode,
        autofocus: widget.autoFocus,
        enabled: widget.enabled,
        readOnly: true,
        controller: _controller,
        autovalidateMode:
            widget.autovalidateMode ?? AppInputStyle.config.autovalidateMode,
        validator:
            widget.validator ??
            (value) => AppDateInput.validate(value, required: widget.required),
        errorBuilder: (context, error) =>
            AppInputStyle.decorationError(context, error, type: widget.type),
        style: AppInputStyle.valueStyle(
          context,
          size: widget.size,
          variant: widget.variant,
          enabled: widget.enabled,
        ),
        textAlign: widget.textAlign,
        cursorColor: accent,
        decoration: AppInputStyle.decoration(
          context,
          variant: widget.variant,
          type: widget.type,
          shape: widget.shape,
          size: widget.size,
          label: widget.label,
          labelMode: widget.labelMode,
          required: widget.required,
          hint: widget.hint,
          enabled: widget.enabled,
          prefixIcon: widget.prefixIcon,
          suffixIcon:
              widget.suffixIcon ?? const Icon(Icons.calendar_today_outlined),
        ),
      ),
    );
  }
}
''';
