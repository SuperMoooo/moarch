/// Returns the generated appDropdown template.
String appDropdownTemplate() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_input_style.dart';
import './input_title.dart';
import './search_picker_sheet.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/constants/app_texts.dart';

// Usage with a model:
//  AppDropdownInput<CategoryModel>(
//     label: 'Category',
//     items: categories,
//     selectedId: _selectedCategoryId,
//     idOf: (item) => item.id,
//     labelOf: (item) => item.name,
//     onChanged: (id) => setState(() => _selectedCategoryId = id),
//  )
class AppDropdownInput<T> extends StatelessWidget {
  const AppDropdownInput({
    super.key,
    required this.label,
    required this.items,
    required this.idOf,
    required this.labelOf,
    this.onChanged,
    this.onSelected,
    this.onCleared,
    this.selectedId,
    this.hint,
    this.enabled = true,
    this.required = false,
    this.validator,
    this.autovalidateMode,
    this.searchable,
    this.searchHint,
    this.searchTitle,
    this.leadingOf,
    this.trailingLabelOf,
    this.filter,
    this.emptyLabel,
    this.prefixIcon,
    this.suffixIcon,
    this.labelMode,
    this.variant,
    this.type,
    this.shape,
    this.size,
    this.textAlign = TextAlign.start,
    this.readOnly = false,
  });

  final String label;
  final List<T> items;

  /// Extract the id from an item — always a String, used as the dropdown value.
  final String Function(T item) idOf;

  /// Extract the display label from an item.
  final String Function(T item) labelOf;

  /// Called with the selected id when the user picks an option.
  final ValueChanged<String>? onChanged;

  /// Called with the item itself, alongside [onChanged] or in its place.
  final ValueChanged<T>? onSelected;

  /// Called when the user clears the field.
  final VoidCallback? onCleared;

  final String? selectedId;
  final String? hint;
  final bool enabled;

  /// Shows the selection at full strength but refuses to reopen the list — see
  /// [ReadOnlyGate].
  final bool readOnly;

  /// Marks the label, and — unless [validator] replaces the rule — rejects an
  /// empty selection when the form validates.
  final bool required;

  /// Replaces the built-in rule entirely.
  final String? Function(String? id)? validator;

  /// When the field validates itself.
  final AutovalidateMode? autovalidateMode;

  /// Swaps the menu for a [SearchPickerSheet] — a bottom sheet with a search
  /// field over the same options.
  final bool? searchable;

  /// Placeholder in the sheet's search field.
  final String? searchHint;

  /// Heading over the sheet.
  final String? searchTitle;

  /// Optional leading widget per row in the sheet — a flag, an avatar, an icon.
  final Widget Function(T item)? leadingOf;

  /// Optional dimmed text at the end of a sheet row, for a secondary value.
  final String Function(T item)? trailingLabelOf;

  /// Replaces the sheet's default filter, which is a case-insensitive
  /// `contains` over [labelOf].
  final List<T> Function(List<T> items, String query)? filter;

  /// Shown in the sheet in place of the list when there is nothing to show.
  final String? emptyLabel;

  final Widget? prefixIcon;

  /// Replaces the chevron — and, with it, the clear button.
  final Widget? suffixIcon;

  /// Null follows [AppInputConfig.defaults].
  final AppInputLabelMode? labelMode;
  final AppVariant? variant;
  final AppInputType? type;
  final AppShape? shape;
  final AppSize? size;

  /// Alignment of the selected value and the hint.
  final TextAlign textAlign;

  /// The rule applied when no [validator] is given: a required field has to
  /// hold a selection.
  static String? validate(String? id, {bool required = false}) =>
      required && (id == null || id.isEmpty)
      ? AppInputStyle.config.requiredMessage
      : null;

  T? _itemFor(String? id) {
    if (id == null) return null;
    for (final item in items) {
      if (idOf(item) == id) return item;
    }
    return null;
  }

  T? get _selected => _itemFor(selectedId);

  bool get _searchable =>
      searchable ?? items.length >= AppInputStyle.config.searchableThreshold;

  String? _validate(String? id) {
    final rule = validator;
    return rule != null ? rule(id) : validate(id, required: required);
  }

  InputDecoration _decoration(
    BuildContext context, {
    Widget? suffix,
    String? errorText,
  }) =>
      AppInputStyle.decoration(
        context,
        variant: variant,
        type: type,
        shape: shape,
        size: size,
        label: label,
        labelMode: labelMode,
        required: required,
        hint: hint ?? AppTexts.of(context).selectOption,
        prefixIcon: prefixIcon,
        suffixIcon: suffix,
        enabled: enabled,
      ).copyWith(
        error: AppInputStyle.decorationErrorOrNull(
          context,
          errorText,
          type: type,
        ),
      );

