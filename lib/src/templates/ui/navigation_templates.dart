/// Templates for the navigation shells: the bottom bar, tabs, the drawer, and
/// the rail a wide screen shows instead of a bottom bar.
class NavigationTemplates {
  /// Returns the generated appBottomNav template.
  static String appBottomNav() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../indicators/app_badge.dart';
import '../app_variants.dart';
import '../../../config/theme/app_shadows.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';

/// A single destination for [AppBottomNav] — and for the rail and the drawer,
/// which read the same list so an app describes its navigation once.
class AppNavDestination {
  const AppNavDestination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.badgeCount,
    this.showBadgeDot = false,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;

  /// The number on this destination's icon — unseen messages, items in a cart.
  final int? badgeCount;

  /// A plain presence dot instead of a number, for "something is new" with
  /// nothing to count.
  final bool showBadgeDot;

  /// Whether [badged] draws anything, by the same rule [AppBadge] follows.
  bool get hasBadge => badgeCount == null ? showBadgeDot : badgeCount! > 0;

  /// [icon] wearing this destination's badge, or bare when it has none.
  Widget badged(Widget icon) =>
      AppBadge(count: badgeCount, showDot: showBadgeDot, child: icon);
}

/// How [AppBottomNav] marks the selected destination.
enum AppBottomNavStyle { material, classic, pill, dot, tonal }

/// Where [AppBottomNav] writes its labels, on top of what the
/// [AppBottomNavStyle] says by itself.
enum AppBottomNavLabels { auto, below, none }

/// A corner [AppBottomNav] cuts something with — the floating card it rides in
/// ([AppBottomNav.floatingShape]) and the fill behind the selected destination
/// ([AppBottomNav.pillShape]) are each asked this separately.
enum AppBottomNavShape { full, rounded, square }

/// How wide the card a floating [AppBottomNav] rides in is.
enum AppBottomNavWidth { fill, hug }

/// The app's bottom navigation.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.index,
    required this.destinations,
    required this.onDestinationSelected,
    this.style = AppBottomNavStyle.material,
    this.labels = AppBottomNavLabels.auto,
    this.floating = false,
    this.floatingShape = AppBottomNavShape.full,
    this.floatingBorderRadius,
    this.floatingWidth = AppBottomNavWidth.fill,
    this.floatingMaxWidth,
    this.borderColor,
    this.pillShape,
    this.pillBorderRadius,
    this.labelsCollapsed = false,
    this.variant,
  });

  final int index;
  final List<AppNavDestination> destinations;
  final ValueChanged<int> onDestinationSelected;

  final AppBottomNavStyle style;

  /// Where the destination names are written.
  final AppBottomNavLabels labels;

  /// Detaches the bar from the bottom edge: a card with a margin around it and
  /// a shadow under it.
  final bool floating;

  /// The corner that card is cut with.
  final AppBottomNavShape floatingShape;

  /// A corner of the project's own, overriding [floatingShape].
  final BorderRadius? floatingBorderRadius;

  /// Whether that card spans the width or shrinks to its destinations.
  final AppBottomNavWidth floatingWidth;

  /// A ceiling on that card's width, in logical pixels, whichever
  /// [floatingWidth] it wears.
  final double? floatingMaxWidth;

  /// The bar's hairline border: around the whole card when [floating], along
  /// the top edge when docked.
  final Color? borderColor;

  /// The corner of the fill behind the selected destination: the pill an
  /// [AppBottomNavStyle.pill] draws, and the indicator Material's own bar
  /// slides behind its selection.
  final AppBottomNavShape? pillShape;

  /// A corner of the project's own for that fill, overriding [pillShape].
  final BorderRadius? pillBorderRadius;

  /// Folds the written labels away, animated, and lowers the bar to the height
  /// of its icons.
  final bool labelsCollapsed;

  /// Null uses the primary color.
  final AppVariant? variant;

  static const double _height = 64;

  static const double _collapsedHeight = 56;

  static const double _indicatorWidth = 64;

  static BorderRadius _radiusOf(AppBottomNavShape shape) => switch (shape) {
    AppBottomNavShape.full => AppDesign.borderRadiusFull,
    AppBottomNavShape.rounded => AppDesign.borderRadius16,
    AppBottomNavShape.square => BorderRadius.zero,
  };

  BorderRadius get _radius => floatingBorderRadius ?? _radiusOf(floatingShape);

  BorderRadius? get _pillRadius {
    final shape = pillShape;
    return pillBorderRadius ?? (shape == null ? null : _radiusOf(shape));
  }

  bool get _opens =>
      style == AppBottomNavStyle.pill && labels == AppBottomNavLabels.auto;

  bool get _writesLabels => switch (labels) {
    AppBottomNavLabels.none => false,
    AppBottomNavLabels.below => true,
    AppBottomNavLabels.auto => style != AppBottomNavStyle.dot,
  };

  bool get _collapsed => labelsCollapsed && _writesLabels;

  bool get _hug => floating && floatingWidth == AppBottomNavWidth.hug;

  void _select(int itemIndex) {
    HapticFeedback.selectionClick();
    onDestinationSelected(itemIndex);
  }

  @override
  Widget build(BuildContext context) {
    assert(
      destinations.length >= 2,
      'AppBottomNav: needs at least two destinations — a bar with one of them '
      'is not navigation.',
    );
    assert(
      index >= 0 && index < destinations.length,
      'AppBottomNav: index $index is outside the ${destinations.length} '
      'destinations it was given.',
    );

    final bar = style == AppBottomNavStyle.material
        ? _material(context)
        : _drawn(context);

    return floating ? _floated(context, bar) : bar;
  }

  Widget _material(BuildContext context) {
    final accent = AppAccent.of(context, variant);
    final pillRadius = _pillRadius;

    final bar = NavigationBar(
      selectedIndex: index,
      height: _collapsed ? _height : null,
      backgroundColor: floating ? Colors.transparent : null,
      elevation: floating ? 0 : null,
      indicatorColor: AppAccent.orNull(
        context,
        variant,
      )?.withValues(alpha: AppDesign.tonalOpacity),
      indicatorShape: pillRadius == null
          ? null
          : RoundedRectangleBorder(borderRadius: pillRadius),
      labelBehavior: _collapsed
          ? NavigationDestinationLabelBehavior.alwaysHide
          : switch (labels) {
              AppBottomNavLabels.auto => null,
              AppBottomNavLabels.below =>
                NavigationDestinationLabelBehavior.alwaysShow,
              AppBottomNavLabels.none =>
                NavigationDestinationLabelBehavior.alwaysHide,
            },
      onDestinationSelected: _select,
      destinations: [
        for (final destination in destinations)
          NavigationDestination(
            icon: destination.badged(Icon(destination.icon)),
            selectedIcon: destination.badged(
              Icon(destination.selectedIcon, color: accent),
            ),
            label: destination.label,
          ),
      ],
    );

    // NavigationBar answers an IntrinsicWidth with zero (a custom delegate), so the width is worked out here.
    final sized = _hug
        ? SizedBox(width: _materialWidth(context), child: bar)
        : bar;

    final border = borderColor;
    if (floating || border == null) return sized;

    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: border)),
      ),
      child: sized,
    );
  }

  double _materialWidth(BuildContext context) {
    var widest = _indicatorWidth;

    if (labels != AppBottomNavLabels.none && !_collapsed) {
      final labelStyle =
          NavigationBarTheme.of(context).labelTextStyle
              ?.resolve(const {WidgetState.selected}) ??
          context.textTheme.labelMedium;
      final textDirection = Directionality.of(context);
      final textScaler = MediaQuery.textScalerOf(context);

      for (final destination in destinations) {
        final painter = TextPainter(
          text: TextSpan(text: destination.label, style: labelStyle),
          textDirection: textDirection,
          textScaler: textScaler,
          maxLines: 1,
        )..layout();
        if (painter.width > widest) widest = painter.width;
        painter.dispose();
      }
    }

    return destinations.length * (widest + AppDesign.space32);
  }

  Widget _drawn(BuildContext context) {
    final row = AnimatedContainer(
      duration: _durationOf(context),
      curve: Curves.easeOut,
      height: _collapsed ? _collapsedHeight : _height,
      child: Row(
        mainAxisSize: _hug ? MainAxisSize.min : MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        spacing: _hug ? AppDesign.space4 : 0.0,
        children: [
          for (var i = 0; i < destinations.length; i++)
            if (!_hug && !_opens)
              Expanded(child: _item(i))
            // Flexible lets a label ellipsize on a narrow screen instead of overflowing the row.
            else if (_hug || (_opens && i == index))
              Flexible(child: _item(i))
            else
              _item(i),
        ],
      ),
    );

    if (floating) return row;

    return Material(
      color: context.colorScheme.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: borderColor ?? context.colorScheme.outlineVariant,
            ),
          ),
        ),
        child: SafeArea(top: false, child: row),
      ),
    );
  }

  Widget _item(int itemIndex) => _AppNavItem(
    destination: destinations[itemIndex],
    isSelected: itemIndex == index,
    style: style,
    labels: labels,
    pillRadius:
        _pillRadius ??
        (_opens || style == AppBottomNavStyle.tonal
            ? AppDesign.borderRadiusFull
            : AppDesign.borderRadius16),
    hugsContent: _hug,
    isCollapsed: _collapsed,
    variant: variant,
    onTap: () => _select(itemIndex),
  );

  static Duration _durationOf(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : AppDesign.duration200;

  Widget _floated(BuildContext context, Widget bar) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final gapBelow = bottomInset > 0 ? AppDesign.space8 : AppDesign.space16;
    return Stack(
      children: [
        Positioned.fill(child: _fadeBehindCard(context)),
        Padding(
          padding: EdgeInsets.only(
            left: AppDesign.space16,
            right: AppDesign.space16,
            top: AppDesign.space8,
            bottom: bottomInset + gapBelow,
          ),
          child: _sizedCard(context, _floatingCard(context, bar)),
        ),
      ],
    );
  }

  Widget _fadeBehindCard(BuildContext context) {
    final surface = context.colorScheme.surface;
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              surface.withValues(alpha: 0),
              surface.withValues(alpha: 0.85),
            ],
          ),
        ),
      ),
    );
  }

  double get _cornerClearance => switch (_radius.topLeft.x) {
    >= AppDesign.radius24 => AppDesign.space8,
    > 0 => AppDesign.space4,
    _ => 0,
  };

  Widget _floatingCard(BuildContext context, Widget bar) {
    final border = borderColor;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: _radius,
        boxShadow: context.shadows.card,
      ),
      child: Material(
        color: context.colorScheme.surfaceContainer,
        clipBehavior: Clip.antiAlias,
        // Material asserts against both a borderRadius and a shape.
        shape: RoundedRectangleBorder(
          borderRadius: _radius,
          side: border == null ? BorderSide.none : BorderSide(color: border),
        ),
        // NavigationBar wraps itself in a SafeArea, which here would pad the inside of the card.
        child: MediaQuery.removePadding(
          context: context,
          removeBottom: true,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: _cornerClearance),
            child: bar,
          ),
        ),
      ),
    );
  }

  Widget _sizedCard(BuildContext context, Widget card) {
    final maxWidth = floatingMaxWidth;
    if (!_hug && maxWidth == null) return card;

    final resizingCard = _hug
        ? AnimatedSize(
            duration: _durationOf(context),
            curve: Curves.easeOut,
            child: card,
          )
        : card;
    // Without `heightFactor` an Align in the bottom bar's loose slot takes the whole screen.
    return Align(
      heightFactor: 1,
      child: maxWidth == null
          ? resizingCard
          : ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: resizingCard,
            ),
    );
  }
}

