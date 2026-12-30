/// Templates for the second half of the input family: the fields that hold more
/// than one value, a range rather than a point, a file rather than text, or a
/// score rather than a choice.
class InputsTemplates {
  /// Returns the generated appMultiSelect template.
  static String appMultiSelect() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_input_style.dart';
import './input_title.dart';
import './search_picker_sheet.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/constants/app_texts.dart';
import '../../../core/utils/extensions.dart';

/// How a multi-select field shows what is in it.
enum AppMultiSelectDisplay { chips, labels, count }

/// [AppDropdownInput]'s plural: the same id/label item list, any number of them
/// selected, picked in a [SearchPickerSheet] with a checkbox per row.
class AppMultiSelectInput<T> extends StatelessWidget {
  const AppMultiSelectInput({
    super.key,
    required this.label,
    required this.items,
    required this.idOf,
    required this.labelOf,
    this.onChanged,
    this.selectedIds = const [],
    this.onSelected,
    this.hint,
    this.enabled = true,
    this.readOnly = false,
    this.required = false,
    this.minSelected,
    this.maxSelected,
    this.validator,
    this.autovalidateMode,
    this.display = AppMultiSelectDisplay.chips,
    this.maxVisibleChips = 3,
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
  });

  final String label;
  final List<T> items;

  /// Extract the id from an item.
  final String Function(T item) idOf;

  /// Extract the display label from an item.
  final String Function(T item) labelOf;

  /// Called with the complete new selection, in the order the items appear in
  /// [items] — not in the order they were ticked, which no caller wants to
  /// store.
  final ValueChanged<List<String>>? onChanged;

  /// The current selection.
  final List<String> selectedIds;

  /// Called with the items themselves, alongside [onChanged] or in its place.
  final ValueChanged<List<T>>? onSelected;

  final String? hint;
  final bool enabled;

  /// Shows the selection at full strength but refuses to reopen the sheet — see
  /// [ReadOnlyGate].
  final bool readOnly;

  /// Marks the label, and — unless [validator] replaces the rule — rejects an
  /// empty selection when the form validates.
  final bool required;

  /// Floor and ceiling on how many may be picked.
  final int? minSelected;
  final int? maxSelected;

  /// Replaces the built-in rule entirely.
  final String? Function(List<String> ids)? validator;

  /// When the field validates itself.
  final AutovalidateMode? autovalidateMode;

  final AppMultiSelectDisplay display;

  /// How many chips are drawn before the rest become a "+N" chip.
  final int maxVisibleChips;

  final String? searchHint;

  /// Heading over the sheet.
  final String? searchTitle;

  /// Optional leading widget per row in the sheet.
  final Widget Function(T item)? leadingOf;

  /// Optional dimmed text at the end of a sheet row.
  final String Function(T item)? trailingLabelOf;

  /// Replaces the sheet's default filter, a case-insensitive `contains` over
  /// [labelOf].
  final List<T> Function(List<T> items, String query)? filter;

  /// Shown in the sheet in place of the list when there is nothing to show.
  final String? emptyLabel;

  final Widget? prefixIcon;

  /// Replaces the chevron — and with it the clear button.
  final Widget? suffixIcon;

  /// Null follows [AppInputConfig.defaults].
  final AppInputLabelMode? labelMode;
  final AppVariant? variant;
  final AppInputType? type;
  final AppShape? shape;
  final AppSize? size;

  /// The default rule: a required field holds at least one id, and the
  /// selection sits inside [min] and [max].
  static String? validate(
    List<String> ids, {
    bool required = false,
    int? min,
    int? max,
  }) {
    if (required && ids.isEmpty) return AppInputStyle.config.requiredMessage;
    if (min != null && ids.isNotEmpty && ids.length < min) {
      return AppTexts.current.pickAtLeast(min);
    }
    if (max != null && ids.length > max) {
      return AppTexts.current.pickAtMost(max);
    }
    return null;
  }

  List<T> get _selected => [
    for (final item in items)
      if (selectedIds.contains(idOf(item))) item,
  ];

  String? _validate(List<String> ids) {
    final rule = validator;
    return rule != null
        ? rule(ids)
        : validate(ids, required: required, min: minSelected, max: maxSelected);
  }

