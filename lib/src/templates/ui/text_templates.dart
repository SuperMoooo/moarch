/// Templates for the text widgets: the heading that titles what follows it,
/// the low-emphasis text action, and the paragraph whose parts are styled —
/// and tapped — one span at a time.
abstract final class TextTemplates {
  /// Returns the generated appTextButton template.
  static String appTextButton() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';
import '../app_variants.dart';

export '../app_variants.dart';

/// Color role of [AppTextButton] — what the action is about, not how it is
/// drawn.
enum AppTextButtonVariant { primary, secondary, tertiary, danger, neutral }

/// How the [AppTextButtonVariant] color is applied.
enum AppTextButtonType { plain, underlined, tonal }

typedef _TextButtonSizeConfig = ({
  double fontSize,
  double iconSize,
  double minHeight,
  EdgeInsets padding,
});

/// A text-first action: the label *is* the button.
class AppTextButton extends StatelessWidget {
  const AppTextButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = AppTextButtonVariant.primary,
    this.type = AppTextButtonType.plain,
    this.shape = AppShape.rounded,
    this.size = AppSize.medium,
    this.prefixIcon,
    this.suffixIcon,
    this.isLoading = false,
    this.color,
    this.fontWeight,
    this.maxLines = 1,
    this.expand = false,
    this.alignment,
    this.dense = false,
    this.bare = false,
    this.tooltip,
  });

  final String label;

  /// Tap handler; null disables the button.
  final VoidCallback? onPressed;
  final AppTextButtonVariant variant;
  final AppTextButtonType type;

  /// Only read by [AppTextButtonType.tonal] — the other types have no container
  /// to shape.
  final AppShape shape;
  final AppSize size;
  final IconData? prefixIcon;
  final IconData? suffixIcon;

  /// Replaces the label with a spinner and ignores taps.
  final bool isLoading;

  /// Overrides [variant]'s color — the escape hatch for a tint the variant
  /// vocabulary doesn't name.
  final Color? color;

  /// Defaults to semi-bold, which is what keeps a bare label reading as
  /// something tappable rather than as more text.
  final FontWeight? fontWeight;

  /// Lines the label may wrap onto before it ellipsizes.
  final int maxLines;

  /// Stretches the button across its parent.
  final bool expand;

  /// Where the label sits.
  final Alignment? alignment;

  /// Drops the 48dp touch target and the padding, for an action that has to sit
  /// tight against something else.
  final bool dense;

  /// Drops the button itself — no padding, no minimum size, no ripple, no
  /// container — leaving the label and its tap handler.
  final bool bare;

  /// Long-press label.
  final String? tooltip;

  static const FontWeight _defaultWeight = FontWeight.w600;

  _TextButtonSizeConfig _sizeConfig() => switch (size) {
    AppSize.small => (
      fontSize: AppDesign.fontSize12,
      iconSize: AppDesign.iconSmall,
      minHeight: AppDesign.space32,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDesign.space8,
        vertical: AppDesign.space4,
      ),
    ),
    AppSize.medium => (
      fontSize: AppDesign.fontSize14,
      iconSize: AppDesign.iconSmall,
      minHeight: AppDesign.space32 + AppDesign.space8,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDesign.space12,
        vertical: AppDesign.space8,
      ),
    ),
    AppSize.large => (
      fontSize: AppDesign.fontSize16,
      iconSize: AppDesign.iconSmall + AppDesign.space4,
      minHeight: AppDesign.touchTarget,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDesign.space16,
        vertical: AppDesign.space12,
      ),
    ),
  };

  (Color, Color) _colorsOf(ThemeData theme) {
    final override = color;
    if (override != null) {
      return (
        override,
        override.computeLuminance() > 0.179 ? Colors.black : Colors.white,
      );
    }
    return switch (variant) {
      AppTextButtonVariant.primary => (
        theme.colorScheme.primary,
        theme.colorScheme.onPrimary,
      ),
      AppTextButtonVariant.secondary => (
        theme.colorScheme.onSurface,
        theme.colorScheme.surface,
      ),
      AppTextButtonVariant.tertiary => (
        theme.colorScheme.onSurfaceVariant,
        theme.colorScheme.surface,
      ),
      AppTextButtonVariant.danger => (
        theme.colorScheme.error,
        theme.colorScheme.onError,
      ),
      AppTextButtonVariant.neutral => (
        theme.colorScheme.onSurface,
        theme.colorScheme.surface,
      ),
    };
  }

  bool get _isEnabled => onPressed != null && !isLoading;

  Alignment get _contentAlignment => alignment ?? Alignment.center;

  @override
  Widget build(BuildContext context) {
    final sizeConfig = _sizeConfig();
    final foreground = _foregroundOf(context.theme);
    final content = _content(context, sizeConfig, foreground);
    final child = isLoading
        ? _withSpinner(content, sizeConfig.iconSize, foreground)
        : content;

    return _wrap(
      bare ? _bareButton(child) : _button(context, sizeConfig, child),
    );
  }

  void _press() {
    HapticFeedback.selectionClick();
    onPressed!();
  }

  Color _foregroundOf(ThemeData theme) {
    final (accent, _) = _colorsOf(theme);
    return _isEnabled
        ? accent
        : accent.withValues(alpha: AppDesign.disabledOpacity);
  }

  Color _backgroundOf(ThemeData theme) {
    if (type != AppTextButtonType.tonal) return Colors.transparent;
    final (accent, _) = _colorsOf(theme);
    final tint = Color.alphaBlend(
      accent.withValues(alpha: AppDesign.tonalOpacity),
      theme.colorScheme.surface,
    );
    return _isEnabled
        ? tint
        : tint.withValues(alpha: tint.a * AppDesign.disabledOpacity);
  }

  Widget _button(
    BuildContext context,
    _TextButtonSizeConfig sizeConfig,
    Widget child,
  ) {
    final foreground = _foregroundOf(context.theme);
    final background = _backgroundOf(context.theme);

    return TextButton(
      onPressed: _isEnabled ? _press : null,
      style: TextButton.styleFrom(
        backgroundColor: background,
        disabledBackgroundColor: background,
        foregroundColor: foreground,
        disabledForegroundColor: foreground,
        padding: dense ? EdgeInsets.zero : sizeConfig.padding,
        alignment: _contentAlignment,
        minimumSize: dense ? Size.zero : Size(0, sizeConfig.minHeight),
        tapTargetSize: dense
            ? MaterialTapTargetSize.shrinkWrap
            : MaterialTapTargetSize.padded,
        shape: RoundedRectangleBorder(
          borderRadius: shape.radius(rounded: AppDesign.borderRadius8),
        ),
      ),
      child: child,
    );
  }

  Widget _bareButton(Widget child) => MouseRegion(
    cursor: _isEnabled ? SystemMouseCursors.click : MouseCursor.defer,
    child: GestureDetector(
      // Opaque would take a stretched parent's whole width, so a tap beside a short link fires it.
      behavior: HitTestBehavior.deferToChild,
      onTap: _isEnabled ? _press : null,
      child: child,
    ),
  );

  Widget _content(
    BuildContext context,
    _TextButtonSizeConfig sizeConfig,
    Color foreground,
  ) {
    // The row and the label must align too, or a stretched button pins the text to the middle.
    final (rowAlignment, textAlign) = switch (_contentAlignment.x) {
      < 0 => (MainAxisAlignment.start, TextAlign.left),
      > 0 => (MainAxisAlignment.end, TextAlign.right),
      _ => (MainAxisAlignment.center, TextAlign.center),
    };
    Widget sideIcon(IconData icon) =>
        Icon(icon, size: sizeConfig.iconSize, color: foreground);

    return Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: rowAlignment,
      children: [
        if (prefixIcon != null) ...[
          sideIcon(prefixIcon!),
          const SizedBox(width: AppDesign.space4),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            textAlign: textAlign,
            style: (context.textTheme.labelLarge ?? const TextStyle()).copyWith(
              color: foreground,
              fontSize: sizeConfig.fontSize,
              fontWeight: fontWeight ?? _defaultWeight,
              decoration: type == AppTextButtonType.underlined
                  ? TextDecoration.underline
                  : TextDecoration.none,
            ),
          ),
        ),
        if (suffixIcon != null) ...[
          const SizedBox(width: AppDesign.space4),
          sideIcon(suffixIcon!),
        ],
      ],
    );
  }

  /// Keeps [content] in place, invisible, so loading does not resize the button.
  Widget _withSpinner(Widget content, double size, Color color) => Stack(
    alignment: _contentAlignment,
    children: [
      Opacity(opacity: 0, child: content),
      SizedBox.square(
        dimension: size,
        child: CircularProgressIndicator(strokeWidth: 2, color: color),
      ),
    ],
  );

  Widget _wrap(Widget button) {
    final sized = expand
        ? SizedBox(width: double.infinity, child: button)
        : button;
    final aligned = alignment != null && !expand
        ? Align(alignment: alignment!, child: sized)
        : sized;
    if (tooltip == null) return aligned;
    return Tooltip(message: tooltip!, child: aligned);
  }
}
''';

  /// Returns the generated appRichText template.
  static String appRichText() => r'''
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';

