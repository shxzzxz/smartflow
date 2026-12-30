import 'package:smartflow/showcase/catalog/showcase_example.dart';

import 'label/label_playground.dart';
import 'label/label_preview.dart';
import 'metric/metric_playground.dart';
import 'metric/metric_preview.dart';
import 'rolling_number/rolling_number_playground.dart';
import 'rolling_number/rolling_number_preview.dart';

final displayExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'labels',
    category: '基础展示',
    title: '标签',
    componentNames: 'SfLabel',
    keywords: ['标签', '辅助信息', '内容标签', '状态标签', '标注', '内容', '紧凑', '描边'],
    description: '以文字、图标和语义色标注内容与状态。',
    previewHasHeadings: true,
    previewOnPage: true,
    previewBuilder: (_) => const LabelPreview(),
    playgroundBuilder: (_) => const LabelPlayground(),
  ),
  ShowcaseExample(
    id: 'metric',
    category: '基础展示',
    title: '指标',
    componentNames: 'SfMetric',
    keywords: ['指标', '标签', '值', '单位', '说明'],
    description: '统一标签与值的层级，支持内容槽、单位和说明。',
    previewHasHeadings: true,
    previewOnPage: true,
    previewBuilder: (_) => const MetricPreview(),
    playgroundBuilder: (_) => const MetricPlayground(),
  ),
  ShowcaseExample(
    id: 'rollingNumber',
    category: '基础展示',
    title: '滚动数字',
    componentNames: 'SfRollingNumber',
    keywords: ['数字', '动画', '数值', '计数', '进位'],
    description: '数值更新时逐位滚动或淡入淡出。',
    previewHasHeadings: true,
    previewOnPage: true,
    previewBuilder: (_) => const RollingNumberPreview(),
    playgroundBuilder: (_) => const RollingNumberPlayground(),
  ),
];
