import 'package:smartflow/design_system/showcase/catalog/showcase_example.dart';
import 'package:smartflow/design_system/showcase/example/feature/credit/installment_component_previews.dart';

final creditExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'loanBasicInfo',
    category: '信贷计划组合',
    title: '贷款基本信息',
    componentNames: 'LoanBasicInfoFields',
    keywords: ['贷款', '分期', '计划'],
    description: '贷款、分期、计划的呈现与交互。',
    previewBuilder: (_) => const LoanBasicInfoPreview(),
  ),
  ShowcaseExample(
    id: 'installmentTerms',
    category: '信贷计划组合',
    title: '贷款配置',
    componentNames: 'InstallmentTermsEditor',
    keywords: ['贷款', '分期', '计划'],
    description: '贷款、分期、计划的呈现与交互。',
    previewBuilder: (_) => const InstallmentTermsPreview(),
  ),
  ShowcaseExample(
    id: 'installmentSchedule',
    category: '信贷计划组合',
    title: '还款计划展示',
    componentNames: 'InstallmentScheduleView',
    keywords: ['贷款', '分期', '计划'],
    description: '贷款、分期、计划的呈现与交互。',
    previewBuilder: (_) => const InstallmentSchedulePreview(),
  ),
  ShowcaseExample(
    id: 'installmentScheduleEditor',
    category: '信贷计划组合',
    title: '还款计划编辑',
    componentNames: 'InstallmentScheduleEditor',
    keywords: ['贷款', '分期', '计划'],
    description: '贷款、分期、计划的呈现与交互。',
    previewBuilder: (_) => const InstallmentScheduleEditorPreview(),
  ),
  ShowcaseExample(
    id: 'installmentSummary',
    category: '信贷计划组合',
    title: '贷款计划汇总',
    componentNames: 'InstallmentPlanSummaryCard',
    keywords: ['贷款', '分期', '计划'],
    description: '贷款、分期、计划的呈现与交互。',
    previewBuilder: (_) => const InstallmentSummaryPreview(),
  ),
];
