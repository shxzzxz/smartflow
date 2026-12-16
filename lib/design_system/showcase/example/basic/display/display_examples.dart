import 'package:smartflow/design_system/showcase/catalog/showcase_example.dart';
import 'surface_material_preview.dart';
import 'frosted_surface_playground.dart';
import 'section_card_playground.dart';
import 'label_preview.dart';
import 'label_playground.dart';
import 'metric_preview.dart';
import 'metric_playground.dart';
import 'supporting_items_playground.dart';
import 'package:smartflow/design_system/showcase/example/basic/display/supporting_items_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/display/surface_playground.dart';
import 'package:smartflow/design_system/showcase/example/basic/display/surface_preview.dart';

final displayExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'frostedSurface',
    category: '基础展示',
    title: '玻璃表面',
    componentNames: 'AppFrostedSurface',
    keywords: ['玻璃', '表面', '悬浮'],
    description: '使用通用玻璃表面承载消费方内容。',
    previewBuilder: (_) => const SurfaceMaterialPreview(kind: 'frostedSurface'),
    playgroundBuilder: (_) => const FrostedSurfacePlayground(),
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'sectionCard',
    category: '基础展示',
    title: '分组卡片',
    componentNames: 'AppSectionCard',
    keywords: ['标题', '分组', '卡片', '内容槽'],
    description: '通过标题、说明和内容槽组合通用分组卡片。',
    previewBuilder: (_) => const SurfaceMaterialPreview(kind: 'sectionCard'),
    playgroundBuilder: (_) => const SectionCardPlayground(),
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'surface',
    category: '基础展示',
    title: '通用表面',
    componentNames: 'AppSurface',
    keywords: ['卡片', '容器', '表面'],
    description: '填充柔影、描边表面与可点击入口的统一反馈。',
    previewBuilder: (_) => const SurfacePreview(),
    playgroundBuilder: (_) => const SurfacePlayground(),
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'labels',
    category: '基础展示',
    title: '内容标签',
    componentNames: 'AppLabel',
    keywords: ['标签', '标注', '内容', '紧凑', '描边'],
    description: '通过尺寸、变体和有限语义表达静态内容标注。',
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
