import '../../../utils/state_management.dart';

/// Returns the generated appSearchField template.
///
/// [stateManagement] only decides where the class doc sends a remote search
/// to throttle keystrokes: a bloc does it in an `EventTransformer` on the
/// event, so pointing it at `DebouncerService` too would debounce twice.
String appSearchFieldTemplate({
  StateManagement stateManagement = StateManagement.riverpod,
}) {
  final debounceDoc = stateManagement.isBloc
      ? '''/// search, debounce the event rather than the callback: pass an
/// `EventTransformer` to the `on<...>` that runs the query — the bloc your
/// feature was generated with carries the sketch.'''
      : '''/// search, put a debouncer between them (see
/// core/services/debouncer_service.dart) so you aren't firing a request per
/// keystroke.''';

  return '''
import 'package:material_ui/material_ui.dart';

import '../buttons/app_icon_button.dart';
import './app_input_style.dart';
import '../../../core/constants/app_texts.dart';

/// A search field: leading search icon, plus a clear button that appears only
/// once there is something to clear.
$debounceDoc
$_appSearchFieldBody''';
}

const String _appSearchFieldBody =
    r'''class AppSearchField extends StatefulWidget {
  const AppSearchField({
    super.key,
    this.controller,
    this.hint,
    this.onChanged,
    this.onSubmitted,
    this.variant,
    this.type,
    this.shape,
    this.size,
    this.autofocus = false,
    this.enabled = true,
    this.searchIcon = Icons.search,
    this.clearIcon = Icons.close,
    this.clearVariant = AppVariant.primary,
    this.clearType = AppIconButtonType.ghost,
    this.clearShape,
  });

  /// Optional external controller — pass one to read or clear the query from
  /// outside.
  final TextEditingController? controller;
  final String? hint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final AppVariant? variant;
  final AppInputType? type;
  final AppShape? shape;
  final AppSize? size;
  final bool autofocus;
  final bool enabled;

  /// The leading icon.
  final IconData searchIcon;

  final IconData clearIcon;
  final AppVariant clearVariant;

  /// How the clear button wears its color.
  final AppIconButtonType clearType;
  final AppIconButtonShape? clearShape;

  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField> {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController();

  late final bool _ownsController = widget.controller == null;

  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _hasText = _controller.text.isNotEmpty;
    _controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final hasText = _controller.text.isNotEmpty;
    if (hasText != _hasText) setState(() => _hasText = hasText);
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      enabled: widget.enabled,
      autofocus: widget.autofocus,
      textInputAction: TextInputAction.search,
      style: AppInputStyle.textStyle(context, size: widget.size),
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      decoration: AppInputStyle.decoration(
        context,
        variant: widget.variant,
        type: widget.type,
        shape: widget.shape,
        size: widget.size,
        hint: widget.hint ?? AppTexts.of(context).search,
        enabled: widget.enabled,
        prefixIcon: Icon(widget.searchIcon),
        suffixIcon: _hasText
            ? AppIconButton(
                icon: widget.clearIcon,
                onPressed: _clear,
                variant: widget.clearVariant,
                type: widget.clearType,
                shape: widget.clearShape,
                size: AppSize.small,
                tooltip: AppTexts.of(context).clear,
              )
            : null,
      ),
    );
  }
}
''';
