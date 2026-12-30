import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_stage.dart';

class LabelPreview extends StatelessWidget {
  const LabelPreview({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space24,
    children: [
      showcaseGroup('外观与尺寸', const [
        Wrap(
          spacing: AppSpacing.space8,
          runSpacing: AppSpacing.space8,
          children: [
            SfLabel(label: '柔和', tone: SfStatusTone.primary),
            SfLabel(
              label: '填充',
              variant: SfLabelVariant.filled,
              tone: SfStatusTone.primary,
            ),
            SfLabel(
              label: '描边',
              variant: SfLabelVariant.outlined,
              tone: SfStatusTone.primary,
            ),
            SfLabel(
              label: '纯文本',
              variant: SfLabelVariant.plain,
              tone: SfStatusTone.primary,
            ),
          ],
        ),
        Wrap(
          spacing: AppSpacing.space8,
          runSpacing: AppSpacing.space8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SfLabel(label: '小号', size: SfLabelSize.small),
            SfLabel(label: '中号', shape: SfLabelShape.pill),
            SfLabel(label: '大号', size: SfLabelSize.large),
          ],
        ),
      ]),
      showcaseGroup('状态与图文', const [
        Wrap(
          spacing: AppSpacing.space8,
          runSpacing: AppSpacing.space8,
          children: [
            SfLabel(label: '待分类'),
            SfLabel(label: '默认账本', tone: SfStatusTone.primary),
            SfLabel(label: '处理中', tone: SfStatusTone.info),
            SfLabel(
              label: '已完成',
              tone: SfStatusTone.success,
              leading: Icon(Icons.check_circle_outline),
            ),
            SfLabel(label: '待确认', tone: SfStatusTone.warning),
            SfLabel(
              label: '已逾期',
              tone: SfStatusTone.danger,
              trailing: Icon(Icons.error_outline),
            ),
          ],
        ),
      ]),
      showcaseGroup('辅助信息', const [
        Wrap(
          spacing: AppSpacing.space8,
          runSpacing: AppSpacing.space2,
          children: [
            SfLabel(
              label: '还款 01-15',
              size: SfLabelSize.small,
              variant: SfLabelVariant.plain,
            ),
            SfLabel(
              label: '12 条明细',
              size: SfLabelSize.small,
              variant: SfLabelVariant.plain,
            ),
            SfLabel(
              label: '2 条逾期',
              size: SfLabelSize.small,
              variant: SfLabelVariant.plain,
              tone: SfStatusTone.danger,
            ),
          ],
        ),
      ]),
    ],
  );
}
