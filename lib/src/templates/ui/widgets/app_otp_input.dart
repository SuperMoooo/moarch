/// Returns the generated appOtpInput template.
String appOtpInputTemplate() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_input_style.dart';
import './input_title.dart';
import '../../../core/constants/app_design.dart';

/// Which characters an [AppOtpInput] accepts.
enum AppOtpCharset {
  /// Digits only, on the number keyboard.
  numeric,

  /// Letters and digits.
  alphanumeric,

  /// Anything.
  any,
}

/// Reads, sets or clears an [AppOtpInput]'s code from outside the tree — clear
/// it after a failed verification, or pre-fill it.
class AppOtpController extends ChangeNotifier {
  String _code = '';

  /// The current code, shorter than the field while it is being typed.
  String get code => _code;

  /// Replaces the code.
  void setCode(String value) {
    if (_code == value) return;
    _code = value;
    notifyListeners();
  }

  /// Empties every cell.
  void clear() => setCode('');
}

/// A one-time-code / OTP field: one character per cell, styled from
/// [AppVariant] + [AppInputType] so it matches the rest of the input
/// family and sits under an [InputTitle] like the other inputs.
class AppOtpInput extends StatelessWidget {
  const AppOtpInput({
    super.key,
    required this.label,
    this.controller,
    this.length = 6,
    this.charset = AppOtpCharset.numeric,
    this.onCompleted,
    this.onChanged,
    this.validator,
    this.autoFocus = true,
    this.obscureText = false,
    this.required = false,
    this.labelMode,
    this.variant,
    this.type,
    this.shape,
    this.size,
    this.readOnly = false,
  }) : assert(length > 0, 'length must be at least 1');

  final String label;
  final AppOtpController? controller;
  final int length;
  final AppOtpCharset charset;

  /// Called once every cell is filled, with the whole code.
  final ValueChanged<String>? onCompleted;

  /// Called on every change, with the code so far.
  final ValueChanged<String>? onChanged;
  final FormFieldValidator<String>? validator;
  final bool autoFocus;
  final bool obscureText;
  final bool required;

  /// Null follows [AppInputConfig.defaults].
  final AppInputLabelMode? labelMode;
  final AppVariant? variant;
  final AppInputType? type;
  final AppShape? shape;
  final AppSize? size;

  /// Shows the code at full strength but refuses to edit it — see
  /// [ReadOnlyGate].
  final bool readOnly;

  AppInputLabelMode get _labelMode =>
      (labelMode ?? AppInputStyle.config.labelMode) == AppInputLabelMode.none
      ? AppInputLabelMode.none
      : AppInputLabelMode.above;

  @override
  Widget build(BuildContext context) {
    return InputFieldLayout(
      label: label,
      required: required,
      labelMode: _labelMode,
      variant: variant,
      size: size,
      field: ReadOnlyGate(
        readOnly: readOnly,
        child: _OtpField(
          length: length,
          controller: controller,
          charset: charset,
          autoFocus: autoFocus && !readOnly,
          obscureText: obscureText,
          readOnly: readOnly,
          variant: variant,
          type: type,
          shape: shape,
          size: size,
          onChanged: onChanged,
          onCompleted: onCompleted,
          validator: validator,
        ),
      ),
    );
  }
}

class _OtpField extends FormField<String> {
  _OtpField({
    required this.length,
    required this.controller,
    required this.charset,
    required this.autoFocus,
    required this.obscureText,
    required this.readOnly,
    required this.variant,
    required this.type,
    required this.shape,
    required this.size,
    this.onChanged,
    this.onCompleted,
    super.validator,
  }) : super(
         initialValue: controller?.code ?? '',
         builder: (field) => (field as _OtpFieldState)._build(),
       );

  final int length;
  final AppOtpController? controller;
  final AppOtpCharset charset;
  final bool autoFocus;
  final bool obscureText;
  final bool readOnly;
  final AppVariant? variant;
  final AppInputType? type;
  final AppShape? shape;
  final AppSize? size;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;

