/// Templates for the drag family: a section whose children can be reordered.
abstract final class DragTemplates {
  /// Returns the generated appDragSection template.
  static String appDragSection() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../app_variants.dart';
import '../../../core/constants/app_design.dart';

/// How big an item is along the section's own axis.
enum AppDragSize { fit, small, medium, large }

/// What the three named [AppDragSize]s measure, in logical pixels.
class AppDragSizes {
  const AppDragSizes({this.small = 88, this.medium = 140, this.large = 220});

  final double small;
  final double medium;
  final double large;

  /// The extent for [size], or null when the child sizes itself.
  double? resolve(AppDragSize size) => switch (size) {
    AppDragSize.fit => null,
    AppDragSize.small => small,
    AppDragSize.medium => medium,
    AppDragSize.large => large,
  };
}

/// What starts a drag.
enum AppDragTrigger {
  /// Press and hold anywhere on the item.
  longPress,

  /// A grip on the item's trailing edge, which drags the moment it is touched.
  handle,
}

/// One child of an [AppDragSection].
class AppDragItem {
  const AppDragItem({
    required this.id,
    required this.child,
    this.draggable = true,
    this.size = AppDragSize.fit,
    this.extent,
  });

  /// Stable across rebuilds and unique within the section — it becomes the
  /// child's key, which is what lets the list animate the *item* rather than
  /// the position.
  final String id;

  final Widget child;

  /// A pinned item: it cannot be picked up, and nothing can be dragged past it.
  final bool draggable;

  final AppDragSize size;

  /// An exact extent, overriding [size].
  final double? extent;
}

/// A section whose children can be dragged into a new order.
class AppDragSection extends StatelessWidget {
  const AppDragSection({
    super.key,
    required this.items,
    required this.onReorder,
    this.orientation = Axis.vertical,
    this.trigger = AppDragTrigger.longPress,
    this.sizes = const AppDragSizes(),
    this.spacing = AppDesign.space8,
    this.padding = EdgeInsets.zero,
    this.shrinkWrap,
    this.physics,
    this.scrollController,
    this.onReorderStart,
    this.onReorderEnd,
    this.handleIcon = Icons.drag_indicator,
    this.variant,
    this.shape = AppShape.rounded,
  });

  final List<AppDragItem> items;

  /// Called with the item's old and new index, already corrected for the pinned
  /// items in the way.
  final void Function(int oldIndex, int newIndex) onReorder;

  /// Vertical stacks the items; horizontal lays them in a row that scrolls
  /// sideways.
  final Axis orientation;

  final AppDragTrigger trigger;
  final AppDragSizes sizes;

  /// The gap between items.
  final double spacing;

  /// `EdgeInsets` rather than `EdgeInsetsGeometry`, because that is what
  /// `ReorderableListView` accepts.
  final EdgeInsets padding;

  /// Null follows the orientation: a vertical section shrink-wraps so it can
  /// sit in a page, a horizontal one does not so it can fill the width it is
  /// given.
  final bool? shrinkWrap;

  /// Null follows the orientation too — a vertical section does not scroll (the
  /// page it is in does), a horizontal one scrolls itself, because nothing else
  /// is going to scroll it sideways.
  final ScrollPhysics? physics;

  final ScrollController? scrollController;

  final VoidCallback? onReorderStart;
  final VoidCallback? onReorderEnd;

  /// Only drawn for [AppDragTrigger.handle].
  final IconData handleIcon;

  /// Tints the drag handle.
  final AppVariant? variant;

  /// Corners of the shadow under a lifted item.
  final AppShape shape;

  static const double _liftScale = 0.04;
  static const double _liftElevation = 8;

  /// Moves the item at [oldIndex] to [newIndex], returning a new list.
  static List<T> reorder<T>(List<T> items, int oldIndex, int newIndex) {
    final copy = List<T>.of(items);
    if (oldIndex < 0 || oldIndex >= copy.length) return copy;
    final item = copy.removeAt(oldIndex);
    copy.insert(newIndex.clamp(0, copy.length), item);
    return copy;
  }

  int _clampToPinned(int oldIndex, int newIndex) {
    var lower = 0;
    for (var i = oldIndex - 1; i >= 0; i--) {
      if (!items[i].draggable) {
        lower = i + 1;
        break;
      }
    }

    var upper = items.length - 1;
    for (var i = oldIndex + 1; i < items.length; i++) {
      if (!items[i].draggable) {
        upper = i - 1;
        break;
      }
    }

    if (newIndex < lower) return lower;
    if (newIndex > upper) return upper;
    return newIndex;
  }

  void _handleReorder(int oldIndex, int newIndex) {
    // onReorderItem already reports the destination with the dragged item taken out.
    final target = _clampToPinned(oldIndex, newIndex);
    if (target == oldIndex) return;
    HapticFeedback.selectionClick();
    onReorder(oldIndex, target);
  }

  @override
  Widget build(BuildContext context) {
    assert(
      items.map((item) => item.id).toSet().length == items.length,
      'AppDragSection needs a unique id per item — duplicates make the list '
      'animate the wrong child.',
    );

    return ReorderableListView.builder(
      itemCount: items.length,
      scrollDirection: orientation,
      shrinkWrap: shrinkWrap ?? orientation == Axis.vertical,
      physics:
          physics ??
          (orientation == Axis.vertical
              ? const NeverScrollableScrollPhysics()
              : null),
      scrollController: scrollController,
      padding: padding,
      buildDefaultDragHandles: false,
      onReorderItem: _handleReorder,
      onReorderStart: (_) {
        HapticFeedback.mediumImpact();
        onReorderStart?.call();
      },
      onReorderEnd: (_) => onReorderEnd?.call(),
      proxyDecorator: _lifted,
      itemBuilder: (context, index) => _item(context, index),
    );
  }

  Widget _item(BuildContext context, int index) {
    final item = items[index];
    final extent = item.extent ?? sizes.resolve(item.size);
    final isLast = index == items.length - 1;

    Widget content = item.child;

    if (trigger == AppDragTrigger.handle && item.draggable) {
      content = Row(
        children: [
          Expanded(child: content),
          ReorderableDragStartListener(
            index: index,
            child: Padding(
              padding: const EdgeInsets.all(AppDesign.space8),
              child: Icon(
                handleIcon,
                color:
                    AppAccent.orNull(context, variant) ??
                    Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      );
    }

    if (extent != null) {
      content = orientation == Axis.vertical
          ? SizedBox(height: extent, child: content)
          : SizedBox(width: extent, child: content);
    }

    if (!isLast && spacing > 0) {
      content = Padding(
        padding: orientation == Axis.vertical
            ? EdgeInsets.only(bottom: spacing)
            : EdgeInsets.only(right: spacing),
        child: content,
      );
    }

    final key = ValueKey<String>(item.id);

    if (!item.draggable) return KeyedSubtree(key: key, child: content);

    return switch (trigger) {
      // After a hold: an immediate listener here would swallow the scroll.
      AppDragTrigger.longPress => ReorderableDelayedDragStartListener(
        key: key,
        index: index,
        child: content,
      ),
      AppDragTrigger.handle => KeyedSubtree(key: key, child: content),
    };
  }

  Widget _lifted(Widget child, int index, Animation<double> animation) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final progress = Curves.easeInOut.transform(animation.value);
        return Transform.scale(
          scale: 1 + _liftScale * progress,
          child: Material(
            color: Colors.transparent,
            elevation: _liftElevation * progress,
            borderRadius: shape.radius(),
            child: child,
          ),
        );
      },
    );
  }
}
''';
}