  Widget? _trailing(BuildContext context, T? selected) {
    if (suffixIcon != null) return suffixIcon;
    if (!enabled) return null;

    const chevron = Icon(Icons.keyboard_arrow_down);
    if (onCleared == null || selected == null) return chevron;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: () {
            HapticFeedback.selectionClick();
            onCleared!();
          },
          tooltip: AppTexts.of(context).clear,
          icon: const Icon(Icons.close),
        ),
        chevron,
      ],
    );
  }

  void _pick(T item, {bool haptic = true}) {
    if (haptic) HapticFeedback.selectionClick();
    onChanged?.call(idOf(item));
    onSelected?.call(item);
  }

  Future<void> _openSheet(
    BuildContext context,
    FormFieldState<String> state,
  ) async {
    final picked = await SearchPickerSheet.show<T>(
      context,
      title: searchTitle ?? label,
      searchHint: searchHint,
      items: items,
      idOf: idOf,
      labelOf: labelOf,
      selectedId: selectedId,
      leadingOf: leadingOf,
      trailingLabelOf: trailingLabelOf,
      filter: filter,
      emptyLabel:
          emptyLabel ??
          (items.isEmpty
              ? AppTexts.of(context).nothingToChoose
              : AppTexts.of(context).noMatches),
      variant: variant,
    );
    if (picked == null) return;
    state.didChange(idOf(picked));
    _pick(picked, haptic: false);
  }

  @override
  Widget build(BuildContext context) {
    assert(
      items.map(idOf).toSet().length == items.length,
      'AppDropdownInput<$T>: idOf returned the same id for more than one item. '
      'Ids are what pick the selection, so they have to be unique.',
    );
    assert(
      onChanged != null || onSelected != null || readOnly || !enabled,
      'AppDropdownInput<$T>: a field the user can pick in needs an onChanged '
      'or an onSelected. Pass readOnly: true for one that only shows what was '
      'picked.',
    );

    final selected = _selected;
    final alignment = AppInputStyle.alignmentOf(textAlign);

    return InputFieldLayout(
      label: label,
      required: required,
      labelMode: labelMode,
      variant: variant,
      size: size,
      textAlign: textAlign,
      field: ReadOnlyGate(
        readOnly: readOnly,
        child: _searchable
            ? _searchableField(context, selected, alignment)
            : _menuField(context, selected, alignment),
      ),
    );
  }

  Widget _searchableField(
    BuildContext context,
    T? selected,
    AlignmentGeometry alignment,
  ) {
    return FormField<String>(
      initialValue: selectedId,
      enabled: enabled,
      autovalidateMode:
          autovalidateMode ?? AppInputStyle.config.autovalidateMode,
      // Judged on [selectedId]: the caller owns the selection, even before a rebuild reaches here.
      validator: (_) => _validate(selectedId),
      builder: (state) => MergeSemantics(
        // An InkWell announces nothing on its own.
        child: Semantics(
          button: true,
          enabled: enabled,
          child: InkWell(
            onTap: enabled ? () => _openSheet(context, state) : null,
            borderRadius: AppDesign.borderRadius12,
            child: InputDecorator(
              decoration: _decoration(
                context,
                suffix: _trailing(context, selected),
                errorText: state.errorText,
              ),
              isEmpty: selected == null,
              child: selected == null
                  ? null
                  : Align(
                      alignment: alignment,
                      child: Text(
                        labelOf(selected),
                        textAlign: textAlign,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppInputStyle.valueStyle(
                          context,
                          size: size,
                          variant: variant,
                          enabled: enabled,
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _menuField(
    BuildContext context,
    T? selected,
    AlignmentGeometry alignment,
  ) {
    return DropdownButtonFormField<String>(
      // A dropdown asserts that exactly one item carries its value, so an id not loaded yet would throw.
      initialValue: selected == null ? null : selectedId,
      style: AppInputStyle.valueStyle(
        context,
        size: size,
        variant: variant,
        enabled: enabled,
      ),
      decoration: _decoration(context),
      isExpanded: true,
      // A dropdown has no textAlign.
      alignment: alignment,
      autovalidateMode:
          autovalidateMode ?? AppInputStyle.config.autovalidateMode,
      validator: _validate,
      errorBuilder: (context, error) =>
          AppInputStyle.decorationError(context, error, type: type),
      // A null onChanged is the only way to disable a dropdown.
      onChanged: enabled ? _onMenuChanged : null,
      // A dropdown draws this itself, not through the decoration.
      iconEnabledColor: AppInputStyle.suffixIconColorOf(context, variant),
      iconSize: AppInputStyle.configOf(size).iconSize,
      // A dropdown drops anything left in `suffixIcon`: `icon` is the slot it reads.
      icon: _trailing(context, selected) ?? const SizedBox.shrink(),
      items: items
          .map(
            (item) => DropdownMenuItem<String>(
              value: idOf(item),
              alignment: alignment,
              child: Text(labelOf(item), textAlign: textAlign),
            ),
          )
          .toList(),
    );
  }

  void _onMenuChanged(String? id) {
    final item = _itemFor(id);
    if (item != null) _pick(item);
  }
}
''';
