/// Templates for the content widgets that lay several things out in sequence:
/// a vertical timeline, and a horizontal carousel.
class ContentTemplates {
  /// Returns the generated appTimeline template.
  static String appTimeline() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../app_variants.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';

/// Where one [AppTimelineEntry] stands in the sequence — which is what its node
/// is drawn from.
enum AppTimelineStatus { done, current, pending, failed }

/// One event on an [AppTimeline].
class AppTimelineEntry {
  const AppTimelineEntry({
    required this.title,
    this.subtitle,
    this.timestamp,
    this.status = AppTimelineStatus.done,
    this.icon,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String? subtitle;

  /// Shown under the subtitle, dimmed — "2 hours ago", "14:32", a date.
  final String? timestamp;

  final AppTimelineStatus status;

  /// Drawn inside the node instead of a dot — a check, a truck, a warning.
  final IconData? icon;

  final Widget? trailing;
  final VoidCallback? onTap;
}

/// A vertical sequence of events, each on a node joined to the next by a line —
/// an order's progress, an audit trail, a delivery status.
class AppTimeline extends StatelessWidget {
  const AppTimeline({
    super.key,
    required this.entries,
    this.variant,
    this.nodeSize = 16,
    this.shape = AppShape.pill,
    this.padding,
  });

  final List<AppTimelineEntry> entries;

  /// Null uses the primary color.
  final AppVariant? variant;

  /// Diameter of a node.
  final double nodeSize;

  /// Corners of a node.
  final AppShape shape;

  final EdgeInsetsGeometry? padding;

  /// One row, for a caller building its own lazy list:
  static Widget entryBuilder(
    AppTimelineEntry entry, {
    required bool isLast,
    AppVariant? variant,
    double nodeSize = 16,
    AppShape shape = AppShape.pill,
  }) => _TimelineRow(
    entry: entry,
    isLast: isLast,
    variant: variant,
    nodeSize: nodeSize,
    shape: shape,
  );

  @override
  Widget build(BuildContext context) {
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < entries.length; i++)
          _TimelineRow(
            entry: entries[i],
            isLast: i == entries.length - 1,
            variant: variant,
            nodeSize: nodeSize,
            shape: shape,
          ),
      ],
    );

