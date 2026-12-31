import 'package:smartflow/showcase/catalog/showcase_example.dart';

import 'card/card_preview.dart';
import 'summary_card/summary_card_playground.dart';
import 'summary_card/summary_card_preview.dart';
import 'surface/surface_playground.dart';
import 'surface/surface_preview.dart';

final surfacesExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'surface',
    category: '表面与卡片',
    title: '表面',
    componentNames: 'SfSurface',
    keywords: ['容器', '玻璃', '磨砂', '材质', '阴影', '按压', '倾斜'],
    description: '表面材质、轮廓、光影与按压反馈。',
    previewBuilder: (_) => const SurfacePreview(),
    playgroundBuilder: (_) => const SurfacePlayground(),
    previewHasHeadings: true,
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'card',
    category: '表面与卡片',
    title: '卡片',
    componentNames: 'SfCard',
    keywords: ['分组卡片', '标题', '描边', '悬浮', '操作'],
    description: '内容留白、标题与附加操作。',
    previewBuilder: (_) => const CardPreview(),
    playgroundBuilder: (_) => const SurfacePlayground.card(),
    previewHasHeadings: true,
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'summaryCard',
    category: '表面与卡片',
    title: '概览卡片',
    componentNames: 'SfSummaryCard / SfSummaryItem',
    keywords: ['概览', '指标', '详情', '换行', '强调'],
    description: '自适应排列的主要指标与辅助信息。',
    previewBuilder: (_) => const SummaryCardPreview(),
    playgroundBuilder: (_) => const SummaryCardPlayground(),
    previewHasHeadings: true,
    previewOnPage: true,
  ),
];
