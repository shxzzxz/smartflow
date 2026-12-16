import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/money/money_formatter.dart';
import 'package:smartflow/feature/shared/presentation/transaction_list_presentation.dart';
import 'package:smartflow/feature/shared/presentation/finance_tone.dart';

const sampleTransactionRows = <TransactionRowPresentation>[
  TransactionRowPresentation(
    transactionId: 'showcase-expense',
    businessPurpose: BusinessPurpose.dailyExpense,
    iconKey: 'meal',
    title: '餐饮',
    subtitle: '12:30',
    amount: AdaptiveMoneyTextPresentation(
      preciseText: '-68',
      compactText: '-68',
    ),
    amountTone: FinanceTone.expense,
    accountFlow: TransactionAccountFlowPresentation(
      out: AccountEndpointPresentation(label: '现金账户', iconKey: 'cash'),
    ),
    badges: [
      TransactionBadgePresentation(label: '不计预算', tone: FinanceTone.neutral),
    ],
    canQuickEdit: true,
  ),
  TransactionRowPresentation(
    transactionId: 'showcase-income',
    businessPurpose: BusinessPurpose.dailyIncome,
    iconKey: 'salary',
    title: '工资',
    subtitle: '09:00',
    amount: AdaptiveMoneyTextPresentation(
      preciseText: '+8000',
      compactText: '+8000',
    ),
    amountTone: FinanceTone.income,
    accountFlow: TransactionAccountFlowPresentation(
      in_: AccountEndpointPresentation(label: '工资卡', iconKey: 'boc_debit_card'),
    ),
    badges: [],
    canQuickEdit: false,
  ),
  TransactionRowPresentation(
    transactionId: 'showcase-transfer',
    businessPurpose: BusinessPurpose.transfer,
    iconKey: null,
    title: '转账',
    subtitle: '10:00',
    amount: AdaptiveMoneyTextPresentation(
      preciseText: '1000',
      compactText: '1000',
    ),
    amountTone: FinanceTone.neutral,
    accountFlow: TransactionAccountFlowPresentation(
      out: AccountEndpointPresentation(label: '现金账户', iconKey: 'cash'),
      in_: AccountEndpointPresentation(label: '银行卡', iconKey: 'boc_debit_card'),
    ),
    badges: [],
    canQuickEdit: true,
  ),
  TransactionRowPresentation(
    transactionId: 'showcase-multiple-categories',
    businessPurpose: BusinessPurpose.dailyExpense,
    hasMultipleCategories: true,
    iconKey: null,
    title: '多类别',
    subtitle: '10:30',
    amount: AdaptiveMoneyTextPresentation(
      preciseText: '-120',
      compactText: '-120',
    ),
    amountTone: FinanceTone.expense,
    accountFlow: TransactionAccountFlowPresentation(
      out: AccountEndpointPresentation(label: '现金账户', iconKey: 'cash'),
    ),
    badges: [],
    canQuickEdit: true,
  ),
  TransactionRowPresentation(
    transactionId: 'showcase-lending',
    businessPurpose: BusinessPurpose.lending,
    iconKey: null,
    title: '应收增加',
    subtitle: '11:00',
    amount: AdaptiveMoneyTextPresentation(
      preciseText: '500',
      compactText: '500',
    ),
    amountTone: FinanceTone.neutral,
    accountFlow: TransactionAccountFlowPresentation(
      out: AccountEndpointPresentation(label: '现金账户', iconKey: 'cash'),
      in_: AccountEndpointPresentation(label: '应收款'),
    ),
    badges: [],
    canQuickEdit: false,
  ),
  TransactionRowPresentation(
    transactionId: 'showcase-repayment',
    businessPurpose: BusinessPurpose.debtRepayment,
    iconKey: null,
    title: '还款',
    subtitle: '12:00',
    amount: AdaptiveMoneyTextPresentation(
      preciseText: '2000',
      compactText: '2000',
    ),
    amountTone: FinanceTone.neutral,
    accountFlow: TransactionAccountFlowPresentation(
      out: AccountEndpointPresentation(label: '银行卡', iconKey: 'boc_debit_card'),
      in_: AccountEndpointPresentation(label: '借款'),
    ),
    badges: [],
    canQuickEdit: false,
  ),
];

const _largeExpense = Money(minorUnits: -1234567890, currency: Currency.cny);

final sampleLargeExpenseRow = sampleTransactionRows.first.copyWith(
  title: '家庭装修材料及安装服务费',
  supportingText: '客厅和卧室的定制家具、运输和上门安装费用',
  amount: AdaptiveMoneyTextPresentation(
    preciseText: formatMoney(_largeExpense, style: MoneyFormatStyle.plain),
    compactText: formatMoney(_largeExpense, style: MoneyFormatStyle.compact),
  ),
);

const sampleTransactionBadges = <TransactionBadgePresentation>[
  TransactionBadgePresentation(label: '退 12', tone: FinanceTone.income),
  TransactionBadgePresentation(label: '报 45', tone: FinanceTone.info),
  TransactionBadgePresentation(label: '优 3.5', tone: FinanceTone.income),
  TransactionBadgePresentation(label: '不计预算', tone: FinanceTone.equity),
];
