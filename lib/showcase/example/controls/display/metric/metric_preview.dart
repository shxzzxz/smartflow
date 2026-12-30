import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_stage.dart';

class MetricPreview extends StatelessWidget {
  const MetricPreview({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space24,
    children: [
      showcaseGroup('排版方式', const [
        SfMetric(
          label: '本月收入',
          value: Text('18,600.00'),
          unit: '元',
          supporting: SfLabel(
            label: '较上月增长 12.8%',
            variant: SfLabelVariant.plain,
            tone: SfStatusTone.success,
          ),
        ),
        SfMetric(
          label: '交易数量',
          value: Text('128'),
          unit: '笔',
          layout: SfMetricLayout.labelBelow,
        ),
        SfMetric(
          label: '可用额度',
          value: Text('8,000.00'),
          unit: '元',
          layout: SfMetricLayout.inline,
        ),
      ]),
      showcaseGroup('尺寸与组合', [
        showcasePair(
          const SfMetric(
            label: '交易',
            value: Text('128'),
            size: SfMetricSize.small,
          ),
          const SfMetric(label: '账户', value: Text('7')),
        ),
        const SfMetric(
          label: '有效保单',
          value: Text('12'),
          unit: '份',
          size: SfMetricSize.large,
          leading: Icon(Icons.shield_outlined),
        ),
        const SfMetric(
          label: '总资产',
          value: Text('128,560.00'),
          size: SfMetricSize.extraLarge,
        ),
      ]),
    ],
  );
}
