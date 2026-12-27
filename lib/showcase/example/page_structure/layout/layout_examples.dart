import 'package:smartflow/showcase/catalog/showcase_example.dart';

import 'scaffold/scaffold_preview.dart';

final layoutExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'scaffold',
    category: '页面布局',
    title: '页面骨架',
    componentNames: 'SfScaffold',
    keywords: ['页面', '布局', '背景', '背景基色', '纯色', '光晕', '渐变', '安全区'],
    description: '',
    previewBuilder: (_) => const ScaffoldPreview(),
    previewOnPage: true,
  ),
];
