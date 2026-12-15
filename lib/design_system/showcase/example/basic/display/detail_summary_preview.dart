import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/display/app_detail_summary_card.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';

class DetailSummaryPreview extends StatelessWidget {
  const DetailSummaryPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space12,
      children: [
        for (final style in AppDetailSummaryCardStyle.values)
          ShowcaseState(
            label: style == AppDetailSummaryCardStyle.surface ? '普通表面' : '强调表面',
            child: PreviewBackdrop(
              child: AppDetailSummaryCard(
                title: '示例详情',
                mainItems: const [
                  AppDetailSummaryCardItem(
                    label: '主要信息',
                    value: '支持两行文本展示',
                    maxLines: 2,
                  ),
                  AppDetailSummaryCardItem(label: '金额', value: '1200'),
                ],
                supportingItems: const [
                  AppDetailSummaryCardItem(
                    label: '说明',
                    value: '较长内容可在当前列换行',
                    maxLines: 2,
                  ),
                ],
                style: style,
              ),
            ),
          ),
      ],
    );
  }
}
