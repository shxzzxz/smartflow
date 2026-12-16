import 'package:smartflow/design_system/showcase/catalog/showcase_example.dart';
import 'package:smartflow/design_system/showcase/example/basic/layout/list_divider_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/layout/list_section_playground.dart';
import 'package:smartflow/design_system/showcase/example/basic/layout/list_section_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/layout/page_background_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/layout/summary_card_playground.dart';
import 'package:smartflow/design_system/showcase/example/basic/layout/summary_card_preview.dart';

final layoutExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'pageBackground',
    category: '页面布局与列表',
    title: '页面背景',
    componentNames: 'AppScaffold / AppPageBackground',
    keywords: ['背景', '背景基色', '风格', '纯色', '光晕', '渐变', '深浅', '范围'],
    description: '背景、背景基色、风格的呈现与交互。',
    previewBuilder: (_) => const PageBackgroundPreview(),
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'summaryCard',
    category: '页面布局与列表',
    title: '概览卡片',
    componentNames: 'AppSummaryCard',
    keywords: ['概览', '指标', '详情', '换行'],
    description: '主要指标与辅助信息根据宽度和文字缩放调整列数。',
    previewBuilder: (_) => const SummaryCardPreview(),
    playgroundBuilder: (_) => const SummaryCardPlayground(),
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'listDivider',
    category: '页面布局与列表',
    title: '列表分隔线',
    componentNames: 'AppListDivider',
    keywords: ['列表', '分隔线', '内缩'],
    description: '列表、分隔线、内缩的呈现与交互。',
    previewBuilder: (_) => const ListDividerPreview(),
  ),
  ShowcaseExample(
    id: 'listSection',
    category: '页面布局与列表',
    title: '分组列表',
    componentNames: 'AppSectionHeader / AppListSection',
    keywords: ['布局', '列表', '分组', '分割线', '标题'],
    description: '组合分组标题、列表表面和统一分隔线。',
    previewBuilder: (_) => const ListSectionPreview(),
    playgroundBuilder: (_) => const ListPlayground(),
    previewOnPage: true,
  ),
];
