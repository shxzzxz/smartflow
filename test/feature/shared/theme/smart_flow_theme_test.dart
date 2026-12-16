import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/shared/app_settings_store.dart';
import 'package:smartflow/design_system/theme/app_appearance_theme.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/theme/app_theme_extension.dart';

import 'package:smartflow/design_system/theme/app_chrome_theme.dart';
import 'package:smartflow/design_system/token/appearance.dart';
import 'package:smartflow/feature/shared/theme/finance_theme.dart';
import 'package:smartflow/feature/shared/theme/smart_flow_theme.dart';

void main() {
  test('legacy appearance overrides resolve against each surface token', () {
    final legacy = AppAppearanceSettings.fromJson({
      'primaryColor': 0xFF9254DE,
      'backgroundStyle': 'unknown',
      'gradientRange': 0.1,
      'navigationGlass': {'blurSigma': 90, 'backgroundOpacity': 0},
      'headerBackgroundGlass': {'saturation': 9},
      'headerControlGlass': {'shadowOpacity': 0.8},
    });
    for (final buildTheme in [SmartFlowTheme.light, SmartFlowTheme.dark]) {
      final theme = buildTheme(appearance: legacy);
      final background = theme.extension<AppAppearanceTheme>()!;
      final chrome = theme.extension<AppChromeTheme>()!;
      const defaults = AppChromeTheme.defaults;
      expect(buildTheme().colorScheme.primary, const Color(0xFF1677FF));
      expect(background.gradientColor, const Color(0xFF9254DE));
      expect(background.backgroundStyle, AppPageBackgroundStyle.multiGlow);
      expect(background.gradientRange, AppAppearanceTokens.minGradientRange);
      expect(chrome.usesGlassHeader, isTrue);
      expect(
        chrome.navigationGlass.blurSigma,
        AppAppearanceTokens.maxGlassBlur,
      );
      expect(chrome.navigationGlass.backgroundOpacity, 0);
      expect(
        chrome.navigationGlass.saturation,
        defaults.navigationGlass.saturation,
      );
      expect(
        chrome.headerBackgroundGlass.saturation,
        AppAppearanceTokens.maxGlassSaturation,
      );
      expect(
        chrome.headerBackgroundGlass.blurSigma,
        defaults.headerBackgroundGlass.blurSigma,
      );
      expect(
        chrome.headerControlGlass.shadowOpacity,
        AppAppearanceTokens.maxGlassShadowOpacity,
      );
      expect(
        chrome.headerControlGlass.blurSigma,
        defaults.headerControlGlass.blurSigma,
      );
    }
  });

  test('financial choices do not alter other financial or state colors', () {
    const appearance = AppAppearanceSettings(
      primaryColor: 0xFFE7AE47,
      backgroundSeedColor: 0xFFE7AE47,
      incomeColor: 0xFF9254DE,
      expenseColor: 0xFF1976D2,
      gradientDepth: 0.8,
      gradientRange: 0.9,
    );
    for (final brightness in Brightness.values) {
      final baseline = brightness == Brightness.light
          ? SmartFlowTheme.light()
          : SmartFlowTheme.dark();
      final selected = brightness == Brightness.light
          ? SmartFlowTheme.light(appearance: appearance)
          : SmartFlowTheme.dark(appearance: appearance);
      final original = baseline.extension<FinanceTheme>()!;
      final finance = selected.extension<FinanceTheme>()!;
      expect(finance.income, isNot(original.income));
      expect(finance.expense, isNot(original.expense));
      expect(finance.asset, original.asset);
      expect(finance.liability, original.liability);
      expect(finance.equity, original.equity);
      final palette = selected.extension<AppThemeExtension>()!;
      final defaults = baseline.extension<AppThemeExtension>()!;
      expect(palette.success, defaults.success);
      expect(palette.warning, defaults.warning);
      expect(palette.danger, defaults.danger);
      expect(palette.info, defaults.info);
      expect(palette.chart1, defaults.chart1);
      expect(palette.chart2, defaults.chart2);
      expect(palette.chartOther, defaults.chartOther);
      expect(finance.transfer, original.transfer);
      final background = selected.extension<AppAppearanceTheme>()!;
      expect(background.gradientColor, const Color(0xFFE7AE47));
      expect(background.gradientDepth, 0.8);
      expect(background.gradientRange, 0.9);
    }
  });

  test(
    'pale finance colors stay readable without replacing the theme seed',
    () {
      const appearance = AppAppearanceSettings(
        primaryColor: 0xFFFFFFFF,
        backgroundSeedColor: 0xFFFFFFFF,
        incomeColor: 0xFFFFFFFF,
        expenseColor: 0xFFFFF0F0,
      );
      final theme = SmartFlowTheme.light(appearance: appearance);
      final finance = theme.extension<FinanceTheme>()!;
      for (final color in [finance.income, finance.expense]) {
        final contrast = (1 + 0.05) / (color.computeLuminance() + 0.05);
        expect(contrast, greaterThanOrEqualTo(4.5));
      }
      expect(theme.colorScheme.primary, const Color(0xFFFFFFFF));
      expect(theme.colorScheme.onPrimary, const Color(0xFF101827));
      expect(
        theme.extension<AppAppearanceTheme>()!.gradientColor,
        const Color(0xFFFFFFFF),
      );
    },
  );

  test('legacy colors and defaults resolve identically in both modes', () {
    final legacy = AppAppearanceSettings.fromJson({
      'incomeColor': 0xFF00B85C,
      'expenseColor': 0xFFFF2B2B,
    });
    for (final buildTheme in [SmartFlowTheme.light, SmartFlowTheme.dark]) {
      final defaults = buildTheme().extension<FinanceTheme>()!;
      final saved = buildTheme(appearance: legacy).extension<FinanceTheme>()!;
      expect(saved.income, defaults.income);
      expect(saved.expense, defaults.expense);
    }
    expect(AppTheme.light().extension<FinanceTheme>(), isNull);
    expect(AppTheme.dark().extension<FinanceTheme>(), isNull);
  });

  test(
    'theme transitions interpolate local finance overrides alongside app extensions',
    () {
      final light = SmartFlowTheme.light();
      final dark = SmartFlowTheme.dark();
      final from = light.extension<FinanceTheme>()!;
      final to = dark.extension<FinanceTheme>()!.copyWith(
        income: Colors.purple,
      );
      final local = dark.copyWith(extensions: [...dark.extensions.values, to]);
      final halfway = ThemeData.lerp(light, local, 0.5);
      final finance = halfway.extension<FinanceTheme>()!;
      expect(dark.extension<FinanceTheme>()!.income, isNot(to.income));
      expect(finance.income, Color.lerp(from.income, to.income, 0.5));
      expect(finance.expense, Color.lerp(from.expense, to.expense, 0.5));
      expect(finance.transfer, Color.lerp(from.transfer, to.transfer, 0.5));
      expect(finance.asset, Color.lerp(from.asset, to.asset, 0.5));
      expect(finance.liability, Color.lerp(from.liability, to.liability, 0.5));
      expect(finance.equity, Color.lerp(from.equity, to.equity, 0.5));
      expect(halfway.extension<AppThemeExtension>(), isNotNull);
      expect(halfway.extension<AppAppearanceTheme>(), isNotNull);
      expect(halfway.extension<AppChromeTheme>(), isNotNull);
    },
  );
}
