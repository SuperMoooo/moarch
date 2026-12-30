/// Returns the generated appInputStyle template.
String appInputStyleTemplate() => r'''
import 'package:material_ui/material_ui.dart';

import './app_input_config.dart';
import '../../../core/constants/app_design.dart';
import '../../../core/utils/extensions.dart';

export './app_input_config.dart';

/// Resolves [AppVariant] + [AppInputType] into an [InputDecoration].
class AppInputStyle {
  const AppInputStyle._();

  /// The app-wide input config.
  static AppInputConfig get config => AppInputConfig.defaults;

  /// The field's variant, else [AppInputConfig.variant].
  static AppVariant? variantOf(AppVariant? variant) =>
      variant ?? config.variant;

  /// The variant's color, or null to leave the slot to the theme.
  static Color? accentOrNull(BuildContext context, AppVariant? variant) =>
      AppAccent.orNull(context, variantOf(variant));

  /// The variant's color, else [ColorScheme.primary].
  static Color accentOf(BuildContext context, AppVariant? variant) =>
      AppAccent.of(context, variantOf(variant));

  /// The color that reads on top of [accentOf] (a checked box's glyph, a
  /// selected segment's label).
  static Color onAccentOf(BuildContext context, AppVariant? variant) =>
      AppAccent.onOf(context, variantOf(variant));

  /// [onAccentOf], or null when no variant is in play.
  static Color? onAccentOrNull(BuildContext context, AppVariant? variant) =>
      AppAccent.onOrNull(context, variantOf(variant));

  /// A field's trailing icon color: the variant's, else the theme's suffix
  /// color.
  static Color? suffixIconColorOf(BuildContext context, AppVariant? variant) =>
      accentOrNull(context, variant) ??
      context.theme.inputDecorationTheme.suffixIconColor;

  /// Font, icon and padding metrics for a size.
  static InputSizeConfig configOf(AppSize? size) =>
      config.metricsOf(size ?? config.size);

  /// Style for the text the user types.
  static TextStyle? textStyle(BuildContext context, {AppSize? size}) => context
      .theme
      .textTheme
      .bodyMedium
      ?.copyWith(fontSize: configOf(size).fontSize);

  /// Style for a field's value.
  static TextStyle? valueStyle(
    BuildContext context, {
    AppSize? size,
    AppVariant? variant,
    bool enabled = true,
  }) {
    final accent = accentOrNull(context, variant);
    return textStyle(context, size: size)?.copyWith(
      color: enabled
          ? accent
          : context.colorScheme.onSurface.withValues(
              alpha: config.disabledOpacity,
            ),
      fontWeight: accent == null ? null : FontWeight.bold,
    );
  }

  /// [TextAlign] as an [AlignmentGeometry], for widgets that align a child box
  /// rather than a run of text — the dropdown's items and hint.
  static AlignmentGeometry alignmentOf(TextAlign textAlign) =>
      switch (textAlign) {
        TextAlign.center => Alignment.center,
        TextAlign.right || TextAlign.end => AlignmentDirectional.centerEnd,
        _ => AlignmentDirectional.centerStart,
      };

  /// The label with its required marker, for the in-field label modes.
  static String? markedLabel(String? label, {bool required = false}) {
    if (label == null) return null;
    return required && config.showRequiredMarker
        ? '$label${config.requiredMarker}'
        : label;
  }

  /// How a validation message is drawn.
  static TextStyle? errorStyle(BuildContext context) =>
      context.textTheme.bodySmall?.copyWith(color: context.colorScheme.error);

  /// A field's validation message, aligned with the field's left edge instead
  /// of its `contentPadding`.
  static Widget decorationError(
    BuildContext context,
    String errorText, {
    AppInputType? type,
  }) {
    final indent = _subtextIndentOf(type ?? config.type);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return Transform.translate(
      offset: Offset(isRtl ? indent : -indent, 0),
      child: Text(errorText, style: errorStyle(context)),
    );
  }

  /// [decorationError] for a message that may be absent — what a hand-built
  /// [FormField] hands straight to [InputDecoration.error].
  static Widget? decorationErrorOrNull(
    BuildContext context,
    String? errorText, {
    AppInputType? type,
  }) => errorText == null
      ? null
      : decorationError(context, errorText, type: type);

  static double _subtextIndentOf(AppInputType type) =>
      type == AppInputType.underline
      ? 0
      : AppDesign.space12 + _outlineGapPadding;

  static const double _outlineGapPadding = 4;

  static bool _isFilled(AppInputType type) => type == AppInputType.filled;

  /// The corners of a field, for one that draws its own box.
  static BorderRadius radiusOf({AppInputType? type, AppShape? shape}) =>
      (type ?? config.type) == AppInputType.underline
      ? BorderRadius.zero
      : (shape ?? config.shape).radius();

  static Color _themedBorderColor(InputBorder? border, Color fallback) {
    final side = border?.borderSide;
    if (side == null || side.style == BorderStyle.none) return fallback;
    return side.color;
  }

  static InputBorder _border(
    AppInputType type,
    AppShape shape,
    Color color,
    double width, {
    bool labelInside = false,
  }) {
    final side = BorderSide(color: color, width: width);
    if (type == AppInputType.underline) {
      return UnderlineInputBorder(borderSide: side);
    }
    final radius = radiusOf(type: type, shape: shape);
    return labelInside
        ? _LabelInsideBorder(borderRadius: radius, borderSide: side)
        : OutlineInputBorder(borderRadius: radius, borderSide: side);
  }

  /// Builds the decoration for an input.
  static InputDecoration decoration(
    BuildContext context, {
    AppVariant? variant,
    AppInputType? type,
    AppShape? shape,
    AppSize? size,
    String? label,
    AppInputLabelMode? labelMode,
    bool required = false,
    String? hint,
    Widget? prefixIcon,
    Widget? suffixIcon,
    bool enabled = true,
    bool? showCounter,
    bool alignLabelWithHint = false,
  }) {
    final theme = context.theme;
    final decorationTheme = theme.inputDecorationTheme;
    final resolvedType = type ?? config.type;
    final sizeConfig = configOf(size ?? config.size);
    final accent = accentOrNull(context, variant);
    final isFilled = _isFilled(resolvedType);

    final isLabelFloating =
        (labelMode ?? config.labelMode) == AppInputLabelMode.floating;
    final isLabelPlaceholder =
        (labelMode ?? config.labelMode) == AppInputLabelMode.placeholder;
    final markedLabelText = markedLabel(label, required: required);

    final errorColor = theme.colorScheme.error;
    final idleColor = _idleBorderColor(theme, accent, isFilled: isFilled);
    final disabledColor = theme.colorScheme.onSurface.withValues(
      alpha: config.disabledOpacity / 2,
    );
    final hintColor = accent?.withValues(alpha: config.hintOpacity);

    InputBorder border(Color color, double width) => _border(
      resolvedType,
      shape ?? config.shape,
      color,
      width,
      labelInside: isFilled && isLabelFloating,
    );

    return InputDecoration(
      labelText: isLabelFloating ? markedLabelText : null,
      floatingLabelBehavior: config.floatingLabelBehavior,
      alignLabelWithHint: alignLabelWithHint,
      hintText: isLabelPlaceholder ? (hint ?? markedLabelText) : hint,
      prefixIcon: _sizedIcon(prefixIcon, sizeConfig.iconSize),
      suffixIcon: _sizedIcon(suffixIcon, sizeConfig.iconSize),
      enabled: enabled,
      filled: isFilled,
      fillColor: isFilled ? _fillColor(theme, accent) : Colors.transparent,
      border: border(idleColor, config.idleBorderWidth),
      enabledBorder: border(idleColor, config.idleBorderWidth),
      focusedBorder: border(
        _focusedBorderColor(theme, accent),
        config.focusedBorderWidth,
      ),
      disabledBorder: border(disabledColor, config.idleBorderWidth),
      errorBorder: border(errorColor, config.idleBorderWidth),
      focusedErrorBorder: border(errorColor, config.focusedBorderWidth),
      prefixIconColor: enabled ? accent : disabledColor,
      suffixIconColor: enabled ? accent : disabledColor,
      labelStyle: (decorationTheme.labelStyle ?? theme.textTheme.bodyMedium)
          ?.copyWith(
            color: enabled ? hintColor : disabledColor,
            fontSize: sizeConfig.fontSize,
          ),
      floatingLabelStyle:
          (decorationTheme.floatingLabelStyle ?? theme.textTheme.bodyMedium)
              ?.copyWith(color: enabled ? accent : disabledColor),
      hintStyle: (decorationTheme.hintStyle ?? theme.textTheme.bodyMedium)
          ?.copyWith(color: hintColor, fontSize: sizeConfig.fontSize),
      counterText: (showCounter ?? config.showCounter) ? null : '',
      contentPadding: EdgeInsets.symmetric(
        vertical: sizeConfig.verticalPadding,
        horizontal: resolvedType == AppInputType.underline
            ? 0
            : AppDesign.space12,
      ),
    );
  }

  static Widget? _sizedIcon(Widget? icon, double iconSize) => icon == null
      ? null
      : IconTheme.merge(
          data: IconThemeData(size: iconSize),
          child: icon,
        );

  static Color _idleBorderColor(
    ThemeData theme,
    Color? accent, {
    required bool isFilled,
  }) {
    if (isFilled) return Colors.transparent;
    if (accent != null) {
      return accent.withValues(alpha: config.idleBorderOpacity);
    }
    final decorationTheme = theme.inputDecorationTheme;
    return _themedBorderColor(
      decorationTheme.enabledBorder ?? decorationTheme.border,
      theme.colorScheme.outline,
    );
  }

  static Color _focusedBorderColor(ThemeData theme, Color? accent) =>
      accent ??
      _themedBorderColor(
        theme.inputDecorationTheme.focusedBorder,
        theme.colorScheme.primary,
      );

  static Color _fillColor(ThemeData theme, Color? accent) {
    final baseFill =
        theme.inputDecorationTheme.fillColor ?? theme.colorScheme.surface;
    if (accent == null) return baseFill;
    return Color.alphaBlend(
      accent.withValues(alpha: config.fillOpacity),
      baseFill,
    );
  }
}

class _LabelInsideBorder extends OutlineInputBorder {
  const _LabelInsideBorder({super.borderRadius, super.borderSide});

  @override
  bool get isOutline => false;

  // Material restyles the border through these, and each would hand back a plain outline that cuts a gap for the label.
  @override
  _LabelInsideBorder copyWith({
    BorderSide? borderSide,
    BorderRadius? borderRadius,
    double? gapPadding,
  }) => _LabelInsideBorder(
    borderSide: borderSide ?? this.borderSide,
    borderRadius: borderRadius ?? this.borderRadius,
  );

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) =>
      _keep(super.lerpFrom(a, t));

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) => _keep(super.lerpTo(b, t));

  ShapeBorder? _keep(ShapeBorder? border) => border is OutlineInputBorder
      ? copyWith(
          borderSide: border.borderSide,
          borderRadius: border.borderRadius,
        )
      : border;

  /// Drops the label's gap, which Material measures for any labeled border.
  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0.0,
    double gapPercentage = 0.0,
    TextDirection? textDirection,
  }) => super.paint(canvas, rect, textDirection: textDirection);
}

/// Renders [child] as it looks when live, but inert: read-only, not disabled.
class ReadOnlyGate extends StatelessWidget {
  const ReadOnlyGate({super.key, required this.readOnly, required this.child});

  final bool readOnly;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!readOnly) return child;
    return Semantics(
      readOnly: true,
      child: ExcludeFocus(child: IgnorePointer(child: child)),
    );
  }
}
''';
