import 'package:smartflow/showcase/catalog/showcase_example.dart';
import 'package:smartflow/showcase/example/business/finance/activity_rows_preview.dart';
import 'package:smartflow/showcase/example/business/finance/bill_rows_preview.dart';
import 'package:smartflow/showcase/example/business/finance/cashflow_summary_preview.dart';
import 'package:smartflow/showcase/example/business/finance/finance_theme_preview.dart';
import 'package:smartflow/showcase/example/business/finance/money_form_row_preview.dart';
import 'package:smartflow/showcase/example/business/finance/money_text_playground.dart';
import 'package:smartflow/showcase/example/business/finance/money_text_preview.dart';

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
        'MoneyText / MoneySemantic / AdaptiveMoneyText / ComparedMoneyText / SummaryMoneyText / AnalyticsAmountColumn',
    keywords: ['金额', '收入', '支出', '中性', '正负', '零值', '大额', '币种', '紧凑'],
    description: '金额按币种精度显示，正号与财务语义色可独立配置。汇总金额在宽度不足时使用紧凑格式。',
    playgroundBuilder: (_) => const MoneyTextPlayground(),
    previewBuilder: (_) => const MoneyTextPreview(),
  ),
  ShowcaseExample(
    id: 'financeTheme',
    category: '金额与财务信息',
    title: '财务语义色',
    componentNames: 'FinanceTheme',
    keywords: ['颜色', '收入', '支出', '转账', '资产', '负债', '权益'],
    description: '收入与支出跟随交易设置，资产、负债和权益各有独立配色。',
    previewBuilder: (_) => const FinanceThemePreview(),
  ),
  ShowcaseExample(
    id: 'billRows',
    category: '金额与财务信息',
    title: '账单行与状态',
    componentNames: 'FinanceSummaryRow / BillItemRow / BillSummaryList',
    keywords: ['账单', '明细', '金额', '状态', '徽章'],
    description: '账单、明细、金额的呈现与交互。',
    previewBuilder: (_) => const BillRowsPreview(),
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'activityRows',
    category: '金额与财务信息',
    title: '动态记录',
    componentNames: 'FinanceActivityRow',
    keywords: ['动态', '记录', '缴费', '年度', '月度'],
    description: '动态、记录、缴费的呈现与交互。',
    previewBuilder: (_) => const ActivityRowsPreview(),
    previewOnPage: true,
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
