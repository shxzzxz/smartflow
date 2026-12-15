import 'package:smartflow/design_system/showcase/catalog/showcase_example.dart';
import 'package:smartflow/design_system/showcase/example/feature/insurance/insurance_coverage_preview.dart';

final insuranceExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'insuranceCoverage',
    category: '保险展示组合',
    title: '保障责任卡片',
    componentNames: 'InsuranceCoverageOverviewCard',
    keywords: ['保险', '保障', '责任', '亮点'],
    description: '保险、保障、责任的呈现与交互。',
    previewBuilder: (_) => const InsuranceCoveragePreview(),
    previewOnPage: true,
  ),
];
