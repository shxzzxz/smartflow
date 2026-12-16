import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/feature/shared/presentation/transaction_list_presentation.dart';
import 'package:smartflow/feature/shared/presentation/finance_tone.dart';

const sampleCashflowSummary = CashflowSummaryPresentation(
  metrics: [
    CashflowSummaryMetricPresentation(
      label: '本月收入',
      amount: Money(minorUnits: 800000, currency: Currency.cny),
      caption: '+1.2千/18%/12%',
      tone: FinanceTone.income,
    ),
    CashflowSummaryMetricPresentation(
      label: '本月支出',
      amount: Money(minorUnits: 620000, currency: Currency.cny),
      caption: '-680/-9%/-5%',
      tone: FinanceTone.expense,
    ),
    CashflowSummaryMetricPresentation(
      label: '本月预算',
      amount: Money(minorUnits: 1000000, currency: Currency.cny),
      caption: '62%/10000',
      tone: FinanceTone.primary,
    ),
  ],
);
