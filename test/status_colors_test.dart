import 'package:moarch/src/templates/config/config_templates.dart';
import 'package:moarch/src/templates/ui/navigation_templates.dart';
import 'package:moarch/src/templates/ui/shared_templates.dart';
import 'package:test/test.dart';

void main() {
  group('AppStatusColors', () {
    test('is a ThemeExtension with a safe fallback', () {
      final source = ConfigTemplates.appStatusColors();
      expect(
        source,
        contains(
          'class AppStatusColors extends ThemeExtension<AppStatusColors>',
        ),
      );
      expect(source, contains('theme.extension<AppStatusColors>() ?? light'));
      expect(source, contains('AppStatusColors get statusColors'));
      expect(source, contains('AppStatusColors lerp('));
    });

    test('has a dark set only with the dark palette', () {
      expect(ConfigTemplates.appStatusColors(), isNot(contains('successDark')));
      expect(
        ConfigTemplates.appStatusColors(withDark: true),
        contains('success: AppDesign.successDark'),
      );
    });

    test('is where the status widgets read their colors', () {
      for (final source in [
        SharedTemplates.appTag(),
        SharedTemplates.appBanner(),
        SharedTemplates.appToast(),
      ]) {
        expect(
          source,
          contains("import '../../../config/theme/app_status_colors.dart';"),
        );
        expect(source, isNot(contains('AppDesign.success')));
      }
    });
  });

  group('AppShadows', () {
    test('is a ThemeExtension with a safe fallback', () {
      final source = ConfigTemplates.appShadows();
      expect(
        source,
        contains('class AppShadows extends ThemeExtension<AppShadows>'),
      );
      expect(source, contains('theme.extension<AppShadows>() ?? light'));
      expect(source, contains('AppShadows get shadows'));
    });

    test('has a dark set only with the dark palette', () {
      const darkSet = 'static const dark = AppShadows(';
      expect(ConfigTemplates.appShadows(), isNot(contains(darkSet)));
      expect(ConfigTemplates.appShadows(withDark: true), contains(darkSet));
    });

    test('is where the kit reads its shadows', () {
      for (final source in [
        SharedTemplates.appCard(),
        SharedTemplates.appToast(),
        NavigationTemplates.appBottomNav(),
      ]) {
        expect(source, contains('context.shadows.'));
        expect(source, isNot(contains('BoxShadow(')));
      }
    });
  });

  test('AppTheme registers both on each theme', () {
    final light = ConfigTemplates.appTheme();
    expect(light, contains('[AppShadows.light, AppStatusColors.light]'));
    expect(light, isNot(contains('AppShadows.dark')));

    expect(
      ConfigTemplates.appTheme(withDark: true),
      contains('[AppShadows.dark, AppStatusColors.dark]'),
    );
  });
}
