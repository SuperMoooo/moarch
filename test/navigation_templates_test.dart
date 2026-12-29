import 'package:moarch/src/templates/ui/content_templates.dart';
import 'package:moarch/src/templates/ui/navigation_templates.dart';
import 'package:moarch/src/templates/ui/shared_templates.dart';
import 'package:moarch/src/utils/widget_catalog.dart';
import 'package:test/test.dart';

void main() {
  group('appTabs', () {
    final output = NavigationTemplates.appTabs();

    test('the bar can sit in an app bar', () {
      expect(
        output,
        contains(
          'class AppTabBar extends StatelessWidget implements PreferredSizeWidget',
        ),
      );
      expect(
        output,
        contains(
          'Size get preferredSize => TabBar(tabs: _tabWidgets).preferredSize;',
        ),
      );
    });

    test('measures itself by asking a TabBar with the same tabs', () {
      // A row with icons is taller, and Flutter owns that number — building the
      // tab list once means the bar and its height cannot disagree.
      expect(output, contains('List<Widget> get _tabWidgets => ['));
    });

    test('offers a filled indicator as well as an underline', () {
      expect(output, contains('enum AppTabsStyle { underline, pill }'));
      expect(
        output,
        contains(
          'indicatorSize: pill ? TabBarIndicatorSize.tab : TabBarIndicatorSize.label,',
        ),
      );
      expect(
        output,
        contains('dividerColor: pill ? Colors.transparent : null,'),
      );
    });

    test('never hands TabBar a zero indicator weight', () {
      // It is ignored once `indicator` is set, but TabBar asserts on it anyway.
      expect(output, contains('indicatorWeight: 3,'));
    });

    test('AppTabs owns the controller, and replaces it when the count changes', () {
      expect(
        output,
        contains(
          'class _AppTabsState extends State<AppTabs> with TickerProviderStateMixin',
        ),
      );
      expect(
        output,
        contains('if (widget.tabs.length != oldWidget.tabs.length) {'),
      );
      expect(
        output,
        contains(
          'previous\n        ..removeListener(_onControllerChanged)\n        ..dispose();',
        ),
      );
    });

    test('reports a settled move once, from a tap or a swipe', () {
      expect(output, contains('if (_controller.indexIsChanging) return;'));
      expect(
        output,
        contains('if (_controller.index == _reportedIndex) return;'),
      );
    });

    test('a tab list and a view list have to match', () {
      expect(output, contains('widget.tabs.length == widget.children.length,'));
      expect(
        output,
        contains(
          "assert(widget.tabs.isNotEmpty, 'AppTabs: needs at least one tab.');",
        ),
      );
    });

    test('disposes what it made', () {
      expect(
        output,
        contains(
          'void dispose() {\n    _controller\n      ..removeListener(_onControllerChanged)\n      ..dispose();',
        ),
      );
    });
  });

  group('appBottomNav', () {
    final output = NavigationTemplates.appBottomNav();

    test('offers five looks, and floating as a separate question', () {
      expect(
        output,
        contains(
          'enum AppBottomNavStyle { material, classic, pill, dot, tonal }',
        ),
      );
      // Two knobs rather than one enum naming every combination — so every
      // style can float, including ones added later.
      expect(output, contains('final AppBottomNavStyle style;'));
      expect(output, contains('final bool floating;'));
      expect(
        output,
        contains('return floating ? _floated(context, bar) : bar;'),
      );
    });

    test('still answers with Material\'s own bar by default', () {
      // Projects generated before the styles existed keep the bar they had.
      expect(output, contains('this.style = AppBottomNavStyle.material,'));
      expect(output, contains('this.floating = false,'));
      expect(
        output,
        contains(
          'final bar = style == AppBottomNavStyle.material\n'
          '        ? _material(context)\n'
          '        : _drawn(context);',
        ),
      );
      expect(output, contains('final bar = NavigationBar('));
    });

    test('a floating bar leaves the surface and the shadow to its card', () {
      // Two edges inside one rounded corner is what painting both would give.
      // Null attached, so the surface is `navigationBarTheme`'s to paint.
      expect(
        output,
        contains('backgroundColor: floating ? Colors.transparent : null,'),
      );
      expect(output, contains('elevation: floating ? 0 : null,'));
      expect(output, contains('if (floating) return row;'));
    });

    test('the inset is spent once, by whichever layer owns the edge', () {
      // Attached, the bar insets itself; floating, the card clears the
      // inset by hand and NavigationBar's own SafeArea has to be taken
      // back off.
      expect(output, contains('child: SafeArea(top: false, child: row),'));
      expect(output, contains('MediaQuery.removePadding('));
      expect(output, contains('removeBottom: true,'));
      expect(output, contains('bottom: bottomInset + gapBelow,'));
    });

    test('a floating card clears the system bar, it does not sit on it', () {
      // A card placed at exactly the inset is flush against Android's
      // three-button bar, which is the regression this pins: the margin is
      // spent on top of whatever the system took, never instead of it.
      expect(
        output,
        contains(
          'final gapBelow = '
          'bottomInset > 0 ? AppDesign.space8 : AppDesign.space16;',
        ),
      );
      expect(output, contains('bottom: bottomInset + gapBelow,'));
    });

    test('only the pill that opens is sized by what is in it', () {
      // The other layouts divide the width; a pill that stretched to an even
      // share would not be a pill — but a stacked one hugs its content inside
      // that share, so it is only the opening pill the row has to size.
      expect(
        output,
        contains(
          'if (!_hug && !_opens)\n'
          '              Expanded(child: _item(i))',
        ),
      );
      expect(
        output,
        contains(
          '  bool get _opens =>\n'
          '      style == AppBottomNavStyle.pill && '
          'labels == AppBottomNavLabels.auto;',
        ),
      );
      expect(
        output,
        contains(
          'else if (_hug || (_opens && i == index))\n'
          '              Flexible(child: _item(i))',
        ),
      );
      expect(output, contains('widthFactor: 1,'));
    });

    test('the open pill draws its icon on the accent, not in it', () {
      expect(
        output,
        contains(
          'return style == AppBottomNavStyle.pill\n'
          '        ? AppAccent.onOf(context, variant)\n'
          '        : AppAccent.of(context, variant);',
        ),
      );
    });

    test('an icon-only destination is still named, and named once', () {
      // Two of the four styles never draw the label.
      expect(output, contains('label: destination.label,'));
      expect(
        output,
        contains('child: ExcludeSemantics(child: _content(context)),'),
      );
      expect(output, contains('return MergeSemantics('));
      expect(output, contains('Widget _tooltipped({required Widget child}) {'));
      // The tooltip and the layouts read one answer, so a label that is drawn
      // is never also spoken by a tooltip, whatever put it there.
      expect(output, contains('if (_showsLabel) return child;'));
    });

    test('where the labels go is asked apart from how selection is marked', () {
      expect(output, contains('enum AppBottomNavLabels { auto, below, none }'));
      expect(output, contains('final AppBottomNavLabels labels;'));
      // Projects generated before the knob existed keep the bar they had.
      expect(output, contains('this.labels = AppBottomNavLabels.auto,'));
      expect(
        output,
        contains(
          '  bool get _hasLabel => switch (labels) {\n'
          '    AppBottomNavLabels.none => false,\n'
          '    AppBottomNavLabels.below => true,',
        ),
      );
      // Written and showing are two questions once the labels can fold away.
      expect(
        output,
        contains('bool get _showsLabel => _hasLabel && !isCollapsed;'),
      );
      // Under `auto` each style still answers for itself.
      expect(output, contains('AppBottomNavStyle.pill => isSelected,'));
      expect(output, contains('AppBottomNavStyle.dot => false,'));
    });

    test('a stacked pill fills behind the label as well as the icon', () {
      // The label joins the column inside the fill, and the opening animation
      // goes with the layout it belonged to.
      expect(
        output,
        contains(
          '  List<Widget> _iconAndLabel(BuildContext context) => [\n'
          '    _icon(context),\n'
          '    if (_hasLabel)\n'
          '      _AppNavFold(',
        ),
      );
      expect(
        output,
        contains(
          '_opensWhenSelected ? _openingPill(context) : _labelledPill(context),',
        ),
      );
      final labelledPill = output.substring(
        output.indexOf('Widget _labelledPill('),
        output.indexOf('Widget _tonalPill('),
      );
      expect(labelledPill, contains('children: _iconAndLabel(context),'));
      // Stacked, the open pill's vertical air would push it past the bar.
      expect(
        labelledPill,
        contains(
          'vertical: _showsLabel ? AppDesign.space4 : AppDesign.space8,',
        ),
      );
    });

    test('material answers the same question with its own label behavior', () {
      expect(
        output,
        contains(
          '      labelBehavior: _collapsed\n'
          '          ? NavigationDestinationLabelBehavior.alwaysHide\n'
          '          : switch (labels) {\n'
          '              AppBottomNavLabels.auto => null,',
        ),
      );
      expect(
        output,
        contains('NavigationDestinationLabelBehavior.alwaysHide,'),
      );
    });

    test('the floating card and the pill each take a corner', () {
      expect(
        output,
        contains('enum AppBottomNavShape { full, rounded, square }'),
      );
      // One resolver, read twice — the card's corner and the fill's.
      expect(
        output,
        contains(
          '  static BorderRadius _radiusOf(AppBottomNavShape shape) => switch (shape) {\n'
          '    AppBottomNavShape.full => AppDesign.borderRadiusFull,\n'
          '    AppBottomNavShape.rounded => AppDesign.borderRadius16,\n'
          '    AppBottomNavShape.square => BorderRadius.zero,\n'
          '  };',
        ),
      );
      expect(output, contains('this.floatingShape = AppBottomNavShape.full,'));
      expect(output, contains('final BorderRadius? floatingBorderRadius;'));
      expect(output, contains('final BorderRadius? pillBorderRadius;'));
      expect(
        output,
        contains(
          '  BorderRadius get _radius => '
          'floatingBorderRadius ?? _radiusOf(floatingShape);',
        ),
      );
      // Both layers of the card are cut with it, or the fill would square off
      // inside a rounded clip.
      expect(output, contains('borderRadius: _radius,\n        boxShadow'));
      expect(output, contains('borderRadius: _radius,\n          side:'));
      expect(output, contains('borderRadius: pillRadius,'));
    });

    test('a project that named no pill corner keeps every style\'s own', () {
      // Null rather than a default value, so Material's indicator is left to
      // NavigationBarTheme and the drawn pill stays a stadium.
      expect(output, contains('final AppBottomNavShape? pillShape;'));
      expect(
        output,
        contains(
          '      indicatorShape: pillRadius == null\n'
          '          ? null\n'
          '          : RoundedRectangleBorder(borderRadius: pillRadius),',
        ),
      );
      // Stacked over a label the pill is taller than it is wide, and a stadium
      // there is a lozenge — so the two layouts fall back differently.
      expect(
        output,
        contains(
          '    pillRadius:\n'
          '        _pillRadius ??\n'
          '        (_opens || style == AppBottomNavStyle.tonal\n'
          '            ? AppDesign.borderRadiusFull\n'
          '            : AppDesign.borderRadius16),',
        ),
      );
    });

    test('a floating bar can be sized by its destinations, not the screen', () {
      // A separate question from every other one: each style hugs, floating or
      // not is what decides whether it may.
      expect(output, contains('enum AppBottomNavWidth { fill, hug }'));
      expect(output, contains('this.floatingWidth = AppBottomNavWidth.fill,'));
      expect(output, contains('final AppBottomNavWidth floatingWidth;'));
      expect(
        output,
        contains(
          '  bool get _hug => '
          'floating && floatingWidth == AppBottomNavWidth.hug;',
        ),
      );
      // Dividing the width is exactly what a bar sized by its content must not
      // do — Expanded there asks a row with no width to spare for a share of it.
      expect(
        output,
        contains(
          '        mainAxisSize: _hug ? MainAxisSize.min : MainAxisSize.max,',
        ),
      );
      expect(
        output,
        contains(
          '            if (!_hug && !_opens)\n'
          '              Expanded(child: _item(i))',
        ),
      );
      // spaceEvenly is what separated the items, and a min-size row has no
      // space to spread.
      expect(output, contains('spacing: _hug ? AppDesign.space4 : 0.0,'));
      // The open pill stays flexible either way, so a long label ellipsizes
      // instead of pushing the card past the screen.
      expect(
        output,
        contains(
          '            else if (_hug || (_opens && i == index))\n'
          '              Flexible(child: _item(i))',
        ),
      );
    });

    test('a hugging tab keeps its label off its neighbour\'s', () {
      // The row's own spacing is a hairline between touch targets; two written
      // labels need more than that to read as two words.
      expect(output, contains('    hugsContent: _hug,'));
      expect(output, contains('  final bool hugsContent;'));
      // The pill already pads its label inside the fill.
      expect(
        output,
        contains(
          '    final gutter = hugsContent && _showsLabel && !_hasFill\n'
          '        ? AppDesign.space8\n'
          '        : 0.0;',
        ),
      );
      expect(
        output,
        contains(
          '          padding: EdgeInsets.symmetric(horizontal: gutter),',
        ),
      );
    });

    test('Material\'s own bar is given a width, since it reports none', () {
      // NavigationBar divides whatever width it is handed and answers an
      // IntrinsicWidth with zero, which is a hugging card with no bar in it.
      expect(output, isNot(contains('IntrinsicWidth(')));
      expect(
        output,
        contains(
          '    final sized = _hug\n'
          '        ? SizedBox(width: _materialWidth(context), child: bar)\n'
          '        : bar;',
        ),
      );
      // Every destination gets the same share, so the widest sets it — and
      // never less than the indicator, which is all a bar without labels has.
      expect(output, contains('static const double _indicatorWidth = 64;'));
      expect(output, contains('var widest = _indicatorWidth;'));
      // Folded away, a label takes no width, so it sets none either.
      expect(
        output,
        contains('if (labels != AppBottomNavLabels.none && !_collapsed) {'),
      );
      expect(
        output,
        contains(
          '    return destinations.length * (widest + AppDesign.space32);',
        ),
      );
    });

    test('a narrower card is centered in the room it was given', () {
      expect(output, contains('final double? floatingMaxWidth;'));
      expect(
        output,
        contains(
          '          : ConstrainedBox(\n'
          '              constraints: BoxConstraints(maxWidth: maxWidth),\n'
          '              child: resizingCard,\n'
          '            ),',
        ),
      );
      // A full-width card has nothing to center, and wrapping it anyway would
      // be a widget in the tree doing nothing. heightFactor is load-bearing:
      // the bottom bar slot is laid out loose, so an Align without one answers
      // with the height of the whole scaffold.
      expect(output, contains('if (!_hug && maxWidth == null) return card;'));
      expect(output, contains('return Align(\n      heightFactor: 1,'));
    });

    test('the border is a color the project names, or the line it always had', () {
      expect(output, contains('final Color? borderColor;'));
      // Docked, it replaces the divider rather than adding a second line.
      expect(
        output,
        contains(
          '            top: BorderSide(\n'
          '              color: borderColor ?? context.colorScheme.outlineVariant,\n'
          '            ),',
        ),
      );
      // Floating, Material takes the corner and the line as one shape — asking
      // it for a borderRadius as well is what it asserts against.
      expect(
        output,
        contains(
          '        shape: RoundedRectangleBorder(\n'
          '          borderRadius: _radius,\n'
          '          side: border == null ? BorderSide.none : BorderSide(color: border),\n'
          '        ),',
        ),
      );
      // NavigationBar paints its own surface, so a line behind it is a line
      // nobody sees.
      expect(
        output,
        contains(
          '    return DecoratedBox(\n'
          '      position: DecorationPosition.foreground,\n'
          '      decoration: BoxDecoration(\n'
          '        border: Border(top: BorderSide(color: border)),\n'
          '      ),',
        ),
      );
      // Null is the bar every project generated before this had.
      expect(
        output,
        contains('    if (floating || border == null) return sized;'),
      );
    });
    test('the room inside the card tracks the corner it has to clear', () {
      // A square card has no curve for a label to be clipped by, so it spends
      // the room on the items instead.
      expect(
        output,
        contains(
          '  double get _cornerClearance => switch (_radius.topLeft.x) {\n'
          '    >= AppDesign.radius24 => AppDesign.space8,\n'
          '    > 0 => AppDesign.space4,\n'
          '    _ => 0,\n'
          '  };',
        ),
      );
      expect(
        output,
        contains(
          'padding: EdgeInsets.symmetric(horizontal: _cornerClearance),',
        ),
      );
    });

    test('reduce motion reaches the same layouts', () {
      expect(
        output,
        contains(
          '  static Duration _durationOf(BuildContext context) =>\n'
          '      MediaQuery.disableAnimationsOf(context)\n'
          '      ? Duration.zero\n'
          '      : AppDesign.duration200;',
        ),
      );
    });

    test('labels fold away and the bar lowers to its icons', () {
      expect(output, contains('this.labelsCollapsed = false,'));
      expect(output, contains('static const double _collapsedHeight = 56;'));
      // A bar of bare icons has nothing to fold, so it keeps its height.
      expect(
        output,
        contains('bool get _collapsed => labelsCollapsed && _writesLabels;'),
      );
      expect(
        output,
        contains('height: _collapsed ? _collapsedHeight : _height,'),
      );
      expect(output, contains('height: _collapsed ? _height : null,'));
      // Folded by its size, not clipped in place, so the item closes up too.
      expect(output, contains('class _AppNavFold extends StatelessWidget'));
      expect(output, contains('heightFactor: folded ? 0 : 1,'));
      expect(output, contains('widthFactor: folded ? 0 : 1,'));
      // The opening pill folds its sideways label the same way.
      expect(output, contains('if (isSelected && !isCollapsed) ...['));
    });

    test('tonal sits the selection on a quiet fill, keeping the accent', () {
      expect(
        output,
        contains('AppBottomNavStyle.tonal => _tonalPill(context),'),
      );
      expect(
        output.substring(output.indexOf('Widget _tonalPill(')),
        contains('color: context.colorScheme.surfaceContainerHighest,'),
      );
      expect(
        output,
        contains('color: isSelected ? color : Colors.transparent,'),
      );
    });

    test('a floating bar fades the content passing under its margin', () {
      // The fade must never take a tap meant for the content under it.
      expect(output, contains('return IgnorePointer(\n'));
      expect(output, contains('surface.withValues(alpha: 0),'));
    });

    test('the dot keeps its room whether or not it is drawn', () {
      // Otherwise the icons hop as the selection moves.
      expect(
        output,
        contains(
          'width: _dotSize,\n'
          '        height: _dotSize,',
        ),
      );
      expect(output, contains('opacity: isSelected ? 1 : 0,'));
    });

    test('a bar that cannot navigate is caught, not drawn', () {
      expect(output, contains('destinations.length >= 2,'));
      expect(output, contains('index >= 0 && index < destinations.length,'));
    });

    test(
      'a destination can carry a count or a dot, and has none by default',
      () {
        expect(output, contains('final int? badgeCount;'));
        expect(output, contains('final bool showBadgeDot;'));
        expect(output, contains('this.badgeCount,'));
        expect(output, contains('this.showBadgeDot = false,'));
      },
    );

    test('draws the badge through AppBadge, on both icons of the bar', () {
      // Every surface asks the destination, so the badge cannot look different
      // on the bar and on the rail.
      expect(output, contains("import '../indicators/app_badge.dart';"));
      expect(
        output,
        contains(
          'AppBadge(count: badgeCount, showDot: showBadgeDot, child: icon)',
        ),
      );
      // The M3 bar swaps icon for selectedIcon — a badge on one would vanish
      // on selection.
      expect(
        output,
        contains('icon: destination.badged(Icon(destination.icon)),'),
      );
      expect(output, contains('selectedIcon: destination.badged('));
    });

    test('a count wins over a dot, and 0 shows nothing', () {
      expect(
        output,
        contains(
          'bool get hasBadge => badgeCount == null ? showBadgeDot : badgeCount! > 0;',
        ),
      );
    });

    test('the opening pill has room for a badge, and says the count aloud', () {
      // AnimatedSize clips to its own box; the badge hangs outside the icon.
      expect(output, contains('static const double _badgeOverhang = 4;'));
      expect(
        output,
        contains('EdgeInsetsDirectional.only(top: overhang, end: overhang),'),
      );
      expect(output, contains('value: (destination.badgeCount ?? 0) > 0'));
    });

    test('generating the bar brings the badge along', () {
      final resolved = WidgetCatalog.resolve([
        'bottom-nav',
      ]).map((s) => s.name).toSet();
      expect(resolved, contains('badge'));
    });

    test('reads the kit\'s accent rather than reaching for primary', () {
      expect(output, contains("import '../app_variants.dart';"));
      expect(output, contains('AppAccent.of(context, variant)'));
      expect(output, isNot(contains('colorScheme.primary.withValues')));
    });
  });

  group('appDrawer', () {
    final output = NavigationTemplates.appDrawer();

    test('reads the bottom bar\'s destinations', () {
      expect(output, contains("import './app_bottom_nav.dart';"));
      expect(output, contains('final List<AppNavDestination> destinations;'));
    });

    test('shows each destination\'s badge', () {
      expect(
        output,
        contains('icon: destination.badged(Icon(destination.icon)),'),
      );
      expect(output, contains('selectedIcon: destination.badged('));
    });

    test('closes itself after a pick', () {
      expect(output, contains('void _dismiss(BuildContext context) {'));
      expect(output, contains('if (scaffold.isDrawerOpen) {'));
      expect(output, contains('} else if (scaffold.isEndDrawerOpen) {'));
      expect(output, contains('_dismiss(context);'));
    });

    test('does nothing when it is pinned beside the content instead', () {
      expect(output, contains('final scaffold = Scaffold.maybeOf(context);'));
      expect(output, contains('if (scaffold == null) return;'));
    });

    test('a header does not shift the selected index', () {
      expect(output, contains('header ?? const SizedBox.shrink(),'));
      expect(output, contains('selectedIndex: selectedIndex,'));
    });

    test('a header without a leading widget starts with no gap', () {
      expect(output, contains('if (leading != null) ...['));
      expect(output, contains('const SizedBox(width: AppDesign.space12),'));
    });

    test('ships the common header rather than only a slot for one', () {
      expect(output, contains('class AppDrawerHeader extends StatelessWidget'));
      expect(output, contains('MediaQuery.paddingOf(context).top'));
    });
  });

  group('appNavRail', () {
    final output = NavigationTemplates.appNavRail();

    test('reads the same destinations as the bottom bar', () {
      expect(output, contains("import './app_bottom_nav.dart';"));
      expect(output, contains('NavigationRailDestination('));
    });

    test('shows each destination\'s badge', () {
      expect(
        output,
        contains('icon: destination.badged(Icon(destination.icon)),'),
      );
      expect(output, contains('selectedIcon: destination.badged('));
    });

    test('does not ask an extended rail for labels as well', () {
      // NavigationRail asserts on exactly that combination.
      expect(
        output,
        contains('labelType: extended ? null : NavigationRailLabelType.all,'),
      );
    });

    test('AppAdaptiveNav switches on the short-side breakpoint', () {
      expect(output, contains('class AppAdaptiveNav extends StatefulWidget'));
      expect(output, contains('final wide = context.isTablet;'));
      expect(output, contains('body: wide'));
      expect(output, contains('bottomNavigationBar: wide\n          ? null'));
      expect(output, contains('AppBottomNav('));
    });

    test('AppAdaptiveNav hands the phone layout its bar\'s looks', () {
      expect(
        output,
        contains('this.bottomNavStyle = AppBottomNavStyle.material,'),
      );
      expect(output, contains('this.floatingBottomNav = false,'));
      expect(output, contains('style: widget.bottomNavStyle,'));
      expect(output, contains('floating: floatingBottomNav,'));
      // The bar took a variant before the rail did not pass it one.
      expect(output, contains('variant: variant,'));
    });

    test('AppAdaptiveNav hands down every knob the bar has', () {
      // A look reachable from AppBottomNav but not from the shell is one a
      // project has to leave the shell to get.
      expect(
        output,
        contains('this.bottomNavLabels = AppBottomNavLabels.auto,'),
      );
      expect(output, contains('this.bottomNavShape = AppBottomNavShape.full,'));
      expect(output, contains('final BorderRadius? bottomNavBorderRadius;'));
      expect(output, contains('final AppBottomNavShape? bottomNavPillShape;'));
      expect(output, contains('labels: widget.bottomNavLabels,'));
      expect(output, contains('floatingShape: widget.bottomNavShape,'));
      expect(
        output,
        contains('floatingBorderRadius: widget.bottomNavBorderRadius,'),
      );
      expect(output, contains('pillShape: widget.bottomNavPillShape,'));
      expect(
        output,
        contains('pillBorderRadius: widget.bottomNavPillBorderRadius,'),
      );
      expect(output, contains('this.bottomNavWidth = AppBottomNavWidth.fill,'));
      expect(output, contains('final double? bottomNavMaxWidth;'));
      expect(output, contains('final Color? bottomNavBorderColor;'));
      expect(output, contains('floatingWidth: widget.bottomNavWidth,'));
      expect(output, contains('floatingMaxWidth: widget.bottomNavMaxWidth,'));
      expect(output, contains('borderColor: widget.bottomNavBorderColor,'));
    });

    test('folds the bar labels away while the body is scrolled down', () {
      expect(output, contains('this.collapseBottomNavLabelsOnScroll = false,'));
      expect(
        output,
        contains('NotificationListener<ScrollUpdateNotification>('),
      );
      // A sideways carousel and a bounce past either end are not the user
      // changing direction.
      expect(
        output,
        contains(
          'if (metrics.axis != Axis.vertical || metrics.outOfRange || '
          'delta == 0) {',
        ),
      );
      expect(
        output,
        contains(
          'final collapsed = delta > 0 && '
          'metrics.pixels > metrics.minScrollExtent;',
        ),
      );
      // A new tab opens with its labels written.
      expect(
        output,
        contains('if (widget.index != oldWidget.index) _collapsed = false;'),
      );
      expect(output, contains('labelsCollapsed: _collapsed,'));
    });

    test('a floating bar gets a body that runs under it', () {
      // Without this the body stops at the top of the card's margin.
      expect(output, contains('extendBody: !wide && floatingBottomNav,'));
    });
  });

  group('appFab', () {
    final output = SharedTemplates.appFab();

    test('wears AppButton\'s vocabulary rather than one of its own', () {
      expect(output, contains("import './app_button.dart';"));
      expect(output, contains('final AppVariant variant;'));
      expect(output, contains('final AppButtonType type;'));
      expect(output, isNot(contains('enum AppFabVariant')));
    });

    test('is circular or extended off one parameter', () {
      expect(output, contains('final resolvedLabel = label;'));
      expect(output, contains('if (resolvedLabel == null) {'));
      expect(output, contains('return FloatingActionButton.extended('));
    });

    test('a loading FAB keeps its size and stops its taps', () {
      expect(
        output,
        contains('final enabled = !isLoading && onPressed != null;'),
      );
      expect(output, contains('CircularProgressIndicator('));
      expect(output, contains('onPressed: enabled ? handlePress : null,'));
    });

    test('exposes the hero tag two FABs on one screen need', () {
      expect(output, contains('final Object? heroTag;'));
      expect(output, contains('heroTag: heroTag,'));
    });
  });

  group('appTimeline', () {
    final output = ContentTemplates.appTimeline();

    test('draws where an entry stands, not just that it exists', () {
      expect(
        output,
        contains('enum AppTimelineStatus { done, current, pending, failed }'),
      );
      expect(
        output,
        contains('AppTimelineStatus.failed => context.colorScheme.error,'),
      );
      expect(
        output,
        contains('final hollow = entry.status == AppTimelineStatus.pending;'),
      );
      expect(
        output,
        contains('final ringed = entry.status == AppTimelineStatus.current;'),
      );
    });

    test('the connector reaches the next node', () {
      expect(output, contains('return IntrinsicHeight('));
      expect(
        output,
        contains('crossAxisAlignment: CrossAxisAlignment.stretch,'),
      );
      expect(output, contains('if (!isLast)'));
      expect(output, contains('Expanded('));
    });

    test('the last node has nothing to join', () {
      expect(output, contains('isLast: i == entries.length - 1,'));
    });

    test('offers one row for a caller with its own lazy list', () {
      expect(output, contains('static Widget entryBuilder('));
      expect(output, contains('required bool isLast,'));
    });

    test('takes the timestamp already formatted', () {
      // The timeline does not decide how an app writes its times.
      expect(output, contains('final String? timestamp;'));
      expect(output, isNot(contains('DateTime')));
    });
  });

  group('appCarousel', () {
    final output = ContentTemplates.appCarousel();

    test('stops auto-advancing for good once the user swipes', () {
      expect(output, contains('bool _userTookOver = false;'));
      expect(
        output,
        contains('if (notification.dragDetails != null) _onUserScroll();'),
      );
      expect(
        output,
        contains('if (interval == null || _userTookOver) return;'),
      );
    });

    test('never starts under reduce-motion', () {
      expect(
        output,
        contains('if (MediaQuery.disableAnimationsOf(context)) return;'),
      );
      expect(output, contains('void didChangeDependencies() {'));
    });

    test('does not animate a single page', () {
      expect(output, contains('if (widget.children.length < 2) return;'));
    });

    test('wraps by animating back rather than jumping', () {
      expect(output, contains('if (next >= widget.children.length) {'));
      expect(output, contains('_controller.animateToPage('));
    });

    test('cancels its timer and controller', () {
      expect(output, contains('_timer?.cancel();\n    _controller.dispose();'));
    });

    test('the dots are usable on their own', () {
      expect(output, contains('class AppCarouselDots extends StatelessWidget'));
      expect(
        output,
        contains('width: i == index ? AppDesign.space24 : AppDesign.space8,'),
      );
    });
  });

  group('the catalog', () {
    test('files the three navigation widgets under Navigation', () {
      for (final name in ['tabs', 'drawer', 'nav-rail']) {
        final spec = WidgetCatalog.byName(name);
        expect(spec, isNotNull, reason: '$name is missing from the catalog');
        expect(spec!.category, 'Navigation');
        expect(spec.file, startsWith('navigation/'));
      }
    });

    test('the drawer and the rail pull in the destination type they share', () {
      for (final name in ['drawer', 'nav-rail']) {
        expect(WidgetCatalog.byName(name)!.deps, contains('bottom-nav'));
      }
    });

    test('the bar pulls in the accent it now reads', () {
      expect(WidgetCatalog.byName('bottom-nav')!.deps, contains('variants'));
    });

    test('the fab sits with the buttons and pulls in their vocabulary', () {
      final spec = WidgetCatalog.byName('fab')!;
      expect(spec.category, 'Buttons & icons');
      expect(spec.file, 'buttons/app_fab.dart');
      expect(spec.deps, contains('button'));
    });

    test('the timeline and the carousel are catalogued where they belong', () {
      expect(WidgetCatalog.byName('timeline')!.category, 'Layout & content');
      expect(WidgetCatalog.byName('timeline')!.file, 'lists/app_timeline.dart');
      expect(WidgetCatalog.byName('carousel')!.category, 'Media');
      expect(WidgetCatalog.byName('carousel')!.file, 'media/app_carousel.dart');
    });

    test('none of them cost a pub package', () {
      for (final name in [
        'tabs',
        'drawer',
        'nav-rail',
        'fab',
        'timeline',
        'carousel',
      ]) {
        expect(WidgetCatalog.byName(name)!.packages, isEmpty, reason: name);
      }
    });
  });
}
