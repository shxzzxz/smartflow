import 'package:smartflow/core/money/currency.dart';
import 'package:flutter/material.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/feature/shared/widget/finance/adaptive_money_text.dart';

import 'package:smartflow/design_system/token/spacing.dart';

import 'package:smartflow/showcase/framework/showcase_preview.dart';
import 'package:smartflow/feature/shared/theme/finance_text_styles.dart';

class AdaptiveMoneyTextPreview extends StatelessWidget {
  const AdaptiveMoneyTextPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final textStyles = context.financeTextStyles;
    const sampleMoney = Money(minorUnits: 1234567890, currency: Currency.cny);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.space12,
      children: [
        ShowcaseState(
          inline: true,
          label: '宽度充足显示完整金额',
          child: PreviewBox(
            width: 200,
            child: SummaryMoneyText(
              money: sampleMoney,
              style: textStyles.amountList,
              maxWidth: 180,
            ),
          ),
        ),
        ShowcaseState(
          inline: true,
          label: '宽度不足回退紧凑金额',
          child: PreviewBox(
            width: 112,
            child: SummaryMoneyText(
              money: sampleMoney,
              style: textStyles.amountList,
              maxWidth: 92,
            ),
          ),
        ),
        ShowcaseState(
          inline: true,
          label: '原价与实付对比',
          child: ComparedMoneyText(
            originalText: '128',
            actualPreciseText: '96.00',
            actualCompactText: '96',
            originalStyle: textStyles.transactionSupporting,
            actualStyle: textStyles.transactionAmount,
            maxWidth: 160,
          ),
        ),
      ],
    );
  }
}
