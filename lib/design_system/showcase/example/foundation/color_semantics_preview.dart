import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_theme_extension.dart';
import 'package:smartflow/design_system/token/spacing.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';

class ColorSemanticsPreview extends StatelessWidget {
  const ColorSemanticsPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final financeColors = Theme.of(context).extension<AppThemeExtension>()!;
    return Wrap(
      spacing: AppSpacing.space8,
      runSpacing: AppSpacing.space8,
      children: [
        ColorSample(label: '品牌', color: colors.primary),
        ColorSample(label: '表面', color: colors.surfaceContainerHighest),
        ColorSample(label: '错误', color: colors.error),
        ColorSample(label: '收入', color: financeColors.income),
        ColorSample(label: '支出', color: financeColors.expense),
        ColorSample(label: '转账', color: financeColors.transfer),
      ],
    );
  }
}
