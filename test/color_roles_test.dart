import 'dart:math' as math;

import 'package:moarch/src/templates/bloc/app_templates.dart' as bloc;
import 'package:moarch/src/templates/config/config_templates.dart';
import 'package:moarch/src/templates/core/core_templates.dart';
import 'package:moarch/src/templates/ui/content_templates.dart';
import 'package:moarch/src/templates/riverpod/app_templates.dart' as riverpod;
import 'package:moarch/src/templates/ui/shared_templates.dart';
import 'package:moarch/src/templates/ui/text_templates.dart';
import 'package:moarch/src/utils/widget_catalog.dart';
import 'package:test/test.dart';

/// The `0xAARRGGBB` value [AppDesign] gives [token].
int _color(String constants, String token) {
  final match = RegExp(
    'Color $token\\s*=\\s*Color\\(0x([0-9A-Fa-f]{8})\\)',
  ).firstMatch(constants);
  expect(match, isNotNull, reason: '$token is not a Color literal');
  return int.parse(match![1]!, radix: 16);
}

double _channel(int c) {
  final s = c / 255;
  return s <= 0.03928
      ? s / 12.92
      : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
}

double _luminance(int argb) =>
    0.2126 * _channel((argb >> 16) & 0xFF) +
    0.7152 * _channel((argb >> 8) & 0xFF) +
    0.0722 * _channel(argb & 0xFF);

/// [fg] at [alpha] over [bg], opaque.
int _blend(int fg, int bg, double alpha) {
  int mix(int shift) =>
      (((fg >> shift) & 0xFF) * alpha + ((bg >> shift) & 0xFF) * (1 - alpha))
          .round();
  return 0xFF000000 | (mix(16) << 16) | (mix(8) << 8) | mix(0);
}

