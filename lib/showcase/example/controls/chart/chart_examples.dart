import 'package:smartflow/showcase/catalog/showcase_example.dart';

import 'cartesian_chart/cartesian_chart_preview.dart';
import 'chart_card/chart_card_preview.dart';
import 'chart_empty_state/chart_empty_state_preview.dart';
import 'chart_expand_button/chart_expand_button_preview.dart';
import 'donut_chart/donut_chart_preview.dart';

final chartsExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'analyticsCharts',
    category: '图表',
    title: '图表卡片',
    componentNames: 'AppChartCard',
    keywords: ['展开', '趋势', '分析图表'],
    description: '展开图表查看系列趋势。',
    previewBuilder: (_) => const ChartCardPreview(),
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'cartesianChart',
    category: '图表',
    title: '折线图与柱状图',
    componentNames:
        'AppCartesianChart / AppCartesianChartData / AppChartSeries',
    keywords: ['折线', '柱状', '图例'],
    description: '对比同一组数据的两种图表。',
    previewBuilder: (_) => const ChartComparisonPreview(),
  ),
  ShowcaseExample(
    id: 'donutChart',
    category: '图表',
    title: '环形图',
    componentNames: 'AppDonutChart / AppDonutSlice',
    keywords: ['比例', '环形'],
    description: '查看类别占比和合计。',
    previewBuilder: (_) => const DonutChartPreview(),
  ),
  ShowcaseExample(
    id: 'chartEmptyState',
    category: '图表',
    title: '图表空状态',
    componentNames: 'AppChartEmptyState',
    keywords: ['空状态', '无数据'],
    description: '当前区间没有数据时的图表占位。',
    previewBuilder: (_) => const ChartEmptyStatePreview(),
  ),
  ShowcaseExample(
    id: 'chartExpandButton',
    category: '图表',
    title: '图表放大按钮',
    componentNames: 'AppChartExpandButton / openAppChartExpanded',
    keywords: ['展开', '横屏'],
    description: '点击按钮展开图表。',
    previewBuilder: (_) => const ChartExpandButtonPreview(),
  ),
];
