import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/display/app_metric.dart';

class MetricPreview extends StatelessWidget {
  const MetricPreview({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space16,
    children: const [
      AppMetric(
        label: '主要指标',
        value: Text('128'),
        unit: '项',
        supportingText: '说明补充指标的上下文',
      ),
      AppMetric(
        label: '强调指标',
        value: Text('2048'),
        unit: '次',
        size: AppMetricSize.emphasized,
        labelPosition: AppMetricLabelPosition.below,
        alignment: CrossAxisAlignment.center,
        leading: Icon(Icons.insights_outlined),
      ),
      AppMetric(label: '文本指标', value: Text('支持较长文本在当前宽度内自然换行')),
    ],
  );
}