/// WCAG contrast ratio of two opaque colors.
double _contrast(int a, int b) {
  final la = _luminance(a), lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

const _white = 0xFFFFFFFF;

void main() {
  group('AppDesign color roles', () {
    test('declares what reads on each accent, and a quieter text tone', () {
      final light = CoreTemplates.appDesign();
      for (final role in [
        'onPrimary',
        'onSecondary',
        'onTertiary',
        'onSurfaceMuted',
      ]) {
        expect(light, contains('static const Color $role '));
      }
      // On-accent colors default to the old behavior until a team sets them.
      expect(light, contains('static const Color onPrimary = surface;'));
    });

    test('the dark half declares the same roles', () {
      final dark = CoreTemplates.appDesign(withDark: true);
      for (final role in [
        'onPrimaryDark',
        'onSecondaryDark',
        'onTertiaryDark',
        'onSurfaceMutedDark',
      ]) {
        expect(dark, contains('static const Color $role '));
      }
    });

    test('names the pairs to check', () {
      final light = CoreTemplates.appDesign();
      expect(light, contains('onPrimary on primary'));
    });

    test('status colors pass AA as text on white and on their own tint', () {
      // AppTag and AppBanner paint the color as text over a 12% tint of it.
      final light = CoreTemplates.appDesign();
      for (final token in ['success', 'warning', 'info', 'error']) {
        final color = _color(light, token);
        expect(
          _contrast(color, _white),
          greaterThanOrEqualTo(4.5),
          reason: '$token on white',
        );
        expect(
          _contrast(color, _blend(color, _white, 0.12)),
          greaterThanOrEqualTo(4.5),
          reason: '$token on its tint',
        );
      }
    });

    test('light text tones pass AA on every light surface', () {
      final light = CoreTemplates.appDesign();
      for (final text in ['onSurface', 'onSurfaceMuted']) {
        for (final surface in [
          'surface',
          'surfaceContainerLowest',
          'surfaceContainerLow',
          'surfaceContainerHighest',
        ]) {
          expect(
            _contrast(_color(light, text), _color(light, surface)),
            greaterThanOrEqualTo(4.5),
            reason: '$text on $surface',
          );
        }
      }
    });

    test('dark text tones pass AA on every dark surface', () {
      final dark = CoreTemplates.appDesign(withDark: true);
      for (final text in ['onSurfaceDark', 'onSurfaceMutedDark']) {
        for (final surface in [
          'surfaceDark',
          'surfaceContainerLowestDark',
          'surfaceContainerLowDark',
          'surfaceContainerHighestDark',
        ]) {
          expect(
            _contrast(_color(dark, text), _color(dark, surface)),
            greaterThanOrEqualTo(4.5),
            reason: '$text on $surface',
          );
        }
      }
    });
  });

  group('AppTheme', () {
    for (final dark in [false, true]) {
      final s = dark ? 'Dark' : '';
      final theme = ConfigTemplates.appTheme(withDark: dark);
      // The getter under test, so a light assertion is not met by the dark one.
      final half = dark ? theme.substring(theme.indexOf('get dark')) : theme;

      group(dark ? 'dark' : 'light', () {
        test('maps the on-accent and muted roles into the ColorScheme', () {
          expect(half, contains('onPrimary: AppDesign.onPrimary$s,'));
          expect(half, contains('onSecondary: AppDesign.onSecondary$s,'));
          expect(half, contains('onTertiary: AppDesign.onTertiary$s,'));
          expect(
            half,
            contains('onSurfaceVariant: AppDesign.onSurfaceMuted$s,'),
          );
        });

        test('puts text on the accent in onPrimary, never in a literal', () {
          expect(half, isNot(contains('Colors.white')));
          expect(half, contains('foregroundColor: colors.onPrimary,'));
          expect(
            half,
            contains('checkColor: WidgetStatePropertyAll(colors.onPrimary)'),
          );
        });

        test('keeps the accent off resting inputs and on focus', () {
          expect(half, contains('prefixIconColor: colors.onSurfaceVariant,'));
          expect(half, contains('primary: AppDesign.primary$s,'));
          expect(
            half,
            contains(
              'focusedBorder: '
              'border(BorderSide(color: colors.primary, width: 1.5)),',
            ),
          );
          expect(half, contains('    outline: AppDesign.outline$s,\n'));
          expect(half, contains(': outline,\n'));
          expect(half, contains('side: WidgetStateBorderSide.resolveWith('));
        });

        test('greys out a disabled checkbox and switch', () {
          final checkbox = half.substring(
            half.indexOf('CheckboxThemeData _checkboxTheme('),
            half.indexOf('RadioThemeData _radioTheme('),
          );
          final switches = half.substring(
            half.indexOf('SwitchThemeData _switchTheme('),
            half.indexOf('DatePickerThemeData _datePickerTheme('),
          );
          expect(
            CoreTemplates.appDesign(),
            contains('double disabledOpacity = 0.38;'),
          );
          for (final theme in [checkbox, switches]) {
            expect(theme, contains('WidgetState.disabled'));
            expect(theme, contains('? _disabledColor(colors)'));
          }
          expect(half, contains('onSurface: AppDesign.onSurface$s,'));
          expect(
            half,
            contains(
              '_disabledColor(ColorScheme colors) =>\n'
              '      colors.onSurface.withValues(alpha: AppDesign.disabledOpacity)',
            ),
          );
        });

        test('fills fields and segments from the highest layer', () {
          // Lowest is often the surface color itself, which leaves a filled
          // field at rest with no edge at all.
          expect(
            half,
            contains(
              'surfaceContainerHighest: AppDesign.surfaceContainerHighest$s,',
            ),
          );
          expect(half, contains('fillColor: colors.surfaceContainerHighest,'));
          final segmented = half.substring(
            half.indexOf('SegmentedButtonThemeData _segmentedButtonTheme('),
          );
          expect(segmented, contains(': colors.surfaceContainerHighest,'));
          expect(
            half,
            isNot(contains('fillColor: colors.surfaceContainerLowest')),
          );
        });

        test('writes a picked chip in onSurface, not onSecondary', () {
          final chip = half.substring(
            half.indexOf('ChipThemeData _chipTheme('),
          );
          // The theme's labelStyle replaces the chip's default outright, so
          // it has to start from a full text style.
          expect(
            chip,
            contains('labelStyle: _textTheme.labelLarge?.copyWith('),
          );
          expect(chip, contains(': colors.onSurface,'));
        });

        test('hints and unselected tabs use the muted tone, not an alpha', () {
          expect(half, isNot(contains('alpha: 0.35')));
          expect(
            half,
            contains('unselectedLabelColor: colors.onSurfaceVariant,'),
          );
        });

        test('draws control edges at 3:1 and keeps dividers visible', () {
          expect(
            half,
            contains('outline: AppDesign.outline$s.withValues(alpha: 0.5)'),
          );
          expect(
            half,
            isNot(contains('DividerThemeData(color: Colors.transparent)')),
          );
          expect(half, contains('dividerTheme: DividerThemeData('));
        });

        test('styles stock buttons like AppButton', () {
          for (final slot in [
            'filledButtonTheme',
            'elevatedButtonTheme',
            'outlinedButtonTheme',
            'textButtonTheme',
          ]) {
            expect(half, contains('$slot:'));
          }
        });

        test('a bare Icon gets Material\'s 24, not 16', () {
          expect(
            half,
            contains(
              'IconThemeData(color: outline, size: AppDesign.iconMedium),',
            ),
          );
        });

        test('the app bar sits on the scaffold surface', () {
          expect(
            half,
            contains(
              'appBarTheme: AppBarTheme(\n'
              '      backgroundColor: colors.surface,',
            ),
          );
          expect(half, contains('scaffoldBackgroundColor: colors.surface,'));
          expect(half, contains('      surface: AppDesign.surface$s,'));
        });
      });
    }
  });

  group('the kit keeps one accent', () {
    test('secondary and tertiary actions are neutral', () {
      for (final source in [
        appButtonTemplate(),
        appIconButtonTemplate(),
        appInputStyleTemplate(),
        TextTemplates.appTextButton(),
      ]) {
        expect(source, isNot(contains('colorScheme.secondary')));
        expect(source, isNot(contains('colorScheme.tertiary')));
      }
    });

    test(
      'AppButton turns a filled secondary tonal and a tertiary outlined',
      () {
        final button = appButtonTemplate();
        expect(button, contains('AppButtonType.filled when !_isAccented => ('));
        expect(button, contains('colorScheme.surfaceContainerHighest,'));
        expect(
          button,
          contains(
            'variant == AppVariant.tertiary && type == AppButtonType.filled',
          ),
        );
      },
    );

    test('AppButton labels come off the type scale', () {
      final button = appButtonTemplate();
      expect(button, contains('textStyle: textTheme.titleMedium,'));
      expect(button, isNot(contains('fontSize:')));
    });

    test('the empty state illustration is neutral', () {
      final empty = emptyViewTemplate();
      expect(empty, isNot(contains('colorScheme.primary')));
      expect(empty, contains('color: theme.colorScheme.onSurfaceVariant,'));
    });

    test('every kit file that reads a token imports AppDesign', () {
      // The template tests read text, so a token added without its import
      // only fails once a project is compiled.
      const variants = WidgetVariants();
      for (final spec in WidgetCatalog.all) {
        final source = WidgetCatalog.sourceFor(spec, variants);
        if (!source.contains('AppDesign.')) continue;
        expect(
          source,
          contains('core/constants/app_design.dart'),
          reason: '${spec.file} reads AppDesign without importing it',
        );
      }
    });

    test('black or white is picked by contrast, not a brightness guess', () {
      // estimateBrightnessForColor puts white on oranges and teals that black
      // reads far better on; 0.179 is where the two contrasts cross.
      final avatar = appAvatarTemplate();
      expect(avatar, contains('background.computeLuminance() > 0.179'));
      for (final source in [
        appAvatarTemplate(),
        appIconButtonTemplate(),
        appStepIndicatorTemplate(),
        TextTemplates.appTextButton(),
        ContentTemplates.appTimeline(),
      ]) {
        expect(source, isNot(contains('estimateBrightnessForColor')));
      }
    });
  });

  group('touch targets', () {
    test('AppCheckbox keeps 48dp unless a row is the target', () {
      expect(
        appCheckboxTemplate(),
        contains(': MaterialTapTargetSize.padded,'),
      );
      expect(appCheckboxLabelTemplate(), contains('dense: true,'));
    });
  });

  group('text scaling', () {
    test('follows the system up to 2x on both stacks', () {
      for (final main in [
        riverpod.AppTemplates.mainDart(),
        bloc.AppTemplates.mainDart(),
      ]) {
        expect(main, isNot(contains('maxScaleFactor: 1.3')));
        expect(main, contains('clamp(maxScaleFactor: 2)'));
      }
    });
  });
}
