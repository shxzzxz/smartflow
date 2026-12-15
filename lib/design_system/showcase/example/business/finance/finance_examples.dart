import 'package:smartflow/design_system/showcase/catalog/showcase_example.dart';
import 'package:smartflow/design_system/showcase/example/business/finance/activity_rows_preview.dart';
import 'package:smartflow/design_system/showcase/example/business/finance/bill_rows_preview.dart';
import 'package:smartflow/design_system/showcase/example/business/finance/cashflow_summary_preview.dart';
import 'package:smartflow/design_system/showcase/example/business/finance/money_form_row_preview.dart';
import 'package:smartflow/design_system/showcase/example/business/finance/money_text_preview.dart';

final financeExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'moneyFormRow',
    category: '金额与财务信息',
    title: '金额输入行',
    componentNames: 'MoneyPlainFormRow',
    keywords: ['金额', '输入', '小数', '必填'],
    description: '金额、输入、小数的呈现与交互。',
    previewBuilder: (_) => const MoneyFormRowPreview(),
  ),
  ShowcaseExample(
    id: 'moneyText',
    category: '金额与财务信息',
    title: '金额文本',
    componentNames:
        'MoneyText / MoneySemantic / AdaptiveMoneyText / ComparedMoneyText / SummaryMoneyText',
    keywords: ['金额', '收入', '支出', '中性'],
    description: '金额、收入、支出的呈现与交互。',
    previewBuilder: (_) => const MoneyTextPreview(),
  ),
  ShowcaseExample(
    id: 'billRows',
    category: '金额与财务信息',
    title: '账单行与状态',
    componentNames: 'FinanceSummaryRow / BillItemRow',
    keywords: ['账单', '明细', '金额', '状态', '徽章'],
    description: '账单、明细、金额的呈现与交互。',
    previewBuilder: (_) => const BillRowsPreview(),
  ),
  ShowcaseExample(
    id: 'activityRows',
    category: '金额与财务信息',
    title: '动态记录',
    componentNames: 'FinanceActivityRow',
    keywords: ['动态', '记录', '缴费', '年度', '月度'],
    description: '动态、记录、缴费的呈现与交互。',
    previewBuilder: (_) => const ActivityRowsPreview(),
  ),
  ShowcaseExample(
    id: 'cashflowSummary',
    category: '金额与财务信息',
    title: '现金流汇总卡',
    componentNames: 'CashflowSummaryCard',
    keywords: ['收入', '支出', '预算', '汇总'],
    description: '收入、支出、预算的呈现与交互。',
    previewBuilder: (_) => const CashflowSummaryPreview(),
    previewOnPage: true,
  ),
];
