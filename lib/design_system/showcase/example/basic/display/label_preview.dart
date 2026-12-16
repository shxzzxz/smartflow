import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/display/app_label.dart';

class LabelPreview extends StatelessWidget {
  const LabelPreview({super.key});

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.space8,
    runSpacing: AppSpacing.space8,
    children: [
      for (final size in AppLabelSize.values)
        for (final variant in AppLabelVariant.values)
          AppLabel(label: '内容标注', size: size, variant: variant),
      const AppLabel(
        label: '主题标注',
        tone: AppLabelTone.primary,
        leading: Icon(Icons.bookmark_outline),
      ),
      const AppLabel(
        label: '这是一条较长的内容标签，在受限宽度内省略并保留完整语义',
        size: AppLabelSize.compact,
        variant: AppLabelVariant.outlined,
      ),
    ],
  );
}
