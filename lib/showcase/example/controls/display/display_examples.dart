import 'package:smartflow/showcase/catalog/showcase_example.dart';

import 'label/label_playground.dart';
import 'label/label_preview.dart';
import 'metric/metric_playground.dart';
import 'metric/metric_preview.dart';
import 'supporting_items/supporting_items_playground.dart';
import 'supporting_items/supporting_items_preview.dart';

final displayExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'labels',
    category: '基础展示',
    title: '标签',
    componentNames: 'SfLabel',
    keywords: ['标签', '内容标签', '状态标签', '标注', '内容', '紧凑', '描边'],
    description: '以文字、图标和语义色标注内容与状态。',
    previewBuilder: (_) => const LabelPreview(),
    playgroundBuilder: (_) => const LabelPlayground(),
  ),
  ShowcaseExample(
    id: 'metric',
    category: '基础展示',
    title: '指标',
    componentNames: 'AppMetric',
    keywords: ['指标', '标签', '值', '单位', '说明'],
    description: '统一标签与值的层级，支持内容槽、单位和说明。',
    previewBuilder: (_) => const MetricPreview(),
    playgroundBuilder: (_) => const MetricPlayground(),
  ),
  ShowcaseExample(
    id: 'supportingItems',
    category: '基础展示',
    title: '辅助信息',
    componentNames: 'AppSupportingItems / AppSupportingItem',
    keywords: ['辅助', '说明', '状态', '标签', '列表'],
    description: '简短辅助信息按项排列、换行和省略。',
    previewBuilder: (_) => const SupportingItemsPreview(),
    playgroundBuilder: (_) => const SupportingItemsPlayground(),
  ),
];
