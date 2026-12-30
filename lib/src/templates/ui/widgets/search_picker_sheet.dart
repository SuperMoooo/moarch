/// Returns the generated searchPickerSheet template.
String searchPickerSheetTemplate() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_input_style.dart';
import './app_search_field.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/constants/app_texts.dart';
import '../../../core/utils/extensions.dart';

/// A bottom sheet that picks one row out of a long list, with a search field
/// pinned above it.
class SearchPickerSheet<T> extends StatefulWidget {
  /// Creates the sheet.
  const SearchPickerSheet({
    super.key,
    required this.title,
    required this.items,
    required this.idOf,
    required this.labelOf,
    this.selectedId,
    this.selectedIds = const [],
    this.multiSelect = false,
    this.maxSelected,
    this.doneLabel,
    this.searchHint,
    this.leadingOf,
    this.trailingLabelOf,
    this.filter,
    this.emptyLabel,
    this.variant,
  });

  /// Heading over the search field.
  final String title;

  /// Rows to choose from.
  final List<T> items;

  /// Extracts the id used to mark the current selection.
  final String Function(T item) idOf;

  /// Extracts the row's display text — and, unless [matches] says otherwise,
  /// the text the query is compared against.
  final String Function(T item) labelOf;

  /// The row to mark as current and to open the list scrolled to.
  final String? selectedId;

  /// The rows already ticked, when [multiSelect].
  final List<String> selectedIds;

  /// Puts a checkbox on every row and a Done button under the list.
  final bool multiSelect;

  /// Ceiling on how many may be ticked.
  final int? maxSelected;

  /// Copy on the confirm button.
  final String? doneLabel;

  /// Placeholder in the search field.
  final String? searchHint;

  /// Optional leading widget per row — a flag, an avatar, an icon.
  final Widget Function(T item)? leadingOf;

  /// Optional dimmed text at the end of a row, for a secondary value like a
  /// calling code.
  final String Function(T item)? trailingLabelOf;

  /// Replaces the default filter, which is a case-insensitive `contains` over
  /// [labelOf].
  final List<T> Function(List<T> items, String query)? filter;

  /// Shown in place of the list when nothing matches.
  final String? emptyLabel;

  /// Null follows [AppInputConfig.defaults].
  final AppVariant? variant;

  /// Opens the sheet and resolves to the picked item, or null if dismissed.
  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    required List<T> items,
    required String Function(T item) idOf,
    required String Function(T item) labelOf,
    String? selectedId,
    String? searchHint,
    Widget Function(T item)? leadingOf,
    String Function(T item)? trailingLabelOf,
    List<T> Function(List<T> items, String query)? filter,
    String? emptyLabel,
    AppVariant? variant,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SearchPickerSheet<T>(
        title: title,
        items: items,
        idOf: idOf,
        labelOf: labelOf,
        selectedId: selectedId,
        searchHint: searchHint,
        leadingOf: leadingOf,
        trailingLabelOf: trailingLabelOf,
        filter: filter,
        emptyLabel: emptyLabel,
        variant: variant,
      ),
    );
  }

  /// Opens the sheet in multi-select mode and resolves to everything ticked
  /// when Done was tapped, or null if it was dismissed.
  static Future<List<T>?> showMulti<T>(
    BuildContext context, {
    required String title,
    required List<T> items,
    required String Function(T item) idOf,
    required String Function(T item) labelOf,
    List<String> selectedIds = const [],
    int? maxSelected,
    String? doneLabel,
    String? searchHint,
    Widget Function(T item)? leadingOf,
    String Function(T item)? trailingLabelOf,
    List<T> Function(List<T> items, String query)? filter,
    String? emptyLabel,
    AppVariant? variant,
  }) {
    return showModalBottomSheet<List<T>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SearchPickerSheet<T>(
        title: title,
        items: items,
        idOf: idOf,
        labelOf: labelOf,
        selectedIds: selectedIds,
        multiSelect: true,
        maxSelected: maxSelected,
        doneLabel: doneLabel,
        searchHint: searchHint,
        leadingOf: leadingOf,
        trailingLabelOf: trailingLabelOf,
        filter: filter,
        emptyLabel: emptyLabel,
        variant: variant,
      ),
    );
  }

  @override
  State<SearchPickerSheet<T>> createState() => _SearchPickerSheetState<T>();
}

class _SearchPickerSheetState<T> extends State<SearchPickerSheet<T>> {
  late final ScrollController _scrollController = ScrollController(
    initialScrollOffset: _initialOffset,
  );
  String _query = '';

  late final Set<String> _picked = {...widget.selectedIds};

  double get _initialOffset {
    final selectedId =
        widget.selectedId ??
        (widget.selectedIds.isEmpty ? null : widget.selectedIds.first);
    if (selectedId == null) return 0;
    final index = widget.items.indexWhere(
      (item) => widget.idOf(item) == selectedId,
    );
    return index <= 0 ? 0 : index * _rowHeight;
  }

