import 'package:flutter/material.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/feature/shared/theme/finance_theme.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

class FinanceThemePreview extends StatelessWidget {
  const FinanceThemePreview({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = FinanceTheme.of(context);
    return Wrap(
      spacing: AppSpacing.space8,
      runSpacing: AppSpacing.space8,
      children: [
        ColorSample(label: '收入', color: colors.income),
        ColorSample(label: '支出', color: colors.expense),
        ColorSample(label: '转账', color: colors.transfer),
        ColorSample(label: '资产', color: colors.asset),
        ColorSample(label: '负债', color: colors.liability),
        ColorSample(label: '权益', color: colors.equity),
      ],
    );
  }
}
