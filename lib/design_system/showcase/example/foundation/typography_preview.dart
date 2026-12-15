import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/spacing.dart';

class TypographyPreview extends StatelessWidget {
  const TypographyPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('页面标题', style: context.appTextStyles.pageTitle),
        const SizedBox(height: AppSpacing.space8),
        Text('分组标题', style: context.appTextStyles.groupTitle),
        const SizedBox(height: AppSpacing.space8),
        Text('表单值文本', style: context.appTextStyles.formValue),
        const SizedBox(height: AppSpacing.space4),
        Text(
          '辅助说明用于补充上下文，不承担主要信息。',
          style: context.appTextStyles.listSupporting,
        ),
      ],
    );
  }
}
