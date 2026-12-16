import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_theme_extension.dart';
import 'package:smartflow/design_system/token/spacing.dart';

import 'package:smartflow/showcase/framework/showcase_preview.dart';

class ColorSemanticsPreview extends StatelessWidget {
  const ColorSemanticsPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final palette = Theme.of(context).extension<AppThemeExtension>()!;
    return Wrap(
      spacing: AppSpacing.space8,
      runSpacing: AppSpacing.space8,
      children: [
        ColorSample(label: '品牌', color: colors.primary),
        ColorSample(label: '表面', color: colors.surfaceContainerHighest),
        ColorSample(label: '错误', color: colors.error),
        ColorSample(label: '成功', color: palette.success),
        ColorSample(label: '警告', color: palette.warning),
        ColorSample(label: '危险', color: palette.danger),
        ColorSample(label: '信息', color: palette.info),
        ColorSample(label: '系列 1', color: palette.chart1),
        ColorSample(label: '系列 2', color: palette.chart2),
        ColorSample(label: '系列 3', color: palette.chart3),
        ColorSample(label: '系列 4', color: palette.chart4),
        ColorSample(label: '系列 5', color: palette.chart5),
        ColorSample(label: '系列 6', color: palette.chart6),
        ColorSample(label: '系列 7', color: palette.chart7),
        ColorSample(label: '系列 8', color: palette.chart8),
        ColorSample(label: '其他', color: palette.chartOther),
      ],
    );
  }
}
