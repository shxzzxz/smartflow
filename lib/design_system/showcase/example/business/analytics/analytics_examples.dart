import 'package:smartflow/design_system/showcase/catalog/showcase_example.dart';
import 'package:smartflow/design_system/showcase/example/business/analytics/category_progress_preview.dart';

final analyticsExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'categoryProgress',
    category: '统计与分析组合',
    title: '分类进度项',
    componentNames: 'CategoryProgressListItem',
    keywords: ['分类', '进度', '列表', '分析'],
    description: '分类、进度、列表的呈现与交互。',
    previewBuilder: (_) => const CategoryProgressPreview(),
  ),
];