  Future<void> _openSheet(
    BuildContext context,
    FormFieldState<List<String>> state,
  ) async {
    final picked = await SearchPickerSheet.showMulti<T>(
      context,
      title: searchTitle ?? label,
      searchHint: searchHint,
      items: items,
      idOf: idOf,
      labelOf: labelOf,
      selectedIds: selectedIds,
      maxSelected: maxSelected,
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
    _report(picked, state);
  }

  void _report(List<T> picked, FormFieldState<List<String>> state) {
    final ids = [for (final item in picked) idOf(item)];
    state.didChange(ids);
    onChanged?.call(ids);
    onSelected?.call(picked);
  }

  void _remove(T item, FormFieldState<List<String>> state) {
    HapticFeedback.selectionClick();
    final id = idOf(item);
    _report([
      for (final other in _selected)
        if (idOf(other) != id) other,
    ], state);
  }

  Widget? _trailing(BuildContext context, FormFieldState<List<String>> state) {
    if (suffixIcon != null) return suffixIcon;
    if (!enabled) return null;

    const chevron = Icon(Icons.keyboard_arrow_down);
    if (selectedIds.isEmpty) return chevron;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: () {
            HapticFeedback.selectionClick();
            _report(const [], state);
          },
          tooltip: AppTexts.of(context).clear,
          icon: const Icon(Icons.close),
        ),
        chevron,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    assert(
      items.map(idOf).toSet().length == items.length,
      'AppMultiSelectInput<$T>: idOf returned the same id for more than one '
      'item. Ids are what the selection is made of, so they have to be unique.',
    );
    assert(
      onChanged != null || onSelected != null || readOnly || !enabled,
      'AppMultiSelectInput<$T>: a field the user can pick in needs an '
      'onChanged or an onSelected. Pass readOnly: true for one that only '
      'shows the selection.',
    );

    return InputFieldLayout(
      label: label,
      required: required,
      labelMode: labelMode,
      variant: variant,
      size: size,
      field: FormField<List<String>>(
        initialValue: selectedIds,
        enabled: enabled,
        autovalidateMode:
            autovalidateMode ?? AppInputStyle.config.autovalidateMode,
        // Judged on [selectedIds]: the caller owns the selection, even before a rebuild reaches here.
        validator: (_) => _validate(selectedIds),
        builder: (state) => ReadOnlyGate(
          readOnly: readOnly,
          child: MergeSemantics(
            child: Semantics(
              button: true,
              enabled: enabled,
              child: InkWell(
                onTap: enabled ? () => _openSheet(context, state) : null,
                borderRadius: AppDesign.borderRadius12,
                child: InputDecorator(
                  decoration:
                      AppInputStyle.decoration(
                        context,
                        variant: variant,
                        type: type,
                        shape: shape,
                        size: size,
                        label: label,
                        labelMode: labelMode,
                        required: required,
                        hint: hint ?? AppTexts.of(context).selectOptions,
                        prefixIcon: prefixIcon,
                        suffixIcon: _trailing(context, state),
                        enabled: enabled,
                      ).copyWith(
                        error: AppInputStyle.decorationErrorOrNull(
                          context,
                          state.errorText,
                          type: type,
                        ),
                      ),
                  isEmpty: selectedIds.isEmpty,
                  child: selectedIds.isEmpty ? null : _value(context, state),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _value(BuildContext context, FormFieldState<List<String>> state) {
    final accent = AppInputStyle.accentOrNull(context, variant);
    final selected = _selected;
    final valueStyle = AppInputStyle.valueStyle(
      context,
      size: size,
      variant: variant,
      enabled: enabled,
    );

    return switch (display) {
      AppMultiSelectDisplay.count => Text(
        '${selected.length} selected',
        style: valueStyle,
      ),
      AppMultiSelectDisplay.labels => Text(
        [for (final item in selected) labelOf(item)].join(', '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: valueStyle,
      ),
      AppMultiSelectDisplay.chips => _chips(context, selected, state, accent),
    };
  }

  Widget _chips(
    BuildContext context,
    List<T> selected,
    FormFieldState<List<String>> state,
    Color? accent,
  ) {
    final overflow = selected.length - maxVisibleChips;
    final shown = overflow > 0 ? selected.take(maxVisibleChips) : selected;

    return Wrap(
      spacing: AppDesign.space4,
      runSpacing: AppDesign.space4,
      children: [
        for (final item in shown)
          InputChip(
            label: Text(labelOf(item)),
            labelStyle: accent == null
                ? null
                : context.textTheme.bodySmall?.copyWith(color: accent),
            backgroundColor: accent?.withValues(
              alpha: AppInputStyle.config.fillOpacity * 2,
            ),
            side: accent == null ? null : BorderSide.none,
            visualDensity: VisualDensity.compact,
            deleteIcon: const Icon(Icons.close, size: AppDesign.iconSmall),
            deleteIconColor: accent,
            onDeleted: enabled && !readOnly ? () => _remove(item, state) : null,
          ),
        if (overflow > 0)
          Padding(
            padding: const EdgeInsets.only(top: AppDesign.space4),
            child: Text(
              '+$overflow',
              style: context.textTheme.bodySmall?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}
''';

  /// Returns the generated appDateRangeInput template.
  static String appDateRangeInput() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_input_style.dart';
import './input_title.dart';
import '../../../core/constants/app_texts.dart';
import '../../../core/utils/extensions.dart';

/// A read-only field holding a start and an end date, opening the calendar
/// range picker.
class AppDateRangeInput extends StatefulWidget {
  const AppDateRangeInput({
    super.key,
    required this.label,
    this.initialValue,
    this.hint,
    this.separator = ' – ',
    this.firstDate,
    this.lastDate,
    this.maxDays,
    this.enabled = true,
    this.readOnly = false,
    this.required = false,
    this.validator,
    this.autovalidateMode,
    this.onChanged,
    this.onCleared,
    this.prefixIcon,
    this.suffixIcon,
    this.labelMode,
    this.variant,
    this.type,
    this.shape,
    this.size,
    this.textAlign = TextAlign.start,
  });

  final String label;

  /// The range the field starts on.
  final DateTimeRange? initialValue;

  final String? hint;

  /// What goes between the two dates.
  final String separator;

  /// The selectable window.
  final DateTime? firstDate;
  final DateTime? lastDate;

  /// Longest range the field accepts, in days, inclusive of both ends.
  final int? maxDays;

  final bool enabled;

  /// Styled normally but opens nothing — for a range that is displayed rather
  /// than chosen.
  final bool readOnly;

  /// Marks the label, and — unless [validator] replaces the rule — rejects an
  /// empty field when the form validates.
  final bool required;

  /// Replaces the built-in rule entirely.
  final String? Function(DateTimeRange? range)? validator;

  final AutovalidateMode? autovalidateMode;

  /// Fires with the picked range.
  final ValueChanged<DateTimeRange>? onChanged;

  /// Providing it is what puts the clear button in the field.
  final VoidCallback? onCleared;

  final Widget? prefixIcon;
  final Widget? suffixIcon;

  /// Null follows [AppInputConfig.defaults].
  final AppInputLabelMode? labelMode;
  final AppVariant? variant;
  final AppInputType? type;
  final AppShape? shape;
  final AppSize? size;

  final TextAlign textAlign;

  /// The rule applied when no [validator] is given: a required field holds a
  /// range, and a range is no wider than [maxDays].
  static String? validate(
    DateTimeRange? range, {
    bool required = false,
    int? maxDays,
  }) {
    if (range == null) {
      return required ? AppInputStyle.config.requiredMessage : null;
    }
    if (maxDays != null && range.duration.inDays + 1 > maxDays) {
      return AppTexts.current.rangeTooLong(maxDays);
    }
    return null;
  }

  @override
  State<AppDateRangeInput> createState() => _AppDateRangeInputState();
}

class _AppDateRangeInputState extends State<AppDateRangeInput> {
  DateTimeRange? _range;

  @override
  void initState() {
    super.initState();
    _range = widget.initialValue;
  }

  @override
  void didUpdateWidget(AppDateRangeInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialValue != oldWidget.initialValue) {
      _range = widget.initialValue;
    }
  }

  DateTime get _firstDate =>
      widget.firstDate ??
      DateTime.now().subtract(const Duration(days: 365 * 100));

  DateTime get _lastDate =>
      widget.lastDate ?? DateTime.now().add(const Duration(days: 365 * 100));

  String get _text {
    final range = _range;
    if (range == null) return '';
    return '${range.start.formattedDate}${widget.separator}'
        '${range.end.formattedDate}';
  }

  Future<void> _pick() async {
    HapticFeedback.selectionClick();
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: _range,
      firstDate: _firstDate,
      lastDate: _lastDate,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;

    HapticFeedback.selectionClick();
    setState(() => _range = picked);
    widget.onChanged?.call(picked);
  }

  void _clear() {
    HapticFeedback.selectionClick();
    setState(() => _range = null);
    widget.onCleared?.call();
  }

  String? _validate() {
    final rule = widget.validator;
    return rule != null
        ? rule(_range)
        : AppDateRangeInput.validate(
            _range,
            required: widget.required,
            maxDays: widget.maxDays,
          );
  }

  Widget? _trailing() {
    if (widget.suffixIcon != null) return widget.suffixIcon;
    if (!widget.enabled || widget.readOnly) return null;

    const calendar = Icon(Icons.date_range_outlined);
    if (widget.onCleared == null || _range == null) return calendar;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: _clear,
          tooltip: AppTexts.of(context).clear,
          icon: const Icon(Icons.close),
        ),
        calendar,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final alignment = AppInputStyle.alignmentOf(widget.textAlign);

    return InputFieldLayout(
      label: widget.label,
      required: widget.required,
      labelMode: widget.labelMode,
      variant: widget.variant,
      size: widget.size,
      textAlign: widget.textAlign,
      field: FormField<DateTimeRange>(
        initialValue: _range,
        enabled: widget.enabled,
        autovalidateMode:
            widget.autovalidateMode ?? AppInputStyle.config.autovalidateMode,
        validator: (_) => _validate(),
        builder: (state) => MergeSemantics(
          child: Semantics(
            button: true,
            enabled: widget.enabled && !widget.readOnly,
            child: InkWell(
              onTap: widget.enabled && !widget.readOnly
                  ? () async {
                      await _pick();
                      if (mounted) state.didChange(_range);
                    }
                  : null,
              child: InputDecorator(
                decoration:
                    AppInputStyle.decoration(
                      context,
                      variant: widget.variant,
                      type: widget.type,
                      shape: widget.shape,
                      size: widget.size,
                      label: widget.label,
                      labelMode: widget.labelMode,
                      required: widget.required,
                      hint: widget.hint,
                      prefixIcon: widget.prefixIcon,
                      suffixIcon: _trailing(),
                      enabled: widget.enabled,
                    ).copyWith(
                      error: AppInputStyle.decorationErrorOrNull(
                        context,
                        state.errorText,
                        type: widget.type,
                      ),
                    ),
                isEmpty: _range == null,
                child: _range == null
                    ? null
                    : Align(
                        alignment: alignment,
                        child: Text(
                          _text,
                          textAlign: widget.textAlign,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppInputStyle.valueStyle(
                            context,
                            size: widget.size,
                            variant: widget.variant,
                            enabled: widget.enabled,
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
''';

  /// Returns the generated appFilePickerField template.
  static String appFilePickerField() => r'''
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_input_style.dart';
import './input_title.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/constants/app_texts.dart';
import '../../../core/utils/extensions.dart';

/// One attachment held by an [AppFilePickerField].
class AppPickedFile {
  const AppPickedFile({required this.name, this.path, this.sizeBytes});

  final String name;

  /// Where the bytes are, when they are on disk.
  final String? path;

  final int? sizeBytes;

  /// Lower-case extension without the dot, or empty when the name has none.
  String get extension {
    final dot = name.lastIndexOf('.');
    return dot <= 0 ? '' : name.substring(dot + 1).toLowerCase();
  }

  /// Whether this can be drawn as a thumbnail.
  bool get isImage => const {
    'jpg',
    'jpeg',
    'png',
    'gif',
    'webp',
    'bmp',
    'heic',
  }.contains(extension);

  /// Size as a person reads it — "480 KB", "1.2 MB".
  String? get readableSize {
    final bytes = sizeBytes;
    if (bytes == null) return null;
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// The icon that stands in for a file with no thumbnail.
  IconData get icon => switch (extension) {
    'pdf' => Icons.picture_as_pdf_outlined,
    'doc' || 'docx' || 'txt' || 'rtf' => Icons.description_outlined,
    'xls' || 'xlsx' || 'csv' => Icons.table_chart_outlined,
    'zip' || 'rar' || '7z' => Icons.folder_zip_outlined,
    'mp3' || 'wav' || 'm4a' => Icons.audiotrack_outlined,
    'mp4' || 'mov' || 'avi' => Icons.movie_outlined,
    _ => Icons.insert_drive_file_outlined,
  };
}

/// A field whose value is a list of attachments: an area that opens the app's
/// own picker, and a row per file with a thumbnail and a remove button.
class AppFilePickerField extends StatelessWidget {
  const AppFilePickerField({
    super.key,
    required this.label,
    required this.files,
    this.onPick,
    this.onChanged,
    this.hint,
    this.maxFiles,
    this.enabled = true,
    this.readOnly = false,
    this.required = false,
    this.validator,
    this.autovalidateMode,
    this.labelMode,
    this.variant,
    this.type,
    this.shape,
    this.size,
  });

  final String label;

  /// The attachments held right now.
  final List<AppPickedFile> files;

  /// Opens whatever picker the app uses and resolves to what was chosen.
  final Future<List<AppPickedFile>?> Function()? onPick;

  /// Called with the complete new list, added or removed.
  final ValueChanged<List<AppPickedFile>>? onChanged;

  /// Copy on the add area.
  final String? hint;

  /// Ceiling on how many may be held.
  final int? maxFiles;

  final bool enabled;

  /// Shows the attachments without letting them be changed.
  final bool readOnly;

  /// Marks the label, and — unless [validator] replaces the rule — rejects an
  /// empty field when the form validates.
  final bool required;

  /// Replaces the built-in rule entirely.
  final String? Function(List<AppPickedFile> files)? validator;

  final AutovalidateMode? autovalidateMode;

  /// Null follows [AppInputConfig.defaults].
  final AppInputLabelMode? labelMode;
  final AppVariant? variant;
  final AppInputType? type;
  final AppShape? shape;
  final AppSize? size;

  /// The rule applied when no [validator] is given: a required field holds at
  /// least one file, and no more than [max] are held.
  static String? validate(
    List<AppPickedFile> files, {
    bool required = false,
    int? max,
  }) {
    if (required && files.isEmpty) {
      return AppInputStyle.config.requiredMessage;
    }
    if (max != null && files.length > max) {
      return AppTexts.current.attachAtMost(max);
    }
    return null;
  }

  bool get _atLimit => maxFiles != null && files.length >= maxFiles!;

  String? _validate() {
    final rule = validator;
    return rule != null
        ? rule(files)
        : validate(files, required: required, max: maxFiles);
  }

  Future<void> _add(FormFieldState<List<AppPickedFile>> state) async {
    final pick = onPick;
    // Never null here; the local keeps it non-null below.
    if (pick == null) return;
    HapticFeedback.selectionClick();
    final picked = await pick();
    if (picked == null || picked.isEmpty) return;

    final next = [...files, ...picked];
    final limited = maxFiles == null ? next : next.take(maxFiles!).toList();
    state.didChange(limited);
    onChanged?.call(limited);
  }

  void _remove(int index, FormFieldState<List<AppPickedFile>> state) {
    HapticFeedback.selectionClick();
    final next = [...files]..removeAt(index);
    state.didChange(next);
    onChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    assert(
      (onPick != null && onChanged != null) || readOnly || !enabled,
      'AppFilePickerField: a field that can be added to needs onPick and '
      'onChanged. Pass readOnly: true for one that only lists what is there.',
    );

    return InputFieldLayout(
      label: label,
      required: required,
      labelMode: labelMode,
      variant: variant,
      size: size,
      field: FormField<List<AppPickedFile>>(
        initialValue: files,
        enabled: enabled,
        autovalidateMode:
            autovalidateMode ?? AppInputStyle.config.autovalidateMode,
        validator: (_) => _validate(),
        builder: (state) {
          final error = state.errorText;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < files.length; i++)
                _FileRow(
                  file: files[i],
                  variant: variant,
                  onRemove: enabled && !readOnly
                      ? () => _remove(i, state)
                      : null,
                ),
              if (enabled && !readOnly && !_atLimit)
                _addArea(context, state, error != null),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppDesign.space4),
                  child: Text(error, style: AppInputStyle.errorStyle(context)),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _addArea(
    BuildContext context,
    FormFieldState<List<AppPickedFile>> state,
    bool hasError,
  ) {
    final config = AppInputStyle.config;
    final accent = AppInputStyle.accentOrNull(context, variant);
    final theme = context.theme;
    final edge = accent ?? theme.colorScheme.outline;
    final borderColor = hasError
        ? theme.colorScheme.error
        : edge.withValues(alpha: config.idleBorderOpacity);
    final baseFill =
        theme.inputDecorationTheme.fillColor ?? theme.colorScheme.surface;

    final resolvedType = type ?? config.type;
    final isUnderline = resolvedType == AppInputType.underline;
    final radius = AppInputStyle.radiusOf(type: type, shape: shape);
    final edgeSide = BorderSide(
      color: borderColor,
      width: config.idleBorderWidth,
    );

    return Semantics(
      button: true,
      label: hint ?? AppTexts.of(context).addFile,
      child: InkWell(
        onTap: () => _add(state),
        borderRadius: radius,
        child: Container(
          width: double.infinity,
          padding: AppDesign.padding16,
          decoration: BoxDecoration(
            borderRadius: isUnderline ? null : radius,
            border: isUnderline
                ? Border(bottom: edgeSide)
                : Border.fromBorderSide(edgeSide),
            color: resolvedType != AppInputType.filled
                ? null
                : accent == null
                ? baseFill
                : Color.alphaBlend(
                    accent.withValues(alpha: config.fillOpacity),
                    baseFill,
                  ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: AppDesign.space8,
            children: [
              Icon(
                Icons.attach_file,
                size: AppInputStyle.configOf(size).iconSize,
                color: accent,
              ),
              Text(
                hint ?? AppTexts.of(context).addFile,
                style: AppInputStyle.valueStyle(
                  context,
                  size: size,
                  variant: variant,
                  enabled: enabled,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FileRow extends StatelessWidget {
  const _FileRow({required this.file, required this.onRemove, this.variant});

  final AppPickedFile file;
  final VoidCallback? onRemove;
  final AppVariant? variant;

  @override
  Widget build(BuildContext context) {
    final accent = AppInputStyle.accentOf(context, variant);
    final size = file.readableSize;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppDesign.space8),
      child: Row(
        spacing: AppDesign.space12,
        children: [
          ClipRRect(
            borderRadius: AppDesign.borderRadius8,
            child: SizedBox.square(
              dimension: AppDesign.touchTarget,
              child: _thumbnail(context, accent),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.bodyMedium,
                ),
                if (size != null)
                  Text(
                    size,
                    style: context.textTheme.bodySmall?.copyWith(
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          if (onRemove != null)
            IconButton(
              onPressed: onRemove,
              tooltip: AppTexts.of(context).remove,
              icon: const Icon(Icons.close),
            ),
        ],
      ),
    );
  }

  Widget _thumbnail(BuildContext context, Color accent) {
    final path = file.path;
    if (file.isImage && path != null) {
      return Image.file(
        File(path),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _icon(context, accent),
      );
    }
    return _icon(context, accent);
  }

  Widget _icon(BuildContext context, Color accent) => ColoredBox(
    color: accent.withValues(alpha: AppInputStyle.config.fillOpacity * 2),
    child: Icon(file.icon, color: accent, size: AppDesign.iconMedium),
  );
}
''';

  /// Returns the generated appRating template.
  static String appRating() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_input_style.dart';
import './input_title.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/constants/app_texts.dart';
import '../../../core/utils/extensions.dart';

/// A star rating, both ways round: tappable when [onChanged] is given, a
/// read-only score when it is not.
class AppRating extends StatelessWidget {
  const AppRating({
    super.key,
    required this.value,
    this.onChanged,
    this.label,
    this.count = 5,
    this.allowHalf = false,
    this.allowClear = false,
    this.required = false,
    this.validator,
    this.autovalidateMode,
    this.starSize,
    this.showValueLabel = false,
    this.icon = Icons.star_rounded,
    this.emptyIcon,
    this.variant,
    this.labelMode,
    this.readOnly = false,
  });

  /// The score, from 0 to [count].
  final double value;

  /// Pass null for a display-only rating: no taps, no haptics, and no place in
  /// a form.
  final ValueChanged<double>? onChanged;

  /// Shown above the stars, like any other field's label.
  final String? label;

  final int count;

  /// Whether a tap on the left half of a star scores a half.
  final bool allowHalf;

  /// Whether tapping the current score again clears it back to 0 — the way out
  /// of a rating given by accident.
  final bool allowClear;

  /// Marks the label, and — unless [validator] replaces the rule — refuses to
  /// validate at 0.
  final bool required;

  /// Replaces the built-in rule entirely.
  final String? Function(double value)? validator;

  final AutovalidateMode? autovalidateMode;

  /// Null takes the icon size from [AppSize.large]'s metrics, which is the
  /// scale a rating is read at.
  final double? starSize;

  /// Whether the numeric score sits beside the stars — "4.5".
  final bool showValueLabel;

  final IconData icon;

  /// The unfilled star.
  final IconData? emptyIcon;

  /// Null follows [AppInputConfig.defaults].
  final AppVariant? variant;
  final AppInputLabelMode? labelMode;

  /// Freezes the score without taking the rating out of the form — see
  /// [ReadOnlyGate].
  final bool readOnly;

  /// The rule applied when no [validator] is given: a required rating is not 0.
  static String? validate(double value, {bool required = false}) =>
      required && value <= 0 ? AppTexts.current.requiredRating : null;

  bool get _enabled => onChanged != null || readOnly;

  bool get _interactive => _enabled && !readOnly;

  double get _starSize =>
      starSize ?? AppInputStyle.configOf(AppSize.large).iconSize;

  double _scoreFor(int index, double dx) {
    if (!allowHalf) return index + 1;
    return dx < _starSize / 2 ? index + 0.5 : index + 1;
  }

  void _report(double score) {
    HapticFeedback.selectionClick();
    onChanged?.call(allowClear && score == value ? 0 : score);
  }

  @override
  Widget build(BuildContext context) {
    final stars = _stars(context);
    final title = label;

    if (title == null) return stars;

    return InputFieldLayout(
      label: title,
      required: required,
      labelMode: labelMode,
      variant: variant,
      field: stars,
    );
  }

  Widget _stars(BuildContext context) {
    final row = Semantics(
      slider: _interactive,
      value: '${value.toStringAsFixed(allowHalf ? 1 : 0)} of $count',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++) _star(context, i),
          if (showValueLabel) ...[
            const SizedBox(width: AppDesign.space8),
            Text(
              value.toStringAsFixed(allowHalf ? 1 : 0),
              style: context.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ],
      ),
    );

    if (!_enabled) return row;

    return SelectionFormField<double>(
      value: value,
      autovalidateMode: autovalidateMode,
      validator: validator ?? (score) => validate(score, required: required),
      builder: (_) => ReadOnlyGate(
        readOnly: readOnly,
        child: Align(alignment: AlignmentDirectional.centerStart, child: row),
      ),
    );
  }

  Widget _star(BuildContext context, int index) {
    final accent = AppInputStyle.accentOf(context, variant);
    final filled = value >= index + 1;
    final half = allowHalf && !filled && value >= index + 0.5;

    final star = Icon(
      filled
          ? icon
          : half
          ? Icons.star_half_rounded
          : (emptyIcon ?? _outlineOf(icon)),
      size: _starSize,
      color: filled || half
          ? accent
          : accent.withValues(alpha: AppInputStyle.config.idleBorderOpacity),
    );

    if (!_interactive) return star;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (details) =>
          _report(_scoreFor(index, details.localPosition.dx)),
      child: Padding(
        padding: EdgeInsets.symmetric(
          vertical: (AppDesign.touchTarget - _starSize).clamp(0, 24) / 2,
        ),
        child: star,
      ),
    );
  }

  static IconData _outlineOf(IconData icon) => switch (icon) {
    Icons.star_rounded => Icons.star_outline_rounded,
    Icons.star => Icons.star_border,
    Icons.favorite => Icons.favorite_border,
    Icons.circle => Icons.circle_outlined,
    _ => icon,
  };
}
''';
}
