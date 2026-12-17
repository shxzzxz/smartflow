import 'package:smartflow/showcase/catalog/showcase_example.dart';

import 'page_background/page_background_preview.dart';
import 'scaffold/scaffold_preview.dart';

final layoutExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'pageBackground',
    category: '页面布局',
    title: '页面背景',
    componentNames: 'AppPageBackground',
    keywords: ['背景', '背景基色', '风格', '纯色', '光晕', '渐变', '深浅', '范围'],
    description: '背景、背景基色、风格的呈现与交互。',
    previewBuilder: (_) => const PageBackgroundPreview(),
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'scaffold',
    category: '页面布局',
    title: '页面骨架',
    componentNames: 'AppScaffold',
    keywords: ['页面', '布局'],
    description: '组合页头、页面背景和内容。',
    previewBuilder: (_) => const ScaffoldPreview(),
    previewOnPage: true,
  ),
];