/// Color role of one [AppSpan] — the four app roles plus [neutral] for body
/// text and [muted] for what is said more quietly.
enum AppSpanVariant { primary, secondary, tertiary, danger, neutral, muted }

/// One run inside an [AppRichText]: its text, its style, and its tap handler.
@immutable
class AppSpan {
  /// A run of plain text, styled by whichever of the arguments you pass.
  const AppSpan(
    this.text, {
    this.style,
    this.variant,
    this.color,
    this.weight,
    this.italic = false,
    this.fontSize,
    this.scale,
    this.decoration,
    this.background,
    this.onTap,
    this.onLongPress,
    this.semanticsLabel,
  }) : icon = null,
       child = null;

  /// A run set in bold — the emphasized name, figure or date inside a sentence.
  const AppSpan.bold(
    this.text, {
    this.style,
    this.variant,
    this.color,
    this.italic = false,
    this.fontSize,
    this.scale,
    this.decoration,
    this.background,
    this.onTap,
    this.onLongPress,
    this.semanticsLabel,
  }) : weight = FontWeight.w700,
       icon = null,
       child = null;

  /// A tappable run: variant-colored and underlined, recognizer and cursor
  /// handled for you.
  const AppSpan.link(
    this.text, {
    required this.onTap,
    bool underline = true,
    this.variant = AppSpanVariant.primary,
    this.style,
    this.color,
    this.weight = FontWeight.w600,
    this.italic = false,
    this.fontSize,
    this.scale,
    this.background,
    this.onLongPress,
    this.semanticsLabel,
  }) : decoration = underline ? TextDecoration.underline : TextDecoration.none,
       icon = null,
       child = null;

