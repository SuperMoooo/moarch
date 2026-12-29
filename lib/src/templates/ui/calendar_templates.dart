/// Templates for the calendar family: the inline month grid, as opposed to the
/// platform date picker `AppDateInput` opens.
class CalendarTemplates {
  /// Returns the generated appCalendar template.
  static String appCalendar() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:table_calendar/table_calendar.dart';

import '../app_variants.dart';
import '../../../core/constants/app_design.dart';

/// How much of the month [AppCalendar] shows at once.
enum AppCalendarFormat { month, twoWeeks, week }

/// The column a week starts in.
enum AppCalendarWeekStart { monday, saturday, sunday }

/// An inline month calendar — the sibling of `AppDateInput`, which opens the
/// platform picker instead of showing the grid.
class AppCalendar extends StatefulWidget {
  const AppCalendar({
    super.key,
    this.selected,
    this.onSelected,
    this.events = const <DateTime, int>{},
    this.eventColors = const <DateTime, List<Color>>{},
    this.onMonthChanged,
    this.firstDate,
    this.lastDate,
    this.focusedMonth,
    this.format = AppCalendarFormat.month,
    this.canChangeFormat = false,
    this.weekStart = AppCalendarWeekStart.monday,
    this.selectableDay,
    this.variant,
    this.dayShape = AppShape.pill,
    this.locale,
    this.rowHeight = 46,
    this.readOnly = false,
  });

  /// The day drawn as selected.
  final DateTime? selected;

  /// Called with the tapped day.
  final ValueChanged<DateTime>? onSelected;

  /// Day → how many dots to draw under it in the accent color.
  final Map<DateTime, int> events;

  /// Day → the color of each dot under it, for the days whose dots are not all
  /// the same thing — a status, a calendar they came from, a category.
  final Map<DateTime, List<Color>> eventColors;

  /// Called with the first and last day now on screen, whenever the page turns
  /// or the format changes — the range to fetch [events] for.
  final void Function(DateTime first, DateTime last)? onMonthChanged;

  /// Defaults to five years back.
  final DateTime? firstDate;

  /// Defaults to five years on.
  final DateTime? lastDate;

  /// The month to open on.
  final DateTime? focusedMonth;

  /// How much is shown at once.
  final AppCalendarFormat format;

  /// Shows the format button and lets a vertical swipe collapse the month to
  /// two weeks or one.
  final bool canChangeFormat;

  final AppCalendarWeekStart weekStart;

  /// Days this returns false for are greyed and refuse a tap — booked-out
  /// dates, weekends on a business calendar.
  final bool Function(DateTime day)? selectableDay;

  /// Colors the selected day, today's ring and the event dots.
  final AppVariant? variant;

  /// Corners of the selected day and today.
  final AppShape dayShape;

  /// Shows the month at full strength but refuses to change the selection.
  final bool readOnly;

  /// A locale tag such as `'pt_PT'`.
  final String? locale;

  final double rowHeight;

  @override
  State<AppCalendar> createState() => _AppCalendarState();
}

typedef _Marker = ({Color? color, int overflow});

class _AppCalendarState extends State<AppCalendar> {
  static const int _maxDots = 3;
  static const double _dotSize = 5;
  static const double _overflowFontSize = 9;
  static const EdgeInsets _dotMargin = EdgeInsets.symmetric(horizontal: 1);

  static BoxDecoration _dotDecoration(Color color) =>
      BoxDecoration(color: color, shape: BoxShape.circle);

  late DateTime _focused;
  late AppCalendarFormat _format;

  @override
  void initState() {
    super.initState();
    _focused = widget.focusedMonth ?? widget.selected ?? DateTime.now();
    _format = widget.format;
  }

  @override
  void didUpdateWidget(AppCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final selected = widget.selected;
    if (selected != null && !isSameDay(selected, oldWidget.selected)) {
      _focused = selected;
    }
    final focusedMonth = widget.focusedMonth;
    if (focusedMonth != null && focusedMonth != oldWidget.focusedMonth) {
      _focused = focusedMonth;
    }
    if (widget.format != oldWidget.format) _format = widget.format;
  }

  Map<DateTime, List<Color?>> get _markers {
    final colored = <DateTime, List<Color?>>{};
    widget.eventColors.forEach((day, colors) {
      if (colors.isEmpty) return;
      final key = DateTime.utc(day.year, day.month, day.day);
      (colored[key] ??= <Color?>[]).addAll(colors);
    });

    final byDay = <DateTime, List<Color?>>{};
    widget.events.forEach((day, count) {
      if (count <= 0) return;
      final key = DateTime.utc(day.year, day.month, day.day);
      if (colored.containsKey(key)) return;
      (byDay[key] ??= <Color?>[]).addAll(List<Color?>.filled(count, null));
    });

    return byDay..addAll(colored);
  }

