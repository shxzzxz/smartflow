import 'package:smartflow/showcase/catalog/showcase_example.dart';
import 'package:smartflow/showcase/example/feature/insurance/insurance_coverage_preview.dart';

final insuranceExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'insuranceCoverage',
    category: '保险展示组合',
    title: '保障责任卡片',
    componentNames: 'InsuranceCoverageOverviewCard',
    keywords: ['保险', '保障', '责任', '亮点'],
    description: '查看保障亮点、等待期和免责说明，或从空状态进入模拟录入。',
    previewBuilder: (_) => const InsuranceCoveragePreview(),
    previewOnPage: true,
  ),
];