  /// An icon sitting on the text baseline's line box, sized off the text around
  /// it — the arrow after "Learn more", the lock before a private note.
  const AppSpan.icon(
    this.icon, {
    this.style,
    this.variant,
    this.color,
    this.fontSize,
    this.scale,
    this.onTap,
    this.onLongPress,
    this.semanticsLabel,
  }) : text = null,
       child = null,
       weight = null,
       italic = false,
       decoration = null,
       background = null;

  /// Any widget, inline in the paragraph — a chip, an avatar, a countdown.
  const AppSpan.widget(
    this.child, {
    this.onTap,
    this.onLongPress,
    this.semanticsLabel,
  }) : text = null,
       icon = null,
       style = null,
       variant = null,
       color = null,
       weight = null,
       italic = false,
       fontSize = null,
       scale = null,
       decoration = null,
       background = null;

  /// A hard line break, for the sentence that has to start on its own line.
  static const AppSpan lineBreak = AppSpan('\n');

  /// The run's text.
  final String? text;

  /// Drawn inline instead of [text], by [AppSpan.icon].
  final IconData? icon;

  /// Drawn inline instead of [text], by [AppSpan.widget].
  final Widget? child;

  /// Merged last, over everything else — for what the shorthands don't name (a
  /// font family, letter spacing, a shadow).
  final TextStyle? style;

