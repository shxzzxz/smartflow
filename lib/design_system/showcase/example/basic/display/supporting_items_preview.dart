import 'package:flutter/material.dart';

import 'package:smartflow/design_system/widget/feedback/app_status_tone.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/display/app_supporting_items.dart';

class SupportingItemsPreview extends StatelessWidget {
  const SupportingItemsPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space12,
      children: [
        AppSupportingItems(
          items: [
            AppSupportingItem('更新于 07-25'),
            AppSupportingItem('2 个阶段'),
            AppSupportingItem('需关注', tone: AppStatusTone.warning),
          ],
        ),
        AppSupportingItems(
          items: [
            AppSupportingItem('较长的辅助信息在单项内省略，多项按可用宽度换行'),
            AppSupportingItem('补充说明'),
          ],
        ),
      ],
    );
  }
}
