import 'package:smartflow/design_system/showcase/catalog/showcase_example.dart';
import 'package:smartflow/design_system/showcase/example/basic/chart/analytics_charts_preview.dart';

final chartsExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'analyticsCharts',
    category: '图表',
    title: '分析图表',
    componentNames:
        'AppSectionCard / AppChartCard / AppCartesianChart / AppDonutChart / AppChartEmptyState',
    keywords: ['图表', '折线', '柱状', '环形', '分析', '空状态'],
    description: '图表、折线、柱状的呈现与交互。',
    previewBuilder: (_) => const AnalyticsChartsPreview(),
    previewOnPage: true,
  ),
];
