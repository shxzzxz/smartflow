import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_theme_extension.dart';

import '../presentation/finance_tone.dart';
import '../presentation/money_semantic.dart';
import 'finance_theme.dart';

Color financeToneColor(BuildContext context, FinanceTone tone) {
  final theme = Theme.of(context);
  return switch (tone) {
    FinanceTone.income => FinanceTheme.of(context).income,
    FinanceTone.expense => FinanceTheme.of(context).expense,
    FinanceTone.neutral => theme.colorScheme.onSurface,
    FinanceTone.info => theme.extension<AppThemeExtension>()!.info,
    FinanceTone.equity => FinanceTheme.of(context).equity,
    FinanceTone.primary => theme.colorScheme.primary,
  };
}

Color moneySemanticColor(BuildContext context, MoneySemantic semantic) {
  return switch (semantic) {
    MoneySemantic.income => FinanceTheme.of(context).income,
    MoneySemantic.expense => FinanceTheme.of(context).expense,
    MoneySemantic.neutral => Theme.of(context).colorScheme.onSurface,
    MoneySemantic.asset => FinanceTheme.of(context).asset,
    MoneySemantic.liability => FinanceTheme.of(context).liability,
    MoneySemantic.equity => FinanceTheme.of(context).equity,
  };
}
