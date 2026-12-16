import 'package:flutter/material.dart';

import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/design_system/theme/app_theme_extension.dart';

import 'package:smartflow/feature/shared/presentation/money_semantic.dart';

class MoneyText extends StatelessWidget {
  const MoneyText({
    required this.money,
    super.key,
    this.style,
    this.showSign = false,
    this.showCurrency = false,
    this.semantic,
    this.color,
  });

  final Money money;
  final TextStyle? style;
  final bool showSign;
  final bool showCurrency;
  final MoneySemantic? semantic;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final financeColors = Theme.of(context).extension<AppThemeExtension>()!;
    final resolvedColor =
        color ??
        switch (semantic) {
          MoneySemantic.income => financeColors.income,
          MoneySemantic.expense => financeColors.expense,
          MoneySemantic.neutral => colors.onSurface,
          MoneySemantic.asset => financeColors.asset,
          MoneySemantic.liability => financeColors.liability,
          MoneySemantic.equity => financeColors.equity,
          null => null,
        };
    final sign = showSign && money.minorUnits > 0 ? '+' : '';

    return Text(
      '$sign${money.format()}${showCurrency ? ' ${money.currency.code}' : ''}',
      style:
          style?.copyWith(color: resolvedColor) ??
          DefaultTextStyle.of(context).style.copyWith(color: resolvedColor),
      textAlign: TextAlign.end,
    );
  }
}