  /// Color role.
  final AppSpanVariant? variant;

  /// An exact color, beating [variant].
  final Color? color;

  final FontWeight? weight;
  final bool italic;

  /// An exact size in logical pixels, beating [scale].
  final double? fontSize;

  /// A multiple of the paragraph's size — `1.4` for a figure that has to be
  /// larger than the words around it, without hard-coding a size.
  final double? scale;

  final TextDecoration? decoration;

  /// Painted behind the run — the highlight over a search match.
  final Color? background;

  /// Tap handler; a tappable span is announced as a link.
  final VoidCallback? onTap;

  /// Long-press handler — "hold to copy".
  final VoidCallback? onLongPress;

  /// What a screen reader says instead of [text] — for a run that reads as
  /// something else out loud ("€1,240.00" said as "one thousand…").
  final String? semanticsLabel;

  bool get _isTappable => onTap != null || onLongPress != null;

  _SpanGestureKind? get _gestureKind {
    if (text == null) return null;
    if (onTap != null && onLongPress != null) return null;
    if (onTap != null) return _SpanGestureKind.tap;
    if (onLongPress != null) return _SpanGestureKind.longPress;
    return null;
  }

  static final RegExp _placeholder = RegExp(r'\{(\w+)\}');

  /// Fills `{name}` placeholders in [pattern] with the spans in [values], and
  /// wraps everything between them in plain spans.
  static List<AppSpan> template(String pattern, Map<String, AppSpan> values) {
    final spans = <AppSpan>[];
    var index = 0;
    for (final match in _placeholder.allMatches(pattern)) {
      final replacement = values[match.group(1)];
      if (replacement == null) continue;
      if (match.start > index) {
        spans.add(AppSpan(pattern.substring(index, match.start)));
      }
      spans.add(replacement);
      index = match.end;
    }
    if (index < pattern.length) spans.add(AppSpan(pattern.substring(index)));
    return spans;
  }

  /// Splits [text] so that every occurrence of [query] is its own emphasized
  /// span — the search result with the typed words picked out of it.
  static List<AppSpan> highlight(
    String text, {
    required String query,
    AppSpanVariant variant = AppSpanVariant.primary,
    FontWeight weight = FontWeight.w700,
    Color? background,
    bool caseSensitive = false,
  }) {
    if (query.isEmpty) return [AppSpan(text)];
    final haystack = caseSensitive ? text : text.toLowerCase();
    final needle = caseSensitive ? query : query.toLowerCase();
    final spans = <AppSpan>[];
    var index = 0;
    while (true) {
      final found = haystack.indexOf(needle, index);
      if (found < 0) break;
      if (found > index) spans.add(AppSpan(text.substring(index, found)));
      spans.add(
        AppSpan(
          text.substring(found, found + needle.length),
          variant: variant,
          weight: weight,
          background: background,
        ),
      );
      index = found + needle.length;
    }
    if (index < text.length) spans.add(AppSpan(text.substring(index)));
    return spans;
  }

  Color? _variantColor(ThemeData theme) => switch (variant) {
    null => null,
    AppSpanVariant.primary => theme.colorScheme.primary,
    AppSpanVariant.secondary => theme.colorScheme.secondary,
    AppSpanVariant.tertiary => theme.colorScheme.tertiary,
    AppSpanVariant.danger => theme.colorScheme.error,
    AppSpanVariant.neutral => theme.colorScheme.onSurface,
    AppSpanVariant.muted => theme.colorScheme.onSurfaceVariant,
  };

  TextStyle _resolveStyle(TextStyle base, ThemeData theme) {
    final baseSize = base.fontSize ?? AppDesign.fontSize14;
    final scaled = scale == null ? null : baseSize * scale!;
    return base
        .copyWith(
          color: color ?? _variantColor(theme),
          fontWeight: weight,
          fontStyle: italic ? FontStyle.italic : null,
          fontSize: fontSize ?? scaled,
          decoration: decoration,
          backgroundColor: background,
        )
        .merge(style);
  }