    return padding == null ? column : Padding(padding: padding!, child: column);
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.entry,
    required this.isLast,
    required this.nodeSize,
    required this.shape,
    this.variant,
  });

  final AppTimelineEntry entry;
  final bool isLast;
  final double nodeSize;
  final AppShape shape;
  final AppVariant? variant;

  Color _colorOf(BuildContext context) {
    final accent = AppAccent.of(context, variant);
    return switch (entry.status) {
      AppTimelineStatus.failed => context.colorScheme.error,
      AppTimelineStatus.pending => accent.withValues(
        alpha: AppDesign.borderOpacity,
      ),
      _ => accent,
    };
  }

  @override
  Widget build(BuildContext context) {
    final color = _colorOf(context);
    final content = _content(context);

    return IntrinsicHeight(
      child: Row(
        // Without stretch the rail is only as tall as its dot, and the line never reaches the next node.
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: nodeSize * 2,
            child: Column(
              children: [
                _node(color),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: nodeSize / 8,
                      margin: const EdgeInsets.symmetric(
                        vertical: AppDesign.space4,
                      ),
                      color: color.withValues(alpha: 0.4),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                left: AppDesign.space4,
                bottom: isLast ? 0 : AppDesign.space16,
              ),
              child: entry.onTap == null
                  ? content
                  // An InkWell ripples but announces nothing.
                  : Semantics(
                      button: true,
                      child: InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          entry.onTap!();
                        },
                        borderRadius: AppDesign.borderRadius8,
                        child: content,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _node(Color color) {
    final hollow = entry.status == AppTimelineStatus.pending;
    final ringed = entry.status == AppTimelineStatus.current;
    final icon = entry.icon;

    return Container(
      margin: const EdgeInsets.only(top: AppDesign.space4),
      width: nodeSize,
      height: nodeSize,
      decoration: BoxDecoration(
        borderRadius: shape.radius(rounded: AppDesign.borderRadius4),
        color: hollow ? Colors.transparent : color,
        border: Border.all(
          color: color,
          width: ringed ? nodeSize / 4 : nodeSize / 8,
        ),
      ),
      child: icon == null
          ? null
          : FittedBox(
              fit: BoxFit.scaleDown,
              child: Icon(
                icon,
                color: hollow
                    ? color
                    : color.computeLuminance() > 0.179
                    ? Colors.black
                    : Colors.white,
              ),
            ),
    );
  }

  Widget _content(BuildContext context) {
    final subtitle = entry.subtitle;
    final timestamp = entry.timestamp;
    final trailing = entry.trailing;
    final dimmed = entry.status == AppTimelineStatus.pending;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.title,
                style: context.textTheme.bodyLarge?.copyWith(
                  fontWeight: entry.status == AppTimelineStatus.current
                      ? FontWeight.bold
                      : FontWeight.w500,
                  color: dimmed ? context.colorScheme.onSurfaceVariant : null,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle,
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              if (timestamp != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppDesign.space4),
                  child: Text(
                    timestamp,
                    style: context.textTheme.bodySmall?.copyWith(
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
        // Not a null-aware element: this must compile on an older Dart.
        trailing ?? const SizedBox.shrink(),
      ],
    );
  }
}
''';

  /// Returns the generated appCarousel template.
  static String appCarousel() => r'''
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_variants.dart';
import '../../../core/constants/app_design.dart';

/// A swipeable row of pages with dots underneath — a product gallery, an
/// onboarding sequence, a set of promo cards.
class AppCarousel extends StatefulWidget {
  const AppCarousel({
    super.key,
    required this.children,
    this.aspectRatio = 16 / 9,
    this.height,
    this.autoPlay,
    this.viewportFraction = 1,
    this.showIndicator = true,
    this.indicatorInside = false,
    this.onPageChanged,
    this.initialPage = 0,
    this.padEnds = true,
    this.shape,
    this.variant,
  });

  final List<Widget> children;

  /// Shape of a page when no [height] is given.
  final double aspectRatio;

  /// A fixed height instead of an [aspectRatio] — for a carousel in a layout
  /// that decides its own size.
  final double? height;

  /// Null leaves the carousel still until it is swiped.
  final Duration? autoPlay;

  /// Below 1 the neighbouring pages peek in at the edges, which is what tells
  /// the user there is more to swipe to.
  final double viewportFraction;

  final bool showIndicator;

  /// Whether the dots sit over the last of the page or under it.
  final bool indicatorInside;

  final ValueChanged<int>? onPageChanged;
  final int initialPage;

  /// Whether a peeking carousel insets its first and last page so they can
  /// still be centered.
  final bool padEnds;

  /// Clips each page; null leaves the pages as they are.
  final AppShape? shape;

  /// Null uses the primary color.
  final AppVariant? variant;

  @override
  State<AppCarousel> createState() => _AppCarouselState();
}

class _AppCarouselState extends State<AppCarousel> {
  late final PageController _controller = PageController(
    initialPage: widget.initialPage,
    viewportFraction: widget.viewportFraction,
  );

  Timer? _timer;
  int _page = 0;

  bool _userTookOver = false;

  @override
  void initState() {
    super.initState();
    _page = widget.initialPage;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // MediaQuery is not readable in initState, and "reduce motion" can change while the app is open.
    _syncTimer();
  }

  @override
  void didUpdateWidget(AppCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.autoPlay != oldWidget.autoPlay ||
        widget.children.length != oldWidget.children.length) {
      _syncTimer();
    }
  }

  void _syncTimer() {
    _timer?.cancel();
    _timer = null;

    final interval = widget.autoPlay;
    if (interval == null || _userTookOver) return;
    if (widget.children.length < 2) return;
    if (MediaQuery.disableAnimationsOf(context)) return;

    _timer = Timer.periodic(interval, (_) => _advance());
  }

  void _advance() {
    if (!_controller.hasClients) return;
    final next = _page + 1;
    if (next >= widget.children.length) {
      _controller.animateToPage(
        0,
        duration: AppDesign.duration500,
        curve: AppDesign.curveStandard,
      );
      return;
    }
    _controller.nextPage(
      duration: AppDesign.duration300,
      curve: AppDesign.curveStandard,
    );
  }

  void _onPageChanged(int page) {
    setState(() => _page = page);
    widget.onPageChanged?.call(page);
  }

  void _onUserScroll() {
    if (_userTookOver) return;
    _userTookOver = true;
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shape = widget.shape;
    final pages = NotificationListener<ScrollStartNotification>(
      onNotification: (notification) {
        if (notification.dragDetails != null) _onUserScroll();
        return false;
      },
      child: PageView(
        controller: _controller,
        onPageChanged: _onPageChanged,
        padEnds: widget.padEnds,
        children: [
          for (final child in widget.children)
            shape == null
                ? child
                : ClipRRect(
                    borderRadius: shape.radius(
                      rounded: AppDesign.borderRadius16,
                    ),
                    child: child,
                  ),
        ],
      ),
    );

    final sized = widget.height != null
        ? SizedBox(height: widget.height, child: pages)
        : AspectRatio(aspectRatio: widget.aspectRatio, child: pages);

    if (!widget.showIndicator || widget.children.length < 2) return sized;

    final dots = AppCarouselDots(
      count: widget.children.length,
      index: _page,
      variant: widget.variant,
    );

    if (!widget.indicatorInside) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          sized,
          const SizedBox(height: AppDesign.space8),
          dots,
        ],
      );
    }

    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        sized,
        Padding(padding: AppDesign.padding12, child: dots),
      ],
    );
  }
}

/// The page dots on their own, so a caller driving its own [PageView] — or a
/// paged onboarding flow — can still wear the kit's indicator.
class AppCarouselDots extends StatelessWidget {
  const AppCarouselDots({
    super.key,
    required this.count,
    required this.index,
    this.variant,
  });

  final int count;
  final int index;
  final AppVariant? variant;

  @override
  Widget build(BuildContext context) {
    final accent = AppAccent.of(context, variant);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: AppDesign.space4,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: AppDesign.duration200,
            height: AppDesign.space8,
            width: i == index ? AppDesign.space24 : AppDesign.space8,
            decoration: BoxDecoration(
              color: i == index
                  ? accent
                  : accent.withValues(alpha: AppDesign.borderOpacity),
              borderRadius: AppDesign.borderRadiusFull,
            ),
          ),
      ],
    );
  }
}
''';
}
