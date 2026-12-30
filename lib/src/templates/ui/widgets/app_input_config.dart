/// Returns the generated appInputConfig template.
String appInputConfigTemplate() => r'''
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_design.dart';
import '../../../core/constants/app_texts.dart';
import '../app_variants.dart';

export '../app_variants.dart';

/// Fill treatment of an input.
enum AppInputType { filled, outlined, underline }

/// Where a field's label goes.
enum AppInputLabelMode { above, floating, placeholder, none }

/// Font, icon and padding metrics for one [AppSize].
typedef InputSizeConfig = ({
  double fontSize,
  double iconSize,
  double verticalPadding,
});

/// The input family's look and behaviour.
class AppInputConfig {
  const AppInputConfig({
    this.labelMode = AppInputLabelMode.above,
    this.variant,
    this.type = AppInputType.filled,
    this.shape = AppShape.rounded,
    this.size = AppSize.medium,
    this.showRequiredMarker = true,
    this.requiredMarker = ' *',
    this._requiredMessage,
    this.labelGap = AppDesign.space8,
    this.floatingLabelBehavior = FloatingLabelBehavior.auto,
    this.showCounter = false,
    this.autovalidateMode,
    this.searchableThreshold = 30,
    this.idleBorderWidth = 1,
    this.focusedBorderWidth = 1.5,
    this.idleBorderOpacity = AppDesign.borderOpacity,
    this.fillOpacity = 0.06,
    this.disabledOpacity = AppDesign.disabledOpacity,
    this.hintOpacity = 0.35,
    this.smallMetrics = const (
      fontSize: AppDesign.fontSize14,
      iconSize: AppDesign.iconSmall,
      verticalPadding: AppDesign.space8,
    ),
    this.mediumMetrics = const (
      fontSize: AppDesign.fontSize16,
      iconSize: AppDesign.iconMedium,
      verticalPadding: (AppDesign.touchTarget - AppDesign.fontSize16) / 2,
    ),
    this.largeMetrics = const (
      fontSize: AppDesign.fontSize28,
      iconSize: AppDesign.iconLarge,
      verticalPadding: AppDesign.space16,
    ),
  });

  /// The config every input falls back to.
  static AppInputConfig defaults = const AppInputConfig();

  /// Where labels go by default.
  final AppInputLabelMode labelMode;

  /// Whether a `required: true` field is marked at all.
  final bool showRequiredMarker;

  /// What marks a required field — `' *'`, `' (required)'`, anything.
  final String requiredMarker;

  /// The message a required field shows when left empty.
  String get requiredMessage =>
      _requiredMessage ?? AppTexts.current.requiredField;
  final String? _requiredMessage;

  /// Space between an [AppInputLabelMode.above] label and its field.
  final double labelGap;

  /// How an [AppInputLabelMode.floating] label floats.
  final FloatingLabelBehavior floatingLabelBehavior;

  /// The color role inputs take when the call site names none.
  final AppVariant? variant;

  final AppInputType type;
  final AppShape shape;
  final AppSize size;

  /// Whether a field with a `maxLength` shows its counter.
  final bool showCounter;

  /// When fields validate themselves.
  final AutovalidateMode? autovalidateMode;

  /// How many options an [AppDropdownInput] shows in a menu before switching to
  /// a searchable sheet.
  final int searchableThreshold;

  final double idleBorderWidth;
  final double focusedBorderWidth;

  /// How visible a resting border is, as a fraction of the variant color.
  final double idleBorderOpacity;

  /// How much of the variant color tints a filled input's background, blended
  /// into `inputDecorationTheme.fillColor`.
  final double fillOpacity;

  final double disabledOpacity;
  final double hintOpacity;

  final InputSizeConfig smallMetrics;
  final InputSizeConfig mediumMetrics;
  final InputSizeConfig largeMetrics;

  /// The metrics behind one [AppSize].
  InputSizeConfig metricsOf(AppSize size) => switch (size) {
    AppSize.small => smallMetrics,
    AppSize.medium => mediumMetrics,
    AppSize.large => largeMetrics,
  };

  AppInputConfig copyWith({
    AppInputLabelMode? labelMode,
    AppVariant? variant,
    AppInputType? type,
    AppShape? shape,
    AppSize? size,
    bool? showRequiredMarker,
    String? requiredMarker,
    String? requiredMessage,
    double? labelGap,
    FloatingLabelBehavior? floatingLabelBehavior,
    bool? showCounter,
    AutovalidateMode? autovalidateMode,
    int? searchableThreshold,
    double? idleBorderWidth,
    double? focusedBorderWidth,
    double? idleBorderOpacity,
    double? fillOpacity,
    double? disabledOpacity,
    double? hintOpacity,
    InputSizeConfig? smallMetrics,
    InputSizeConfig? mediumMetrics,
    InputSizeConfig? largeMetrics,
  }) {
    return AppInputConfig(
      labelMode: labelMode ?? this.labelMode,
      variant: variant ?? this.variant,
      type: type ?? this.type,
      shape: shape ?? this.shape,
      size: size ?? this.size,
      showRequiredMarker: showRequiredMarker ?? this.showRequiredMarker,
      requiredMarker: requiredMarker ?? this.requiredMarker,
      requiredMessage: requiredMessage ?? _requiredMessage,
      labelGap: labelGap ?? this.labelGap,
      floatingLabelBehavior:
          floatingLabelBehavior ?? this.floatingLabelBehavior,
      showCounter: showCounter ?? this.showCounter,
      autovalidateMode: autovalidateMode ?? this.autovalidateMode,
      searchableThreshold: searchableThreshold ?? this.searchableThreshold,
      idleBorderWidth: idleBorderWidth ?? this.idleBorderWidth,
      focusedBorderWidth: focusedBorderWidth ?? this.focusedBorderWidth,
      idleBorderOpacity: idleBorderOpacity ?? this.idleBorderOpacity,
      fillOpacity: fillOpacity ?? this.fillOpacity,
      disabledOpacity: disabledOpacity ?? this.disabledOpacity,
      hintOpacity: hintOpacity ?? this.hintOpacity,
      smallMetrics: smallMetrics ?? this.smallMetrics,
      mediumMetrics: mediumMetrics ?? this.mediumMetrics,
      largeMetrics: largeMetrics ?? this.largeMetrics,
    );
  }
}
''';
