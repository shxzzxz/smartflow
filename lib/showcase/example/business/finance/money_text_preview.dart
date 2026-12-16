import 'package:smartflow/core/money/currency.dart';
import 'package:flutter/material.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/feature/shared/presentation/money_semantic.dart';
import 'package:smartflow/feature/shared/widget/finance/money_text.dart';

import 'package:smartflow/design_system/token/spacing.dart';

import 'package:smartflow/showcase/framework/showcase_preview.dart';
import 'adaptive_money_text_preview.dart';
import 'package:smartflow/feature/shared/theme/finance_text_styles.dart';

class MoneyTextPreview extends StatelessWidget {
  const MoneyTextPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space16,
      children: [
        Wrap(
          spacing: AppSpacing.space16,
          runSpacing: AppSpacing.space12,
          children: [
            ShowcaseState(
              inline: true,
              label: '收入状态',
              child: MoneyText(
                money: const Money(minorUnits: 128000, currency: Currency.cny),
                semantic: MoneySemantic.income,
                showSign: true,
                style: context.financeTextStyles.amountPrimary,
              ),
            ),
            ShowcaseState(
              inline: true,
              label: '支出状态',
              child: MoneyText(
                money: const Money(minorUnits: -6850, currency: Currency.usd),
                semantic: MoneySemantic.expense,
                showSign: true,
                showCurrency: true,
                style: context.financeTextStyles.amountPrimary,
              ),
            ),
            ShowcaseState(
              inline: true,
              label: '零值',
              child: MoneyText(
                money: Money.zero(Currency.cny),
                semantic: MoneySemantic.neutral,
                showSign: true,
                style: context.financeTextStyles.amountPrimary,
              ),
            ),
            ShowcaseState(
              inline: true,
              label: '零位小数币种',
              child: MoneyText(
                money: const Money(
                  minorUnits: 123456789,
                  currency: Currency.jpy,
                ),
                showCurrency: true,
                style: context.financeTextStyles.amountList,
              ),
            ),
          ],
        ),
        const AdaptiveMoneyTextPreview(),
      ],
    );
  }
}
