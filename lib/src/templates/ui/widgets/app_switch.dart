/// Returns the generated appSwitch template.
String appSwitchTemplate() => r'''
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import './app_input_style.dart';

/// An on/off toggle for settings rows.
class AppSwitch extends StatelessWidget {
  const AppSwitch({
    super.key,
    required this.value,
    this.onChanged,
    this.variant,
    this.readOnly = false,
  });

  final bool value;

  /// Leave it out — or pass null — to render the switch disabled.
  final ValueChanged<bool>? onChanged;

  final AppVariant? variant;

  /// Shows the state at full strength but refuses to change it — see
  /// [ReadOnlyGate].
  final bool readOnly;

  bool get _live => onChanged != null || readOnly;

  @override
  Widget build(BuildContext context) {
    final accent = AppInputStyle.accentOrNull(context, variant);
    return ReadOnlyGate(
      readOnly: readOnly,
      child: Switch(
        value: value,
        activeTrackColor: accent,
        activeThumbColor: AppInputStyle.onAccentOrNull(context, variant),
        onChanged: _live
            ? (isOn) {
                HapticFeedback.selectionClick();
                onChanged?.call(isOn);
              }
            : null,
      ),
    );
  }
}
''';