  bool get _atLimit =>
      widget.maxSelected != null && _picked.length >= widget.maxSelected!;

  List<T> get _pickedItems => [
    for (final item in widget.items)
      if (_picked.contains(widget.idOf(item))) item,
  ];

  void _toggle(String id) {
    HapticFeedback.selectionClick();
    setState(() {
      if (!_picked.remove(id)) _picked.add(id);
    });
  }

  List<T> get _filtered {
    final filter = widget.filter;
    if (filter != null) return filter(widget.items, _query);

    final searchText = _query.trim().toLowerCase();
    if (searchText.isEmpty) return widget.items;
    return [
      for (final item in widget.items)
        if (widget.labelOf(item).toLowerCase().contains(searchText)) item,
    ];
  }

  void _onQueryChanged(String query) {
    setState(() => _query = query);
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final mediaQuery = MediaQuery.of(context);
    final accent = AppInputStyle.accentOf(context, widget.variant);

    return Padding(
      padding: EdgeInsets.only(bottom: mediaQuery.viewInsets.bottom),
      child: Material(
        color: theme.colorScheme.surface,
        clipBehavior: Clip.antiAlias,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDesign.radius24),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: mediaQuery.size.height * _maxHeightFactor,
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _header(theme),
                Divider(height: 1, color: theme.colorScheme.outlineVariant),
                Flexible(child: _results(theme, accent)),
                if (widget.multiSelect) _confirmBar(theme, accent),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(ThemeData theme) => Padding(
    padding: AppDesign.padding16,
    child: Column(
      children: [
        Text(
          widget.title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppDesign.space12),
        AppSearchField(
          hint: widget.searchHint,
          autofocus: true,
          variant: widget.variant,
          onChanged: _onQueryChanged,
        ),
      ],
    ),
  );

  Widget _results(ThemeData theme, Color accent) {
    final matches = _filtered;
    if (matches.isEmpty) return _emptyMessage(theme);
    return ListView.builder(
      controller: _scrollController,
      itemExtent: _rowHeight,
      padding: EdgeInsets.zero,
      itemCount: matches.length,
      itemBuilder: (context, index) => _row(matches[index], theme, accent),
    );
  }

  Widget _emptyMessage(ThemeData theme) => Padding(
    padding: AppDesign.padding24,
    child: Text(
      widget.emptyLabel ?? AppTexts.of(context).noMatches,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    ),
  );

  Widget _row(T item, ThemeData theme, Color accent) {
    final id = widget.idOf(item);
    final isSelected = widget.multiSelect
        ? _picked.contains(id)
        : id == widget.selectedId;
    final canTap = !widget.multiSelect || isSelected || !_atLimit;

    return ListTile(
      enabled: canTap,
      selected: isSelected,
      selectedColor: accent,
      leading: widget.leadingOf?.call(item),
      title: Text(
        widget.labelOf(item),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: isSelected ? const TextStyle(fontWeight: FontWeight.bold) : null,
      ),
      trailing: _rowTrailing(
        theme: theme,
        accent: accent,
        trailingLabel: widget.trailingLabelOf?.call(item),
        selected: isSelected,
        enabled: canTap,
        id: id,
      ),
      onTap: canTap ? () => _pick(item) : null,
    );
  }

  void _pick(T item) {
    if (widget.multiSelect) {
      _toggle(widget.idOf(item));
      return;
    }
    HapticFeedback.selectionClick();
    Navigator.pop(context, item);
  }

  Widget? _rowTrailing({
    required ThemeData theme,
    required Color accent,
    required String? trailingLabel,
    required bool selected,
    required bool enabled,
    required String id,
  }) {
    final label = trailingLabel == null
        ? null
        : Text(
            trailingLabel,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: selected ? accent : theme.colorScheme.onSurfaceVariant,
            ),
          );

    if (!widget.multiSelect) return label;

    final checkbox = Checkbox(
      value: selected,
      activeColor: accent,
      onChanged: enabled ? (_) => _toggle(id) : null,
    );

    if (label == null) return checkbox;
    return Row(mainAxisSize: MainAxisSize.min, children: [label, checkbox]);
  }

  Widget _confirmBar(ThemeData theme, Color accent) {
    final max = widget.maxSelected;
    return Container(
      padding: AppDesign.padding16,
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        spacing: AppDesign.space12,
        children: [
          Expanded(
            child: Text(
              max == null
                  ? '${_picked.length} selected'
                  : '${_picked.length} of $max selected',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: accent),
            onPressed: () {
              HapticFeedback.selectionClick();
              Navigator.pop(context, _pickedItems);
            },
            child: Text(widget.doneLabel ?? AppTexts.of(context).done),
          ),
        ],
      ),
    );
  }
}

const double _rowHeight = 56;

const double _maxHeightFactor = 0.85;
''';
