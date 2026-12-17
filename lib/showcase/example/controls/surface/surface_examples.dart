import 'package:smartflow/showcase/catalog/showcase_example.dart';

import 'frosted_surface/frosted_surface_playground.dart';
import 'frosted_surface/frosted_surface_preview.dart';
import 'section_card/section_card_playground.dart';
import 'section_card/section_card_preview.dart';
import 'summary_card/summary_card_playground.dart';
import 'summary_card/summary_card_preview.dart';
import 'surface/surface_playground.dart';
import 'surface/surface_preview.dart';

final surfacesExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'frostedSurface',
    category: '表面与卡片',
    title: '玻璃表面',
    componentNames: 'AppFrostedSurface',
    keywords: ['玻璃', '表面', '悬浮'],
    description: '使用通用玻璃表面承载消费方内容。',
    previewBuilder: (_) => const FrostedSurfacePreview(),
    playgroundBuilder: (_) => const FrostedSurfacePlayground(),
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'sectionCard',
    category: '表面与卡片',
    title: '分组卡片',
    componentNames: 'AppSectionCard',
    keywords: ['标题', '分组', '卡片', '内容槽'],
    description: '通过标题、说明和内容槽组合通用分组卡片。',
    previewBuilder: (_) => const SectionCardPreview(),
    playgroundBuilder: (_) => const SectionCardPlayground(),
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'surface',
    category: '表面与卡片',
    title: '通用表面',
    componentNames: 'AppSurface',
    keywords: ['卡片', '容器', '表面'],
    description: '填充柔影、描边表面与可点击入口的统一反馈。',
    previewBuilder: (_) => const SurfacePreview(),
    playgroundBuilder: (_) => const SurfacePlayground(),
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'summaryCard',
    category: '表面与卡片',
    title: '概览卡片',
    componentNames: 'AppSummaryCard',
    keywords: ['概览', '指标', '详情', '换行'],
    description: '主要指标与辅助信息根据宽度和文字缩放调整列数。',
    previewBuilder: (_) => const SummaryCardPreview(),
    playgroundBuilder: (_) => const SummaryCardPlayground(),
    previewOnPage: true,
  ),
];