  @override
  FormFieldState<String> createState() => _OtpFieldState();
}

class _OtpFieldState extends FormFieldState<String> {
  late List<TextEditingController> _cells;
  late List<FocusNode> _nodes;

  _OtpField get _field => widget as _OtpField;

  String get _code => _cells.map((cell) => cell.text).join();

  @override
  void initState() {
    super.initState();
    _createCells();
    _field.controller?.addListener(_onControllerChanged);
    final initial = _field.controller?.code ?? '';
    if (initial.isNotEmpty) {
      _applyCode(initial, moveFocus: false, notify: false);
    }
  }

  @override
  void didUpdateWidget(covariant FormField<String> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldField = oldWidget as _OtpField;
    if (_field.controller != oldField.controller) {
      oldField.controller?.removeListener(_onControllerChanged);
      _field.controller?.addListener(_onControllerChanged);
    }
    if (_field.length != oldField.length) {
      final code = _code;
      _disposeCells();
      _createCells();
      _applyCode(code, moveFocus: false, notify: false);
    }
  }

  @override
  void dispose() {
    _field.controller?.removeListener(_onControllerChanged);
    _disposeCells();
    super.dispose();
  }

  @override
  void reset() {
    for (final cell in _cells) {
      cell.clear();
    }
    _field.controller?._code = '';
    super.reset();
  }

  void _createCells() {
    _cells = List.generate(_field.length, (_) => TextEditingController());
    _nodes = List.generate(
      _field.length,
      (index) => FocusNode(onKeyEvent: (_, event) => _onKeyEvent(event, index)),
    );
    for (var index = 0; index < _field.length; index++) {
      _nodes[index].addListener(() => _onFocusChanged(index));
    }
  }

  void _disposeCells() {
    for (final cell in _cells) {
      cell.dispose();
    }
    for (final node in _nodes) {
      node.dispose();
    }
  }

  void _onFocusChanged(int index) {
    final cell = _cells[index];
    if (_nodes[index].hasFocus && cell.text.isNotEmpty) {
      cell.selection = TextSelection(
        baseOffset: 0,
        extentOffset: cell.text.length,
      );
    }
  }

  String _sanitize(String raw) {
    final text = raw.trim();
    return switch (_field.charset) {
      AppOtpCharset.numeric => text.replaceAll(RegExp(r'[^0-9]'), ''),
      AppOtpCharset.alphanumeric => text.replaceAll(
        RegExp(r'[^a-zA-Z0-9]'),
        '',
      ),
      AppOtpCharset.any => text,
    };
  }

  void _onCellChanged(String value, int index) {
    if (value.isEmpty) {
      _notifyChanged();
      if (index > 0) _nodes[index - 1].requestFocus();
      return;
    }

    final text = _sanitize(value);
    if (text.isEmpty) {
      _cells[index].clear();
      return;
    }

    HapticFeedback.selectionClick();

    if (text.length > 1) {
      _applyCode(text, from: index);
      return;
    }

    _cells[index].value = TextEditingValue(
      text: text,
      selection: const TextSelection.collapsed(offset: 1),
    );
    _notifyChanged();

    if (index < _field.length - 1) {
      _nodes[index + 1].requestFocus();
    } else {
      _nodes[index].unfocus();
    }
  }