  Widget _wrapGestures(Widget content, {required bool haptics}) {
    if (!_isTappable) return content;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap == null
            ? null
            : () {
                if (haptics) HapticFeedback.selectionClick();
                onTap!();
              },
        onLongPress: onLongPress == null
            ? null
            : () {
                if (haptics) HapticFeedback.mediumImpact();
                onLongPress!();
              },
        child: content,
      ),
    );
  }

  InlineSpan _toInlineSpan({
    required TextStyle base,
    required ThemeData theme,
    required bool haptics,
    GestureRecognizer? recognizer,
  }) {
    final resolved = _resolveStyle(base, theme);

    final inlineChild = child;
    if (inlineChild != null) {
      return WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: _wrapGestures(inlineChild, haptics: haptics),
      );
    }

    final inlineIcon = icon;
    if (inlineIcon != null) {
      final size = (resolved.fontSize ?? AppDesign.fontSize14) * _iconScale;
      return WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: _wrapGestures(
          Icon(inlineIcon, size: size, color: resolved.color),
          haptics: haptics,
        ),
      );
    }

    // A TextSpan holds one recognizer, so a run with both gestures is an inline widget.
    if (onTap != null && onLongPress != null) {
      return WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: _wrapGestures(Text(text!, style: resolved), haptics: haptics),
      );
    }

    return TextSpan(
      text: text,
      style: resolved,
      semanticsLabel: semanticsLabel,
      recognizer: recognizer,
      mouseCursor: _isTappable ? SystemMouseCursors.click : MouseCursor.defer,
    );
  }

  static const double _iconScale = 1.15;
}

/// A paragraph whose parts are styled, and tapped, one at a time.
class AppRichText extends StatefulWidget {
  const AppRichText({
    super.key,
    required this.spans,
    this.style,
    this.textAlign = TextAlign.start,
    this.maxLines,
    this.overflow = TextOverflow.clip,
    this.softWrap = true,
    this.selectable = false,
    this.haptics = true,
  });

  /// The runs, in reading order.
  final List<AppSpan> spans;

  /// The style every span starts from.
  final TextStyle? style;

  final TextAlign textAlign;
  final int? maxLines;
  final TextOverflow overflow;
  final bool softWrap;

  /// Lets the text be selected and copied.
  final bool selectable;

  /// Buzzes when a span is tapped, the way the rest of the kit's controls do.
  final bool haptics;

  @override
  State<AppRichText> createState() => _AppRichTextState();
}

class _AppRichTextState extends State<AppRichText> {
  final List<_SpanGesture> _gestures = [];

  @override
  void dispose() {
    for (final gesture in _gestures) {
      gesture.dispose();
    }
    _gestures.clear();
    super.dispose();
  }

  _SpanGesture _gestureAt(int index, _SpanGestureKind kind) {
    while (_gestures.length <= index) {
      _gestures.add(_SpanGesture(kind));
    }
    final existing = _gestures[index];
    if (existing.kind == kind) return existing;
    existing.dispose();
    return _gestures[index] = _SpanGesture(kind);
  }

  void _trimGestures(int used) {
    while (_gestures.length > used) {
      _gestures.removeLast().dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final base =
        widget.style ??
        theme.textTheme.bodyMedium ??
        const TextStyle(fontSize: AppDesign.fontSize14);

    final children = <InlineSpan>[];
    var gestureIndex = 0;
    for (final span in widget.spans) {
      GestureRecognizer? recognizer;
      final kind = span._gestureKind;
      if (kind != null) {
        final gesture = _gestureAt(gestureIndex++, kind)
          ..bind(span.onTap ?? span.onLongPress, haptics: widget.haptics);
        recognizer = gesture.recognizer;
      }
      children.add(
        span._toInlineSpan(
          base: base,
          theme: theme,
          haptics: widget.haptics,
          recognizer: recognizer,
        ),
      );
    }
    _trimGestures(gestureIndex);

    final text = Text.rich(
      TextSpan(style: base, children: children),
      textAlign: widget.textAlign,
      maxLines: widget.maxLines,
      overflow: widget.overflow,
      softWrap: widget.softWrap,
    );

    if (!widget.selectable) return text;
    return SelectionArea(child: text);
  }
}

enum _SpanGestureKind { tap, longPress }

class _SpanGesture {
  _SpanGesture(this.kind) {
    recognizer = switch (kind) {
      _SpanGestureKind.tap => TapGestureRecognizer()..onTap = _handleTap,
      _SpanGestureKind.longPress =>
        LongPressGestureRecognizer()..onLongPress = _handleLongPress,
    };
  }