class _AppNavItem extends StatelessWidget {
  const _AppNavItem({
    required this.destination,
    required this.isSelected,
    required this.style,
    required this.labels,
    required this.pillRadius,
    required this.hugsContent,
    required this.isCollapsed,
    required this.variant,
    required this.onTap,
  });

  final AppNavDestination destination;
  final bool isSelected;
  final AppBottomNavStyle style;
  final AppBottomNavLabels labels;

  /// The corner of the fill behind a selected [AppBottomNavStyle.pill].
  final BorderRadius pillRadius;

  /// Whether the bar is sized by its items, so this one is as wide as its
  /// content rather than its share of the screen.
  final bool hugsContent;

  /// Whether the bar has folded its labels away.
  final bool isCollapsed;

  final AppVariant? variant;
  final VoidCallback onTap;

  static const double _dotSize = 6;

  static const double _badgeOverhang = 4;

  bool get _hasLabel => switch (labels) {
    AppBottomNavLabels.none => false,
    AppBottomNavLabels.below => true,
    AppBottomNavLabels.auto => switch (style) {
      AppBottomNavStyle.material ||
      AppBottomNavStyle.classic ||
      AppBottomNavStyle.tonal => true,
      AppBottomNavStyle.pill => isSelected,
      AppBottomNavStyle.dot => false,
    },
  };

