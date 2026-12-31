import 'package:smartflow/showcase/catalog/showcase_example.dart';

import 'cartesian_chart/cartesian_chart_preview.dart';
import 'chart_legend/chart_legend_preview.dart';
import 'circular_chart/circular_chart_preview.dart';

final chartsExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'cartesianChart',
    category: '图表',
    title: '直角坐标图',
    componentNames: 'SfCartesianChart / SfCartesianChartData / SfChartSeries',
    keywords: [
      '曲线',
      '折线图',
      '面积图',
      '柱状图',
      '分组',
      '堆叠',
      '水平条形图',
      '图表卡片',
      '放大',
      '横屏',
      '空状态',
      'showSfChartFullscreen',
    ],
    description: '切换趋势与分组对比，滑动读数或横屏查看。',
    playgroundBuilder: (_) => const CartesianChartPlayground(),
    previewBuilder: (_) => const CartesianChartPreview(),
    previewHasHeadings: true,
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'circularChart',
    category: '图表',
    title: '饼图与环形图',
    componentNames: 'SfCircularChart / SfChartSlice',
    keywords: ['构成', '比例', '占比', '扇区', '圆环', '迷你环形图'],
    description: '调整环宽、间距与圆角，点选扇区查看明细。',
    playgroundBuilder: (_) => const CircularChartPlayground(),
    previewBuilder: (_) => const CircularChartPreview(),
    previewHasHeadings: true,
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'chartLegend',
    category: '图表',
    title: '图例',
    componentNames: 'SfChartLegend / SfChartLegendItem',
    keywords: ['标记', '系列', '显隐', '虚线', '点线'],
    description: '调整标记和布局，切换图表中的数据系列。',
    playgroundBuilder: (_) => const ChartLegendPlayground(),
    previewBuilder: (_) => const ChartLegendPreview(),
    previewHasHeadings: true,
    previewOnPage: true,
  ),
];