  int get _weekStartIndex => switch (widget.weekStart) {
    AppCalendarWeekStart.monday => DateTime.monday,
    AppCalendarWeekStart.saturday => DateTime.saturday,
    AppCalendarWeekStart.sunday => DateTime.sunday,
  };

  DateTime _startOfWeek(DateTime day) {
    final offset = (day.weekday - _weekStartIndex + 7) % 7;
    return DateTime(day.year, day.month, day.day - offset);
  }

  (DateTime, DateTime) _visibleRange(DateTime focused) {
    switch (_format) {
      case AppCalendarFormat.month:
        // Day zero of the next month is the last day of this one.
        return (
          DateTime(focused.year, focused.month, 1),
          DateTime(focused.year, focused.month + 1, 0),
        );
      case AppCalendarFormat.twoWeeks:
        final start = _startOfWeek(focused);
        return (start, DateTime(start.year, start.month, start.day + 13));
      case AppCalendarFormat.week:
        final start = _startOfWeek(focused);
        return (start, DateTime(start.year, start.month, start.day + 6));
    }
  }

  void _reportRange() {
    final onMonthChanged = widget.onMonthChanged;
    if (onMonthChanged == null) return;
    final (first, last) = _visibleRange(_focused);
    onMonthChanged(first, last);
  }

  CalendarFormat get _tableFormat => switch (_format) {
    AppCalendarFormat.month => CalendarFormat.month,
    AppCalendarFormat.twoWeeks => CalendarFormat.twoWeeks,
    AppCalendarFormat.week => CalendarFormat.week,
  };

  StartingDayOfWeek get _tableWeekStart => switch (widget.weekStart) {
    AppCalendarWeekStart.monday => StartingDayOfWeek.monday,
    AppCalendarWeekStart.saturday => StartingDayOfWeek.saturday,
    AppCalendarWeekStart.sunday => StartingDayOfWeek.sunday,
  };

  static AppCalendarFormat _formatFrom(CalendarFormat format) =>
      switch (format) {
        CalendarFormat.month => AppCalendarFormat.month,
        CalendarFormat.twoWeeks => AppCalendarFormat.twoWeeks,
        CalendarFormat.week => AppCalendarFormat.week,
      };

  BoxDecoration _dayDecoration([Color? color]) => BoxDecoration(
    color: color,
    shape: _roundDays ? BoxShape.circle : BoxShape.rectangle,
    borderRadius: _roundDays
        ? null
        : widget.dayShape.radius(rounded: AppDesign.borderRadius8),
  );

  bool get _roundDays =>
      widget.dayShape == AppShape.pill && !AppDesign.squareCorners;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final accent = AppAccent.of(context, widget.variant);
    final onAccent = AppAccent.onOf(context, widget.variant);

    final body =
        theme.textTheme.bodyMedium ??
        const TextStyle(fontSize: AppDesign.fontSize14);
    final label =
        theme.textTheme.labelSmall ??
        const TextStyle(fontSize: AppDesign.fontSize12);

    final markers = _markers;
    final today = DateTime.now();
    final enabled = widget.onSelected != null;

