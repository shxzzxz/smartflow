import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/display/app_summary_card.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';

class SummaryCardPreview extends StatelessWidget {
  const SummaryCardPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space12,
      children: [
        for (final variant in AppSummaryCardVariant.values)
          ShowcaseState(
            label: variant == AppSummaryCardVariant.surface ? '普通表面' : '强调表面',
            child: AppSummaryCard(
              title: '示例概览',
              mainItems: const [
                AppSummaryItem(label: '主要信息', value: '支持两行文本展示', maxLines: 2),
                AppSummaryItem(label: '金额', value: '1200'),
                AppSummaryItem(label: '数量', value: '128'),
              ],
              supportingItems: const [
                AppSummaryItem(label: '说明', value: '较长内容可在当前列换行', maxLines: 2),
              ],
              variant: variant,
            ),
          ),
      ],
    );
  }
}
