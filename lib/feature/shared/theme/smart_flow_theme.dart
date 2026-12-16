import 'package:flutter/material.dart';
import 'package:smartflow/application/shared/app_appearance_settings.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/token/colors.dart';

import '../token/finance_colors.dart';
import 'app_appearance_values.dart';
import 'finance_theme.dart';

abstract final class SmartFlowTheme {
  static const colorChoices = [
    AppColors.brand,
    FinanceColors.income,
    FinanceColors.expense,
    FinanceColors.categorySalary,
    FinanceColors.categoryDining,
    AppColors.chart5,
    AppColors.chart6,
    AppColors.neutral10,
    AppColors.neutral99,
  ];

  /// 选色器展示原始选色，主题再按明暗模式调整可读性。
  static ({Color income, Color expense}) financeSeeds(
    AppAppearanceSettings appearance,
  ) => (
    income: appearance.incomeColor == AppAppearanceSettings.useDefaultColor
        ? FinanceColors.income
        : Color(appearance.incomeColor),
    expense: appearance.expenseColor == AppAppearanceSettings.useDefaultColor
        ? FinanceColors.expense
        : Color(appearance.expenseColor),
  );

  static ThemeData light({
    AppAppearanceSettings appearance = const AppAppearanceSettings(),
  }) => _compose(Brightness.light, appearance);

  static ThemeData dark({
    AppAppearanceSettings appearance = const AppAppearanceSettings(),
  }) => _compose(Brightness.dark, appearance);

  static ThemeData _compose(
    Brightness brightness,
    AppAppearanceSettings appearance,
  ) {
    final resolved = AppAppearanceValues.resolve(appearance);
    final buildTheme = brightness == Brightness.dark
        ? AppTheme.dark
        : AppTheme.light;
    final base = buildTheme(
      primaryColor: Color(resolved.primaryColor),
      appearance: AppAppearanceValues.background(resolved),
      chrome: AppAppearanceValues.chrome(resolved),
    );
    final seeds = financeSeeds(appearance);
    final finance = base.brightness == Brightness.dark
        ? FinanceTheme.dark(income: seeds.income, expense: seeds.expense)
        : FinanceTheme.light(income: seeds.income, expense: seeds.expense);
    return base.copyWith(extensions: [...base.extensions.values, finance]);
  }
}