  final _SpanGestureKind kind;
  late final GestureRecognizer recognizer;

  VoidCallback? _handler;
  bool _haptics = true;

  void bind(VoidCallback? handler, {required bool haptics}) {
    _handler = handler;
    _haptics = haptics;
  }

  void _handleTap() {
    final handler = _handler;
    if (handler == null) return;
    if (_haptics) HapticFeedback.selectionClick();
    handler();
  }

  void _handleLongPress() {
    final handler = _handler;
    if (handler == null) return;
    if (_haptics) HapticFeedback.mediumImpact();
    handler();
  }

  void dispose() => recognizer.dispose();
}
''';

  /// Returns the generated appHeading template.
  static String appHeading() => r'''
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';

/// Visual weight of an [AppHeading] — how much of the screen the title claims.
enum AppHeadingSize { display, large, medium, small, label }

/// Color role of an [AppHeading] — the kit's four roles, plus [neutral] for the
/// default `onSurface` (a heading is structure, not accent) and [muted] for the
/// group label that should stay in the background.
enum AppHeadingVariant { primary, secondary, tertiary, danger, neutral, muted }

/// Where the heading sits in the width it is given.
enum AppHeadingAlign { start, center, end }

typedef _HeadingSizeConfig = ({
  FontWeight weight,
  double letterSpacing,
  bool uppercase,
});

/// The title before a thing — a page, a list, a settings group, a form block.
class AppHeading extends StatelessWidget {
  const AppHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.size = AppHeadingSize.medium,
    this.variant = AppHeadingVariant.neutral,
    this.align = AppHeadingAlign.start,
    this.icon,
    this.trailing,
    this.color,
    this.subtitleColor,
    this.weight,
    this.uppercase,
    this.maxLines,
    this.divider = false,
    this.padding = const EdgeInsets.symmetric(vertical: AppDesign.space8),
  });

  final String title;

  /// Supporting line under the title.
  final String? subtitle;

  final AppHeadingSize size;
  final AppHeadingVariant variant;

  /// The heading takes the full width it is offered, so
  /// [AppHeadingAlign.center] and [AppHeadingAlign.end] always have room to
  /// act.
  final AppHeadingAlign align;

  /// Leading icon, sized to the title and painted its color.
  final IconData? icon;

  /// Anything that belongs on the heading's right edge — an [AppIconButton], a
  /// tag, a count.
  final Widget? trailing;

  /// Overrides [variant]'s color — the escape hatch for a tint the variant
  /// vocabulary doesn't name.
  final Color? color;

  /// Overrides the subtitle's `onSurfaceVariant`.
  final Color? subtitleColor;

  /// Overrides [size]'s weight.
  final FontWeight? weight;

  /// Null follows [size]: only [AppHeadingSize.label] capitalizes.
  final bool? uppercase;

  /// Lines the title may take before it ellipsizes.
  final int? maxLines;

  /// Draws a hairline rule under the heading — the settings-page way of marking
  /// where a group starts.
  final bool divider;

  final EdgeInsetsGeometry padding;

  static const double _capsLetterSpacing = 0.8;

  static const double _iconScale = 1.15;

  _HeadingSizeConfig _sizeConfig() => switch (size) {
    AppHeadingSize.display => (
      weight: FontWeight.w700,
      letterSpacing: -0.5,
      uppercase: false,
    ),
    AppHeadingSize.large => (
      weight: FontWeight.w700,
      letterSpacing: -0.25,
      uppercase: false,
    ),
    AppHeadingSize.medium => (
      weight: FontWeight.w600,
      letterSpacing: 0,
      uppercase: false,
    ),
    AppHeadingSize.small => (
      weight: FontWeight.w600,
      letterSpacing: 0,
      uppercase: false,
    ),
    AppHeadingSize.label => (
      weight: FontWeight.w600,
      letterSpacing: _capsLetterSpacing,
      uppercase: true,
    ),
  };

  TextStyle? _baseStyle(TextTheme textTheme) => switch (size) {
    AppHeadingSize.display => textTheme.headlineLarge,
    AppHeadingSize.large => textTheme.headlineMedium,
    AppHeadingSize.medium => textTheme.titleLarge,
    AppHeadingSize.small => textTheme.titleMedium,
    AppHeadingSize.label => textTheme.labelMedium,
  };

  TextStyle? _subtitleStyle(TextTheme textTheme) => switch (size) {
    AppHeadingSize.display || AppHeadingSize.large => textTheme.bodyLarge,
    AppHeadingSize.medium || AppHeadingSize.small => textTheme.bodyMedium,
    AppHeadingSize.label => textTheme.bodySmall,
  };

  Color _variantColor(ThemeData theme) => switch (variant) {
    AppHeadingVariant.primary => theme.colorScheme.primary,
    AppHeadingVariant.secondary => theme.colorScheme.secondary,
    AppHeadingVariant.tertiary => theme.colorScheme.tertiary,
    AppHeadingVariant.danger => theme.colorScheme.error,
    AppHeadingVariant.neutral => theme.colorScheme.onSurface,
    AppHeadingVariant.muted => theme.colorScheme.onSurfaceVariant,
  };

  TextAlign get _textAlign => switch (align) {
    AppHeadingAlign.start => TextAlign.start,
    AppHeadingAlign.center => TextAlign.center,
    AppHeadingAlign.end => TextAlign.end,
  };

  CrossAxisAlignment get _crossAlign => switch (align) {
    AppHeadingAlign.start => CrossAxisAlignment.start,
    AppHeadingAlign.center => CrossAxisAlignment.center,
    AppHeadingAlign.end => CrossAxisAlignment.end,
  };

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Semantics(
      header: true,
      child: Padding(
        padding: padding,
        child: SizedBox(
          width: double.infinity,
          child: _withDivider(theme, _withTrailing(_titleAndSubtitle(theme))),
        ),
      ),
    );
  }

  Widget _withTrailing(Widget content) => trailing == null
      ? content
      : Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: content),
            const SizedBox(width: AppDesign.space8),
            trailing!,
          ],
        );

  Widget _withDivider(ThemeData theme, Widget content) => !divider
      ? content
      : Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            content,
            const SizedBox(height: AppDesign.space8),
            Divider(
              height: 1,
              thickness: 1,
              color: theme.colorScheme.outlineVariant,
            ),
          ],
        );

  Widget _titleAndSubtitle(ThemeData theme) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: _crossAlign,
    children: [
      _titleLine(theme),
      if (subtitle != null) ...[
        const SizedBox(height: AppDesign.space4),
        Text(
          subtitle!,
          textAlign: _textAlign,
          style: (_subtitleStyle(theme.textTheme) ?? const TextStyle())
              .copyWith(
                color: subtitleColor ?? theme.colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    ],
  );

  Widget _titleLine(ThemeData theme) {
    final style = _titleStyle(theme);
    final titleText = Text(
      _isUppercase ? title.toUpperCase() : title,
      textAlign: _textAlign,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      style: style,
    );
    if (icon == null) return titleText;

    final fontSize = style.fontSize ?? AppDesign.fontSize16;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: fontSize * _iconScale, color: style.color),
        const SizedBox(width: AppDesign.space8),
        Flexible(child: titleText),
      ],
    );
  }

  bool get _isUppercase => uppercase ?? _sizeConfig().uppercase;

  TextStyle _titleStyle(ThemeData theme) {
    final config = _sizeConfig();
    return (_baseStyle(theme.textTheme) ?? const TextStyle()).copyWith(
      color: color ?? _variantColor(theme),
      fontWeight: weight ?? config.weight,
      letterSpacing: _isUppercase && config.letterSpacing < _capsLetterSpacing
          ? _capsLetterSpacing
          : config.letterSpacing,
    );
  }
}
''';
}