  bool get _showsLabel => _hasLabel && !isCollapsed;

  bool get _opensWhenSelected =>
      style == AppBottomNavStyle.pill && labels == AppBottomNavLabels.auto;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        selected: isSelected,
        label: destination.label,
        value: (destination.badgeCount ?? 0) > 0
            ? '${destination.badgeCount}'
            : null,
        child: _tooltipped(
          child: InkWell(
            onTap: onTap,
            borderRadius: _hasFill ? pillRadius : AppDesign.borderRadiusFull,
            child: _touchTarget(context),
          ),
        ),
      ),
    );
  }

  bool get _hasFill =>
      style == AppBottomNavStyle.pill || style == AppBottomNavStyle.tonal;

  Widget _touchTarget(BuildContext context) {
    final gutter = hugsContent && _showsLabel && !_hasFill
        ? AppDesign.space8
        : 0.0;
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: AppDesign.touchTarget,
        minHeight: AppDesign.touchTarget,
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: AnimatedPadding(
          duration: AppBottomNav._durationOf(context),
          curve: Curves.easeOut,
          padding: EdgeInsets.symmetric(horizontal: gutter),
          child: ExcludeSemantics(child: _content(context)),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) => switch (style) {
    AppBottomNavStyle.classic || AppBottomNavStyle.material => Column(
      mainAxisSize: MainAxisSize.min,
      children: _iconAndLabel(context),
    ),
    AppBottomNavStyle.dot => _dotted(context),
    AppBottomNavStyle.pill =>
      _opensWhenSelected ? _openingPill(context) : _labelledPill(context),
    AppBottomNavStyle.tonal => _tonalPill(context),
  };

  Color _foreground(BuildContext context) {
    if (!isSelected) return context.colorScheme.onSurfaceVariant;
    return style == AppBottomNavStyle.pill
        ? AppAccent.onOf(context, variant)
        : AppAccent.of(context, variant);
  }

  Widget _icon(BuildContext context) => destination.badged(
    Icon(
      isSelected ? destination.selectedIcon : destination.icon,
      size: AppDesign.iconMedium,
      color: _foreground(context),
    ),
  );

  Widget _label(BuildContext context) => Text(
    destination.label,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: context.textTheme.labelMedium?.copyWith(
      color: _foreground(context),
      fontWeight: isSelected ? FontWeight.bold : null,
    ),
  );

  List<Widget> _iconAndLabel(BuildContext context) => [
    _icon(context),
    if (_hasLabel)
      _AppNavFold(
        folded: isCollapsed,
        duration: AppBottomNav._durationOf(context),
        child: Padding(
          padding: const EdgeInsets.only(top: AppDesign.space4),
          child: _label(context),
        ),
      ),
  ];

  Widget _dotted(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      ..._iconAndLabel(context),
      SizedBox(height: _showsLabel ? AppDesign.space4 : AppDesign.space8),
      SizedBox(
        width: _dotSize,
        height: _dotSize,
        child: AnimatedOpacity(
          duration: AppBottomNav._durationOf(context),
          opacity: isSelected ? 1 : 0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppAccent.of(context, variant),
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    ],
  );

  Widget _openingPill(BuildContext context) {
    // AnimatedSize clips to its own box, which would cut the badge's overhang.
    final overhang = destination.hasBadge ? _badgeOverhang : 0.0;
    final horizontal = isSelected ? AppDesign.space16 : AppDesign.space12;
    return _fill(
      context,
      color: AppAccent.of(context, variant),
      padding: EdgeInsetsDirectional.fromSTEB(
        horizontal,
        AppDesign.space8 - overhang,
        horizontal - overhang,
        AppDesign.space8,
      ),
      child: AnimatedSize(
        duration: AppBottomNav._durationOf(context),
        curve: Curves.easeOut,
        child: Padding(
          padding: EdgeInsetsDirectional.only(top: overhang, end: overhang),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _icon(context),
              if (isSelected && !isCollapsed) ...[
                const SizedBox(width: AppDesign.space8),
                Flexible(child: _label(context)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _labelledPill(BuildContext context) => _fill(
    context,
    color: AppAccent.of(context, variant),
    padding: EdgeInsets.symmetric(
      horizontal: AppDesign.space12,
      vertical: _showsLabel ? AppDesign.space4 : AppDesign.space8,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: _iconAndLabel(context),
    ),
  );

  Widget _tonalPill(BuildContext context) => _fill(
    context,
    color: context.colorScheme.surfaceContainerHighest,
    padding: EdgeInsets.symmetric(
      horizontal: AppDesign.space16,
      vertical: _showsLabel ? AppDesign.space4 : AppDesign.space8,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: _iconAndLabel(context),
    ),
  );

  Widget _fill(
    BuildContext context, {
    required Color color,
    required EdgeInsetsGeometry padding,
    required Widget child,
  }) => AnimatedContainer(
    duration: AppBottomNav._durationOf(context),
    curve: Curves.easeOut,
    padding: padding,
    decoration: BoxDecoration(
      color: isSelected ? color : Colors.transparent,
      borderRadius: pillRadius,
    ),
    child: child,
  );

  Widget _tooltipped({required Widget child}) {
    if (_showsLabel) return child;
    return Tooltip(message: destination.label, child: child);
  }
}

class _AppNavFold extends StatelessWidget {
  const _AppNavFold({
    required this.folded,
    required this.duration,
    required this.child,
  });

  final bool folded;
  final Duration duration;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: AnimatedAlign(
        duration: duration,
        curve: Curves.easeOut,
        alignment: Alignment.topCenter,
        heightFactor: folded ? 0 : 1,
        widthFactor: folded ? 0 : 1,
        child: AnimatedOpacity(
          duration: duration,
          opacity: folded ? 0 : 1,
          child: child,
        ),
      ),
    );
  }
}
''';

  /// Returns the generated appTabs template.
  static String appTabs() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../app_variants.dart';
import '../../../core/utils/extensions.dart';

/// One tab in an [AppTabBar].
class AppTab {
  const AppTab({required this.label, this.icon});

  final String label;
  final IconData? icon;
}

/// How the current tab is marked.
enum AppTabsStyle { underline, pill }

/// A [TabBar] wearing the kit's vocabulary.
class AppTabBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTabBar({
    super.key,
    required this.tabs,
    this.controller,
    this.onTap,
    this.style = AppTabsStyle.underline,
    this.shape = AppShape.pill,
    this.isScrollable = false,
    this.variant,
  });

  final List<AppTab> tabs;

  /// Null falls back to the [DefaultTabController] above this widget.
  final TabController? controller;

  /// Fires on a tap, not on a swipe between views — listen to the controller if
  /// you need both.
  final ValueChanged<int>? onTap;

  final AppTabsStyle style;

  /// Corners of the [AppTabsStyle.pill] indicator.
  final AppShape shape;

  /// Lets the row scroll instead of dividing the width evenly.
  final bool isScrollable;

  /// Null uses the primary color.
  final AppVariant? variant;

  List<Widget> get _tabWidgets => [
    for (final tab in tabs)
      Tab(text: tab.label, icon: tab.icon == null ? null : Icon(tab.icon)),
  ];

  /// Measured by asking a bare [TabBar] holding the same tabs, so a row with
  /// icons gets the taller bar Material specifies — and keeps getting the right
  /// answer if those metrics ever change.
  @override
  Size get preferredSize => TabBar(tabs: _tabWidgets).preferredSize;

  @override
  Widget build(BuildContext context) {
    final accent = AppAccent.orNull(context, variant);
    // An indicator painted null is not drawn, and `tabBarTheme` cannot describe the pill.
    final pillFill = AppAccent.of(context, variant);
    final onPill = AppAccent.onOf(context, variant);
    final pill = style == AppTabsStyle.pill;
    final radius = shape.radius();

    return TabBar(
      controller: controller,
      isScrollable: isScrollable,
      tabs: _tabWidgets,
      onTap: onTap == null
          ? null
          : (index) {
              HapticFeedback.selectionClick();
              onTap!(index);
            },
      indicatorSize: pill ? TabBarIndicatorSize.tab : TabBarIndicatorSize.label,
      indicator: pill
          ? BoxDecoration(color: pillFill, borderRadius: radius)
          : null,
      indicatorColor: pill ? null : accent,
      // Ignored once `indicator` is set, but TabBar asserts it is positive.
      indicatorWeight: 3,
      labelColor: pill ? onPill : accent,
      unselectedLabelColor: accent == null
          ? null
          : context.colorScheme.onSurfaceVariant,
      labelStyle: context.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.bold,
      ),
      unselectedLabelStyle: context.textTheme.titleSmall,
      dividerColor: pill ? Colors.transparent : null,
      splashBorderRadius: radius,
    );
  }
}

/// An [AppTabBar] with its views under it, owning the [TabController] — the
/// [StatefulWidget], ticker and `dispose` you would otherwise write.
class AppTabs extends StatefulWidget {
  const AppTabs({
    super.key,
    required this.tabs,
    required this.children,
    this.initialIndex = 0,
    this.onChanged,
    this.style = AppTabsStyle.underline,
    this.shape = AppShape.pill,
    this.isScrollable = false,
    this.variant,
    this.padding,
  });

  final List<AppTab> tabs;

  /// One view per tab — a different count is a bug, not a layout to guess at.
  final List<Widget> children;

  final int initialIndex;

  /// Fires for a tap *and* for a swipe, once the move has settled.
  final ValueChanged<int>? onChanged;

  final AppTabsStyle style;

  /// Corners of the [AppTabsStyle.pill] indicator.
  final AppShape shape;
  final bool isScrollable;

  /// Null uses the primary color.
  final AppVariant? variant;

  /// Inset around the bar.
  final EdgeInsetsGeometry? padding;

  @override
  State<AppTabs> createState() => _AppTabsState();
}

class _AppTabsState extends State<AppTabs> with TickerProviderStateMixin {
  late TabController _controller;

  late int _reportedIndex;

  @override
  void initState() {
    super.initState();
    assert(widget.tabs.isNotEmpty, 'AppTabs: needs at least one tab.');
    _reportedIndex = widget.initialIndex;
    _controller = _createController();
  }

  @override
  void didUpdateWidget(AppTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A TabController's length is fixed: a new tab count needs a new one, or the bar asserts.
    if (widget.tabs.length != oldWidget.tabs.length) {
      final previous = _controller;
      _controller = _createController(
        index: previous.index.clamp(0, widget.tabs.length - 1),
      );
      previous
        ..removeListener(_onControllerChanged)
        ..dispose();
    }
  }

  TabController _createController({int? index}) {
    return TabController(
      length: widget.tabs.length,
      initialIndex:
          index ?? widget.initialIndex.clamp(0, widget.tabs.length - 1),
      vsync: this,
    )..addListener(_onControllerChanged);
  }

  void _onControllerChanged() {
    if (_controller.indexIsChanging) return;
    if (_controller.index == _reportedIndex) return;
    _reportedIndex = _controller.index;
    widget.onChanged?.call(_controller.index);
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onControllerChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    assert(
      widget.tabs.length == widget.children.length,
      'AppTabs: ${widget.tabs.length} tabs but ${widget.children.length} '
      'children — every tab needs exactly one view.',
    );

    final bar = AppTabBar(
      tabs: widget.tabs,
      controller: _controller,
      style: widget.style,
      shape: widget.shape,
      isScrollable: widget.isScrollable,
      variant: widget.variant,
    );

    return Column(
      children: [
        widget.padding == null
            ? bar
            : Padding(padding: widget.padding!, child: bar),
        Expanded(
          child: TabBarView(controller: _controller, children: widget.children),
        ),
      ],
    );
  }
}
''';

  /// Returns the generated appDrawer template.
  static String appDrawer() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_bottom_nav.dart';
import '../app_variants.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';

/// The side menu, reading the same [AppNavDestination] list as [AppBottomNav]
/// so a phone and a tablet describe their navigation once.
class AppDrawer extends StatelessWidget {
  const AppDrawer({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.header,
    this.footer,
    this.variant,
    this.shape = AppShape.pill,
  });

  final List<AppNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  /// Shown above the destinations — an [AppDrawerHeader], a logo, an account
  /// row.
  final Widget? header;

  /// Shown under the destinations — a sign-out row, a version string.
  final Widget? footer;

  /// Null uses the primary color.
  final AppVariant? variant;

  /// Corners of the fill behind the selected destination.
  final AppShape shape;

  void _dismiss(BuildContext context) {
    final scaffold = Scaffold.maybeOf(context);
    if (scaffold == null) return;
    if (scaffold.isDrawerOpen) {
      scaffold.closeDrawer();
    } else if (scaffold.isEndDrawerOpen) {
      scaffold.closeEndDrawer();
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppAccent.of(context, variant);
    final colorScheme = context.colorScheme;

    // Material writes the picked label in onSecondaryContainer, which falls back to the surface color.
    return NavigationDrawerTheme(
      data: NavigationDrawerTheme.of(context).copyWith(
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => context.textTheme.labelLarge?.copyWith(
            color: states.contains(WidgetState.selected)
                ? colorScheme.onSurface
                : colorScheme.onSurfaceVariant,
          ),
        ),
      ),
      child: NavigationDrawer(
        selectedIndex: selectedIndex,
        backgroundColor: context.colorScheme.surface,
        indicatorColor: accent.withValues(alpha: AppDesign.tonalOpacity),
        indicatorShape: RoundedRectangleBorder(borderRadius: shape.radius()),
        onDestinationSelected: (index) {
          HapticFeedback.selectionClick();
          _dismiss(context);
          onDestinationSelected(index);
        },
        children: [
          // Not a null-aware element: this must compile on an older Dart.
          header ?? const SizedBox.shrink(),
          for (final destination in destinations)
            NavigationDrawerDestination(
              icon: destination.badged(Icon(destination.icon)),
              selectedIcon: destination.badged(
                Icon(destination.selectedIcon, color: accent),
              ),
              label: Text(destination.label),
            ),
          if (footer != null) ...[
            const Padding(
              padding: AppDesign.paddingV8,
              child: Divider(height: 1),
            ),
            footer!,
          ],
        ],
      ),
    );
  }
}

/// A title-and-subtitle block for the top of an [AppDrawer].
class AppDrawerHeader extends StatelessWidget {
  const AppDrawerHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return Padding(
      // NavigationDrawer does not inset its children.
      padding: EdgeInsets.only(
        top: MediaQuery.paddingOf(context).top + AppDesign.space16,
        left: AppDesign.space24,
        right: AppDesign.space16,
        bottom: AppDesign.space16,
      ),
      child: Row(
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: AppDesign.space12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: context.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: context.textTheme.bodySmall?.copyWith(
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
''';

  /// Returns the generated appNavRail template.
  static String appNavRail() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_bottom_nav.dart';
import '../app_variants.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';

/// The vertical navigation a wide screen shows instead of a bottom bar, reading
/// the same [AppNavDestination] list as [AppBottomNav].
class AppNavRail extends StatelessWidget {
  const AppNavRail({
    super.key,
    required this.destinations,
    required this.index,
    required this.onDestinationSelected,
    this.extended = false,
    this.leading,
    this.trailing,
    this.variant,
    this.shape = AppShape.pill,
  });

  final List<AppNavDestination> destinations;
  final int index;
  final ValueChanged<int> onDestinationSelected;

  /// Shows the labels beside the icons rather than under them — for a window
  /// wide enough that a narrow rail would be wasting the space.
  final bool extended;

  /// Above the destinations: a logo, or the [FloatingActionButton] a rail is
  /// expected to host.
  final Widget? leading;

  /// Below the destinations, pushed to the bottom of the rail.
  final Widget? trailing;

  /// Null uses the primary color.
  final AppVariant? variant;

  /// Corners of the fill behind the selected destination.
  final AppShape shape;

  @override
  Widget build(BuildContext context) {
    final accent = AppAccent.of(context, variant);

    return NavigationRail(
      selectedIndex: index,
      extended: extended,
      backgroundColor: context.colorScheme.surface,
      indicatorColor: accent.withValues(alpha: AppDesign.tonalOpacity),
      indicatorShape: RoundedRectangleBorder(borderRadius: shape.radius()),
      // NavigationRail asserts against labels on an extended rail.
      labelType: extended ? null : NavigationRailLabelType.all,
      leading: leading,
      trailing: trailing == null
          ? null
          : Expanded(
              child: Align(alignment: Alignment.bottomCenter, child: trailing),
            ),
      onDestinationSelected: (destinationIndex) {
        HapticFeedback.selectionClick();
        onDestinationSelected(destinationIndex);
      },
      destinations: [
        for (final destination in destinations)
          NavigationRailDestination(
            icon: destination.badged(Icon(destination.icon)),
            selectedIcon: destination.badged(
              Icon(destination.selectedIcon, color: accent),
            ),
            label: Text(destination.label),
          ),
      ],
    );
  }
}

/// A [Scaffold] that navigates the way the window is shaped: an [AppNavRail]
/// beside the content on a tablet, an [AppBottomNav] under it on a phone.
class AppAdaptiveNav extends StatefulWidget {
  const AppAdaptiveNav({
    super.key,
    required this.destinations,
    required this.index,
    required this.onDestinationSelected,
    required this.body,
    this.appBar,
    this.floatingActionButton,
    this.drawer,
    this.extendedRail = false,
    this.railShape = AppShape.pill,
    this.bottomNavStyle = AppBottomNavStyle.material,
    this.bottomNavLabels = AppBottomNavLabels.auto,
    this.floatingBottomNav = false,
    this.bottomNavShape = AppBottomNavShape.full,
    this.bottomNavBorderRadius,
    this.bottomNavWidth = AppBottomNavWidth.fill,
    this.bottomNavMaxWidth,
    this.bottomNavBorderColor,
    this.bottomNavPillShape,
    this.bottomNavPillBorderRadius,
    this.collapseBottomNavLabelsOnScroll = false,
    this.variant,
  });

  final List<AppNavDestination> destinations;
  final int index;
  final ValueChanged<int> onDestinationSelected;

  /// The screen itself — on a phone the whole body, on a tablet everything
  /// right of the rail.
  final Widget body;

  final PreferredSizeWidget? appBar;
  final Widget? floatingActionButton;
  final Widget? drawer;

  /// Whether the rail shows its labels beside the icons.
  final bool extendedRail;

  /// Corners of the fill behind the rail's selected destination.
  final AppShape railShape;

  /// How the bar marks the selected destination.
  final AppBottomNavStyle bottomNavStyle;

  /// Where the bar writes its destination names.
  final AppBottomNavLabels bottomNavLabels;

  /// Whether the bar floats above the content instead of sitting on the bottom
  /// edge.
  final bool floatingBottomNav;

  /// The corner that floating card is cut with.
  final AppBottomNavShape bottomNavShape;

  /// A corner of the project's own, overriding [bottomNavShape].
  final BorderRadius? bottomNavBorderRadius;

  /// Whether that floating card spans the width or shrinks to its destinations
  /// — [AppBottomNavWidth.hug] is what keeps a two-tab bar from being mostly
  /// empty card.
  final AppBottomNavWidth bottomNavWidth;

  /// A ceiling on that card's width.
  final double? bottomNavMaxWidth;

  /// The bar's hairline border: around the card when [floatingBottomNav], along
  /// its top edge when docked.
  final Color? bottomNavBorderColor;

  /// The corner of the fill behind the bar's selected destination.
  final AppBottomNavShape? bottomNavPillShape;

  /// A corner of the project's own, overriding [bottomNavPillShape].
  final BorderRadius? bottomNavPillBorderRadius;

  /// Folds the bar's labels away while the body is scrolled down and brings
  /// them back the moment it is scrolled up, at the top, or on a new tab — see
  /// [AppBottomNav.labelsCollapsed].
  final bool collapseBottomNavLabelsOnScroll;

  /// Null uses the primary color.
  final AppVariant? variant;

  @override
  State<AppAdaptiveNav> createState() => _AppAdaptiveNavState();
}

class _AppAdaptiveNavState extends State<AppAdaptiveNav> {
  bool _collapsed = false;

  @override
  void didUpdateWidget(AppAdaptiveNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index) _collapsed = false;
  }

  bool _onScroll(ScrollUpdateNotification notification) {
    final metrics = notification.metrics;
    final delta = notification.scrollDelta ?? 0;
    // A bounce past either end scrolls back on its own; it is not the user changing direction.
    if (metrics.axis != Axis.vertical || metrics.outOfRange || delta == 0) {
      return false;
    }

    final collapsed = delta > 0 && metrics.pixels > metrics.minScrollExtent;
    if (collapsed != _collapsed) setState(() => _collapsed = collapsed);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final destinations = widget.destinations;
    final index = widget.index;
    final onDestinationSelected = widget.onDestinationSelected;
    final variant = widget.variant;
    final floatingBottomNav = widget.floatingBottomNav;

    final wide = context.isTablet;

    final body = !wide && widget.collapseBottomNavLabelsOnScroll
        ? NotificationListener<ScrollUpdateNotification>(
            onNotification: _onScroll,
            child: widget.body,
          )
        : widget.body;

    return Scaffold(
      appBar: widget.appBar,
      drawer: widget.drawer,
      floatingActionButton: widget.floatingActionButton,
      extendBody: !wide && floatingBottomNav,
      body: wide
          ? Row(
              children: [
                AppNavRail(
                  destinations: destinations,
                  index: index,
                  onDestinationSelected: onDestinationSelected,
                  extended: widget.extendedRail,
                  shape: widget.railShape,
                  variant: variant,
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ],
            )
          : body,
      bottomNavigationBar: wide
          ? null
          : AppBottomNav(
              index: index,
              destinations: destinations,
              onDestinationSelected: onDestinationSelected,
              style: widget.bottomNavStyle,
              labels: widget.bottomNavLabels,
              floating: floatingBottomNav,
              floatingShape: widget.bottomNavShape,
              floatingBorderRadius: widget.bottomNavBorderRadius,
              floatingWidth: widget.bottomNavWidth,
              floatingMaxWidth: widget.bottomNavMaxWidth,
              borderColor: widget.bottomNavBorderColor,
              pillShape: widget.bottomNavPillShape,
              pillBorderRadius: widget.bottomNavPillBorderRadius,
              labelsCollapsed: _collapsed,
              variant: variant,
            ),
    );
  }
}
''';
}
