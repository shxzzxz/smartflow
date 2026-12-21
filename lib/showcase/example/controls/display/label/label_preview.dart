import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';

class LabelPreview extends StatelessWidget {
  const LabelPreview({super.key});

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.space8,
    runSpacing: AppSpacing.space8,
    children: [
      const SfLabel(
        label: '已完成',
        tone: SfStatusTone.success,
        leading: Icon(Icons.check_circle_rounded),
      ),
      const SfLabel(
        label: '待确认',
        tone: SfStatusTone.warning,
        shape: SfLabelShape.pill,
      ),
      const SfLabel(
        label: '已过期',
        tone: SfStatusTone.danger,
        variant: SfLabelVariant.outlined,
      ),
      for (final size in SfLabelSize.values)
        for (final variant in SfLabelVariant.values)
          SfLabel(label: '内容标注', size: size, variant: variant),
      const SfLabel(
        label: '主题标注',
        tone: SfStatusTone.primary,
        leading: Icon(Icons.bookmark_outline),
      ),
      const SfLabel(
        label: '这是一条较长的内容标签，在受限宽度内省略并保留完整语义',
        size: SfLabelSize.small,
        variant: SfLabelVariant.outlined,
      ),
    ],
  );
}