  KeyEventResult _onKeyEvent(KeyEvent event, int index) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _cells[index].text.isEmpty &&
        index > 0) {
      _cells[index - 1].clear();
      _nodes[index - 1].requestFocus();
      _notifyChanged();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _applyCode(
    String raw, {
    int from = 0,
    bool moveFocus = true,
    bool notify = true,
  }) {
    final code = _sanitize(raw);
    final overwrite = code.length >= _field.length || from == 0;
    final start = overwrite ? 0 : from;

    for (var i = 0; i < _field.length; i++) {
      if (i >= start && i - start < code.length) {
        _cells[i].text = code[i - start];
      } else if (overwrite) {
        _cells[i].clear();
      }
    }

    if (moveFocus) {
      final firstEmpty = _cells.indexWhere((cell) => cell.text.isEmpty);
      if (firstEmpty == -1) {
        FocusManager.instance.primaryFocus?.unfocus();
      } else {
        _nodes[firstEmpty].requestFocus();
      }
    }

    if (notify) _notifyChanged();
  }

  void _notifyChanged() {
    final code = _code;
    _field.controller?._code = code;
    didChange(code);
    _field.onChanged?.call(code);
    if (code.length == _field.length) _field.onCompleted?.call(code);
  }

  void _onControllerChanged() {
    final code = _field.controller!.code;
    if (code == _code) return;
    final hadFocus = _nodes.any((node) => node.hasFocus);
    _applyCode(code, moveFocus: hadFocus);
  }

  Widget _build() {
    final base = AppInputStyle.decoration(
      context,
      variant: _field.variant,
      type: _field.type,
      shape: _field.shape,
      size: _field.size,
      enabled: _field.enabled,
    ).copyWith(counterText: '', contentPadding: EdgeInsets.zero);
    final decoration = hasError
        ? base.copyWith(
            enabledBorder: base.errorBorder,
            focusedBorder: base.focusedErrorBorder,
          )
        : base;

    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppDesign.space8,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: _field.length > 6 ? AppDesign.space4 : AppDesign.space8,
          children: [
            for (var index = 0; index < _field.length; index++)
              Flexible(
                child: _OtpCell(
                  controller: _cells[index],
                  focusNode: _nodes[index],
                  decoration: decoration,
                  size: _field.size ?? AppInputStyle.config.size,
                  charset: _field.charset,
                  enabled: _field.enabled,
                  readOnly: _field.readOnly,
                  obscureText: _field.obscureText,
                  autoFocus: _field.autoFocus && index == 0,
                  autofill: index == 0,
                  onText: (value) => _onCellChanged(value, index),
                ),
              ),
          ],
        ),
        if (hasError)
          Text(
            errorText!,
            textAlign: TextAlign.center,
            style: AppInputStyle.errorStyle(context),
          ),
      ],
    );
  }
}

class _OtpCell extends StatelessWidget {
  const _OtpCell({
    required this.controller,
    required this.focusNode,
    required this.decoration,
    required this.size,
    required this.charset,
    required this.enabled,
    required this.readOnly,
    required this.obscureText,
    required this.autoFocus,
    required this.autofill,
    required this.onText,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final InputDecoration decoration;
  final AppSize size;
  final AppOtpCharset charset;
  final bool enabled;
  final bool readOnly;
  final bool obscureText;
  final bool autoFocus;
  final bool autofill;
  final ValueChanged<String> onText;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (width, textStyle) = switch (size) {
      AppSize.small => (
        AppDesign.space32 + AppDesign.space8,
        textTheme.titleMedium,
      ),
      AppSize.medium => (AppDesign.space48, textTheme.titleLarge),
      AppSize.large => (
        AppDesign.space48 + AppDesign.space8,
        textTheme.headlineSmall,
      ),
    };

    return SizedBox(
      width: width,
      height: width + AppDesign.space8,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        enabled: enabled,
        readOnly: readOnly,
        autofocus: autoFocus,
        textAlign: TextAlign.center,
        textAlignVertical: TextAlignVertical.center,
        style: textStyle,
        keyboardType: charset == AppOtpCharset.numeric
            ? TextInputType.number
            : TextInputType.text,
        obscureText: obscureText,
        autocorrect: false,
        enableSuggestions: false,
        autofillHints: autofill ? const [AutofillHints.oneTimeCode] : null,
        decoration: decoration,
        onChanged: onText,
      ),
    );
  }
}
''';
