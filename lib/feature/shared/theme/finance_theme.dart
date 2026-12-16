import 'package:flutter/material.dart';
import 'package:smartflow/design_system/theme/app_color_scheme.dart';

import '../token/finance_colors.dart';

@immutable
class FinanceTheme extends ThemeExtension<FinanceTheme> {
  const FinanceTheme({
    required this.income,
    required this.expense,
    required this.transfer,
    required this.asset,
    required this.liability,
    required this.equity,
  });

  factory FinanceTheme.light({
    Color income = FinanceColors.income,
    Color expense = FinanceColors.expense,
  }) => FinanceTheme(
    income: income == FinanceColors.income
        ? income
        : AppColorSchemes.readableOnSurface(income),
    expense: expense == FinanceColors.expense
        ? expense
        : AppColorSchemes.readableOnSurface(expense),
    transfer: FinanceColors.transfer,
    asset: FinanceColors.asset,
    liability: FinanceColors.liability,
    equity: FinanceColors.equity,
  );

  factory FinanceTheme.dark({
    Color income = FinanceColors.income,
    Color expense = FinanceColors.expense,
  }) {
    Color darkColor(Color seed) => ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
    ).primary;

    return FinanceTheme(
      income: income == FinanceColors.income
          ? FinanceColors.incomeDark
          : darkColor(income),
      expense: expense == FinanceColors.expense
          ? FinanceColors.expenseDark
          : darkColor(expense),
      transfer: FinanceColors.transferDark,
      asset: FinanceColors.assetDark,
      liability: FinanceColors.liabilityDark,
      equity: FinanceColors.equityDark,
    );
  }

  static FinanceTheme of(BuildContext context) =>
      Theme.of(context).extension<FinanceTheme>()!;

  final Color income;
  final Color expense;
  final Color transfer;
  final Color asset;
  final Color liability;
  final Color equity;

  @override
  FinanceTheme copyWith({
    Color? income,
    Color? expense,
    Color? transfer,
    Color? asset,
    Color? liability,
    Color? equity,
  }) => FinanceTheme(
    income: income ?? this.income,
    expense: expense ?? this.expense,
    transfer: transfer ?? this.transfer,
    asset: asset ?? this.asset,
    liability: liability ?? this.liability,
    equity: equity ?? this.equity,
  );

  @override
  FinanceTheme lerp(covariant FinanceTheme? other, double t) {
    if (other == null) return this;
    return FinanceTheme(
      income: Color.lerp(income, other.income, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      transfer: Color.lerp(transfer, other.transfer, t)!,
      asset: Color.lerp(asset, other.asset, t)!,
      liability: Color.lerp(liability, other.liability, t)!,
      equity: Color.lerp(equity, other.equity, t)!,
    );
  }
}
