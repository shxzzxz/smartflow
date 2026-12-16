import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/shared/app_settings_store.dart';
import 'package:smartflow/design_system/theme/app_appearance_theme.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';

void main() {
  test('unconfigured settings retain the current brand and page color', () {
    final theme = AppTheme.light();
    final background = theme.extension<AppAppearanceTheme>()!;
    expect(theme.colorScheme.primary, const Color(0xFF1677FF));
    expect(theme.colorScheme.surface, const Color(0xFFF6F6F6));
    expect(background.gradientDepth, 0.35);
    expect(background.gradientRange, 0.65);
    expect(background.gradientColor, const Color(0xFF1677FF));
    expect(background.backgroundStyle, AppBackgroundStyle.multiGlow);
  });

  test('theme and background colors remain independent in both themes', () {
    const appearance = AppAppearanceSettings(
      primaryColor: 0xFFFFA940,
      backgroundSeedColor: 0xFF1677FF,
      backgroundStyle: AppBackgroundStyle.singleGlow,
    );
    for (final brightness in Brightness.values) {
      ThemeData themeFor(AppAppearanceSettings value) =>
          brightness == Brightness.light
          ? AppTheme.light(appearance: value)
          : AppTheme.dark(appearance: value);
      final original = themeFor(appearance);
      final changedTheme = themeFor(
        appearance.copyWith(primaryColor: 0xFF9254DE),
      );
      final changedBackground = themeFor(
        appearance.copyWith(backgroundSeedColor: 0xFFB73831),
      );
      expect(original.colorScheme.primary, const Color(0xFFFFA940));
      expect(original.colorScheme.onPrimary, const Color(0xFF101827));
      expect(changedTheme.colorScheme.primary, const Color(0xFF9254DE));
      expect(changedTheme.colorScheme.surface, original.colorScheme.surface);
      expect(
        changedTheme.extension<AppAppearanceTheme>()!.gradientColor,
        const Color(0xFF1677FF),
      );
      expect(changedBackground.colorScheme, original.colorScheme);
      expect(
        changedBackground.extension<AppAppearanceTheme>()!.gradientColor,
        const Color(0xFFB73831),
      );
      expect(
        changedBackground.extension<AppAppearanceTheme>()!.backgroundStyle,
        AppBackgroundStyle.singleGlow,
      );
    }
  });
}
