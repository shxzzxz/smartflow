import 'package:smartflow/design_system/showcase/catalog/showcase_example.dart';
import 'surface_material_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/display/chips_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/display/detail_summary_preview.dart';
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
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'surface',
    category: '基础展示',
    title: '卡片',
    componentNames: 'AppSurface',
    keywords: ['卡片', '容器', '表面'],
    description: '组合通用卡片表面、描边与局部圆角。',
    previewBuilder: (_) => const SurfacePreview(),
    playgroundBuilder: (_) => const SurfacePlayground(),
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'chips',
    category: '基础展示',
    title: '标签',
    componentNames: 'Chip',
    keywords: ['标签', '状态'],
    description: '标签、状态的呈现与交互。',
    previewBuilder: (_) => const ChipsPreview(),
  ),
  ShowcaseExample(
    id: 'supportingItems',
    category: '基础展示',
    title: '辅助信息',
    componentNames: 'AppSupportingItems / AppSupportingText',
    keywords: ['辅助', '说明', '状态', '标签', '列表'],
    description: '辅助、说明、状态的呈现与交互。',
    previewBuilder: (_) => const SupportingItemsPreview(),
  ),
  ShowcaseExample(
    id: 'detailSummary',
    category: '基础展示',
    title: '详情概览卡片',
    componentNames: 'AppDetailSummaryCard',
    keywords: ['概览', '指标', '详情', '换行'],
    description: '概览、指标、详情的呈现与交互。',
    previewBuilder: (_) => const DetailSummaryPreview(),
    previewOnPage: true,
  ),
];