    return TableCalendar<_Marker>(
      firstDay: widget.firstDate ?? DateTime(today.year - 5, 1, 1),
      lastDay: widget.lastDate ?? DateTime(today.year + 5, 12, 31),
      focusedDay: _focused,
      locale: widget.locale,
      rowHeight: widget.rowHeight,
      startingDayOfWeek: _tableWeekStart,
      calendarFormat: _tableFormat,
      availableGestures: widget.canChangeFormat
          ? AvailableGestures.all
          : AvailableGestures.horizontalSwipe,
      availableCalendarFormats: widget.canChangeFormat
          ? const {
              CalendarFormat.month: 'Month',
              CalendarFormat.twoWeeks: '2 weeks',
              CalendarFormat.week: 'Week',
            }
          : {_tableFormat: ''},
      selectedDayPredicate: (day) => isSameDay(widget.selected, day),
      enabledDayPredicate: widget.selectableDay,
      eventLoader: (day) {
        final colors = markers[DateTime.utc(day.year, day.month, day.day)];
        if (colors == null) return const <_Marker>[];
        if (colors.length <= _maxDots) {
          return [for (final color in colors) (color: color, overflow: 0)];
        }
        return [
          for (final color in colors.take(_maxDots - 1))
            (color: color, overflow: 0),
          (color: null, overflow: colors.length - _maxDots + 1),
        ];
      },
      onDaySelected: enabled && !widget.readOnly
          ? (selectedDay, focusedDay) {
              HapticFeedback.selectionClick();
              setState(() => _focused = focusedDay);
              widget.onSelected!(selectedDay);
            }
          : null,
      onPageChanged: (focusedDay) {
        // Not setState: TableCalendar has already moved, and rebuilding fights its page animation.
        _focused = focusedDay;
        _reportRange();
      },
      onFormatChanged: (format) {
        setState(() => _format = _formatFrom(format));
        _reportRange();
      },
      headerStyle: HeaderStyle(
        titleCentered: true,
        formatButtonVisible: widget.canChangeFormat,
        formatButtonShowsNext: false,
        headerPadding: const EdgeInsets.symmetric(vertical: AppDesign.space8),
        titleTextStyle:
            theme.textTheme.titleMedium ??
            const TextStyle(
              fontSize: AppDesign.fontSize16,
              fontWeight: FontWeight.w600,
            ),
        leftChevronIcon: Icon(
          Icons.chevron_left,
          color: colorScheme.onSurfaceVariant,
        ),
        rightChevronIcon: Icon(
          Icons.chevron_right,
          color: colorScheme.onSurfaceVariant,
        ),
        formatButtonDecoration: BoxDecoration(
          color: accent.withValues(alpha: AppDesign.tonalOpacity),
          borderRadius: AppDesign.borderRadiusFull,
        ),
        formatButtonTextStyle: TextStyle(
          color: accent,
          fontSize: AppDesign.fontSize13,
          fontWeight: FontWeight.w600,
        ),
        decoration: const BoxDecoration(),
      ),
      daysOfWeekStyle: DaysOfWeekStyle(
        weekdayStyle: label.copyWith(color: colorScheme.onSurfaceVariant),
        weekendStyle: label.copyWith(color: colorScheme.onSurfaceVariant),
      ),
      calendarStyle: CalendarStyle(
        isTodayHighlighted: true,
        outsideDaysVisible: false,
        cellMargin: const EdgeInsets.fromLTRB(
          AppDesign.space4,
          AppDesign.space4,
          AppDesign.space4,
          AppDesign.space8,
        ),
        defaultTextStyle: body,
        weekendTextStyle: body.copyWith(color: colorScheme.onSurfaceVariant),
        disabledTextStyle: body.copyWith(
          color: colorScheme.onSurface.withValues(
            alpha: AppDesign.disabledOpacity,
          ),
        ),
        selectedTextStyle: body.copyWith(
          color: onAccent,
          fontWeight: FontWeight.w600,
        ),
        // One shape for every day: a cell animates between these, and a circle cannot turn into a box.
        defaultDecoration: _dayDecoration(),
        weekendDecoration: _dayDecoration(),
        outsideDecoration: _dayDecoration(),
        disabledDecoration: _dayDecoration(),
        holidayDecoration: _dayDecoration(),
        selectedDecoration: _dayDecoration(accent),
        todayTextStyle: body.copyWith(
          color: accent,
          fontWeight: FontWeight.w600,
        ),
        todayDecoration: _dayDecoration(
          accent.withValues(alpha: AppDesign.tonalOpacity),
        ),
        markerDecoration: _dotDecoration(accent),
        markersMaxCount: _maxDots,
        markerSize: _dotSize,
        // Auto-alignment centers the dots on the circle's edge, where a selected day's fill hides them.
        markersAutoAligned: false,
        markersAlignment: Alignment.bottomCenter,
        markerMargin: _dotMargin,
      ),
      calendarBuilders: CalendarBuilders<_Marker>(
        singleMarkerBuilder: (context, day, marker) {
          if (marker.overflow > 0) {
            return Padding(
              padding: _dotMargin,
              child: Text(
                '+${marker.overflow}',
                style: label.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: _overflowFontSize,
                  fontWeight: FontWeight.w600,
                  height: _dotSize / _overflowFontSize,
                ),
              ),
            );
          }
          final color = marker.color;
          if (color == null) return null;
          return Container(
            width: _dotSize,
            height: _dotSize,
            margin: _dotMargin,
            decoration: _dotDecoration(color),
          );
        },
      ),
    );
  }
}
''';
}
