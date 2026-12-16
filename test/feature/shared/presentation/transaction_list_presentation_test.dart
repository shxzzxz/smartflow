import 'package:smartflow/core/money/currency.dart';
import '../../../helper/booking_context_fixtures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/application/shared/app_settings_store.dart';
import 'package:smartflow/application/transaction_view/transaction_view_query_api.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/domain/credit/valobj/installment_enums.dart';
import 'package:smartflow/domain/credit/valobj/repayment_enums.dart';
import 'package:smartflow/domain/orchestration/valobj/advance_enums.dart';
import 'package:smartflow/domain/orchestration/valobj/amortization_enums.dart';
import 'package:smartflow/feature/budget/presentation/budget_transaction_presentation.dart';
import 'package:smartflow/feature/shared/presentation/account_lookup.dart';
import 'package:smartflow/feature/shared/presentation/transaction_avatar_kind.dart';
import 'package:smartflow/feature/shared/presentation/transaction_list_presentation.dart';
import 'package:smartflow/feature/shared/presentation/finance_labels.dart';
import 'package:smartflow/feature/shared/presentation/finance_tone.dart';

void main() {
  group('transaction list presentation', () {
    test('labels the receivable increase primitive in transaction flows', () {
      expect(transactionPurposeLabel(BusinessPurpose.lending), '应收增加');
    });

    test('builds budget transaction rows from category impact amounts', () {
      final groups = budgetTransactionGroups(
        transactions: [_item()],
        accountLookup: _lookup,
        categoryId: 'food',
      );

      expect(groups, hasLength(1));
      expect(groups.single.rows.single.transactionId, 'tx-1');
      expect(groups.single.rows.single.amount.preciseText, '-12.34');
    });

    for (final purpose in [
      BusinessPurpose.transfer,
      BusinessPurpose.debtRepayment,
    ]) {
      test('cashflow contribution uses fee entries for $purpose', () {
        final item = _item(
          businessPurpose: purpose,
          primaryAmount: const Money(minorUnits: 10000, currency: Currency.cny),
          impactsByAccountId: {
            'food': const TransactionAccountImpact(
              debitAmount: Money(minorUnits: 500, currency: Currency.cny),
              creditAmount: Money(minorUnits: 0, currency: Currency.cny),
              netChange: Money(minorUnits: 500, currency: Currency.cny),
            ),
            'cash': const TransactionAccountImpact(
              debitAmount: Money(minorUnits: 0, currency: Currency.cny),
              creditAmount: Money(minorUnits: 10500, currency: Currency.cny),
              netChange: Money(minorUnits: -10500, currency: Currency.cny),
            ),
          },
        );
        final row = buildTransactionRowPresentation(
          item: item,
          accountLookup: _lookup,
          amountSource: const TransactionCashflowImpactAmountSource({'food'}),
        );
        expect(row.amount.preciseText, '-5');
        expect(row.amountTone, FinanceTone.expense);
        expect(row.originalAmountText, isNull);
        final budget = budgetTransactionGroups(
          transactions: [item],
          accountLookup: _lookup,
          categoryId: 'food',
        );
        expect(budget.single.rows.single.amount.preciseText, '-5');
      });
    }

    test(
      'mixed repayment contribution shows the selected income or expense direction',
      () {
        final lookup = AccountLookup({
          ..._lookup.byId,
          'discount': _account('discount', '优惠', type: AccountType.income),
        });
        final item = _item(
          businessPurpose: BusinessPurpose.debtRepayment,
          primaryAmount: const Money(minorUnits: 10400, currency: Currency.cny),
          impactsByAccountId: {
            'food': const TransactionAccountImpact(
              debitAmount: Money(minorUnits: 500, currency: Currency.cny),
              creditAmount: Money(minorUnits: 0, currency: Currency.cny),
              netChange: Money(minorUnits: 500, currency: Currency.cny),
            ),
            'discount': const TransactionAccountImpact(
              debitAmount: Money(minorUnits: 0, currency: Currency.cny),
              creditAmount: Money(minorUnits: 100, currency: Currency.cny),
              netChange: Money(minorUnits: 100, currency: Currency.cny),
            ),
          },
        );
        final expense = buildTransactionRowPresentation(
          item: item,
          accountLookup: lookup,
          amountSource: const TransactionCashflowImpactAmountSource({'food'}),
        );
        final income = buildTransactionRowPresentation(
          item: item,
          accountLookup: lookup,
          amountSource: const TransactionCashflowImpactAmountSource({
            'discount',
          }),
        );
        expect(expense.amount.preciseText, '-5');
        expect(income.amount.preciseText, '+1');
      },
    );

    test('refund contribution follows credit expense entries', () {
      final item = _item(
        businessPurpose: BusinessPurpose.refund,
        impactsByAccountId: {
          'food': const TransactionAccountImpact(
            debitAmount: Money(minorUnits: 0, currency: Currency.cny),
            creditAmount: Money(minorUnits: 500, currency: Currency.cny),
            netChange: Money(minorUnits: -500, currency: Currency.cny),
          ),
        },
      );
      final row = buildTransactionRowPresentation(
        item: item,
        accountLookup: _lookup,
        amountSource: const TransactionCashflowImpactAmountSource({'food'}),
      );
      expect(row.amount.preciseText, '+5');
    });

    test('amortization ownership disables quick edit', () {
      final row = buildTransactionRowPresentation(
        item: _item(
          businessPurpose: BusinessPurpose.dailyExpense,
          ownership: const TransactionOwnership(
            ownerType: orchestrationAmortizationOwnerType,
            ownerId: 'plan',
          ),
        ),
        accountLookup: _lookup,
        amountSource: const TransactionGroupAmountSource(),
      );

      expect(row.title, '餐饮');
      expect(row.canQuickEdit, isFalse);
    });

    test('non-entry amortization recognition uses transaction semantics', () {
      final row = buildTransactionRowPresentation(
        item: _item(
          businessPurpose: BusinessPurpose.dailyExpense,
          categoryAccountId: null,
          ownership: const TransactionOwnership(
            ownerType: orchestrationAmortizationOwnerType,
            ownerId: 'plan',
          ),
        ),
        businessItem: AmortizationBusinessActivityItem(
          activityKey: const BusinessActivityKey(
            type: orchestrationAmortizationOwnerType,
            id: 'plan',
          ),
          itemKey: const BusinessActivityItemKey.transaction('tx-1'),
          role: BusinessActivityItemRole.followUp,
          occurredAt: DateTime(2026, 1, 15),
          projections: [
            AmortizationTransactionProjection(
              transactionId: 'tx-1',
              factKind: AmortizationTransactionFactKind.recognition,
              occurrencePeriodSequence: 2,
              localCategoryAllocations: const [
                AccountAmountAllocation(
                  accountId: 'food',
                  amount: Money(minorUnits: 2000, currency: Currency.cny),
                ),
              ],
            ),
          ],
          kind: AmortizationKind.prepaidExpense,
        ),
        accountLookup: _lookup,
        amountSource: const TransactionGroupAmountSource(),
      );

      expect(row.title, '第 2 期确认');
      expect(row.supportingText, isNull);
      expect(row.iconKey, isNull);
      expect(row.avatarKind, TransactionAvatarKind.amortizationRecognition);
      expect(row.preferCategoryArtwork, isFalse);
    });

    test('multi-projection termination keeps each local title and icon', () {
      const ownership = TransactionOwnership(
        ownerType: orchestrationAmortizationOwnerType,
        ownerId: 'plan',
      );
      final businessItem = AmortizationBusinessActivityItem(
        activityKey: const BusinessActivityKey(
          type: orchestrationAmortizationOwnerType,
          id: 'plan',
        ),
        itemKey: const BusinessActivityItemKey(
          type: 'orchestration.amortization_termination',
          id: 'termination',
        ),
        role: BusinessActivityItemRole.followUp,
        occurredAt: DateTime(2026, 1, 15),
        projections: [
          AmortizationTransactionProjection(
            transactionId: 'termination-recognition',
            factKind: AmortizationTransactionFactKind.terminationRecognition,
            localCategoryAllocations: const [],
          ),
          AmortizationTransactionProjection(
            transactionId: 'termination-return',
            factKind: AmortizationTransactionFactKind.terminationReturn,
            localCategoryAllocations: const [],
          ),
        ],
        kind: AmortizationKind.prepaidExpense,
        terminationId: 'termination',
      );

      final recognition = buildTransactionRowPresentation(
        item: _item(
          id: 'termination-recognition',
          businessPurpose: BusinessPurpose.dailyExpense,
          categoryAccountId: null,
          ownership: ownership,
        ),
        businessItem: businessItem,
        accountLookup: _lookup,
        amountSource: const TransactionGroupAmountSource(),
      );
      final returned = buildTransactionRowPresentation(
        item: _item(
          id: 'termination-return',
          businessPurpose: BusinessPurpose.transfer,
          categoryAccountId: null,
          ownership: ownership,
        ),
        businessItem: businessItem,
        accountLookup: _lookup,
        amountSource: const TransactionGroupAmountSource(),
      );

      expect(recognition.title, '终止确认');
      expect(
        recognition.avatarKind,
        TransactionAvatarKind.amortizationTermination,
      );
      expect(returned.title, '终止退还');
      expect(
        returned.avatarKind,
        TransactionAvatarKind.amortizationTermination,
      );
      expect(
        (businessItem.projectionFor('termination-return')
                as AmortizationTransactionProjection)
            .factKind,
        AmortizationTransactionFactKind.terminationReturn,
      );
    });

    test('amortization entry keeps category and business supporting text', () {
      final row = buildTransactionRowPresentation(
        item: _item(
          businessPurpose: BusinessPurpose.dailyExpense,
          categoryAccountId: null,
          ownership: const TransactionOwnership(
            ownerType: orchestrationAmortizationOwnerType,
            ownerId: 'plan',
          ),
        ),
        businessItem: AmortizationBusinessActivityItem(
          activityKey: const BusinessActivityKey(
            type: orchestrationAmortizationOwnerType,
            id: 'plan',
          ),
          itemKey: const BusinessActivityItemKey(
            type: orchestrationAmortizationOwnerType,
            id: 'plan',
          ),
          role: BusinessActivityItemRole.origin,
          occurredAt: DateTime(2026, 1, 15),
          projections: [
            AmortizationTransactionProjection(
              transactionId: 'tx-1',
              factKind: AmortizationTransactionFactKind.initial,
              localCategoryAllocations: const [
                AccountAmountAllocation(
                  accountId: 'food',
                  amount: Money(minorUnits: 2000, currency: Currency.cny),
                ),
              ],
            ),
          ],
          kind: AmortizationKind.prepaidExpense,
        ),
        accountLookup: _lookup,
        amountSource: const TransactionGroupAmountSource(),
      );

      expect(row.title, '餐饮');
      expect(row.supportingText, '摊销预付');
      expect(row.iconKey, 'meal');
      expect(row.avatarKind, isNull);
      expect(row.preferCategoryArtwork, isTrue);
    });

    test('installment entry keeps category and business supporting text', () {
      final row = buildTransactionRowPresentation(
        item: _item(
          businessPurpose: BusinessPurpose.dailyExpense,
          ownership: const TransactionOwnership(
            ownerType: installmentOwnerType,
            ownerId: 'contract',
          ),
        ),
        businessItem: InstallmentBusinessActivityItem(
          activityKey: const BusinessActivityKey(
            type: installmentOwnerType,
            id: 'contract',
          ),
          itemKey: const BusinessActivityItemKey(
            type: installmentOwnerType,
            id: 'contract',
          ),
          role: BusinessActivityItemRole.origin,
          occurredAt: DateTime(2026, 1, 15),
          projections: const [
            BusinessActivityItemProjection(transactionId: 'tx-1'),
          ],
          installmentType: InstallmentType.purchase,
          factKind: InstallmentTransactionFactKind.purchase,
        ),
        accountLookup: _lookup,
        amountSource: const TransactionGroupAmountSource(),
      );

      expect(row.title, '餐饮');
      expect(row.supportingText, '消费分期');
      expect(row.iconKey, 'meal');
      expect(row.avatarKind, isNull);
    });

    test('non-entry advance collection uses its own title and icon', () {
      final row = buildTransactionRowPresentation(
        item: _item(
          businessPurpose: BusinessPurpose.advanceCollection,
          categoryAccountId: null,
          ownership: const TransactionOwnership(
            ownerType: orchestrationAdvanceOwnerType,
            ownerId: 'advance',
          ),
        ),
        businessItem: AdvanceBusinessActivityItem(
          activityKey: const BusinessActivityKey(
            type: orchestrationAdvanceOwnerType,
            id: 'advance',
          ),
          itemKey: const BusinessActivityItemKey.transaction('tx-1'),
          role: BusinessActivityItemRole.followUp,
          occurredAt: DateTime(2026, 1, 15),
          projections: const [
            BusinessActivityItemProjection(transactionId: 'tx-1'),
          ],
          factKind: AdvanceTransactionFactKind.collection,
          scenario: AdvanceScenario.reimbursement,
          trackingMode: AdvanceTrackingMode.itemized,
        ),
        accountLookup: _lookup,
        amountSource: const TransactionGroupAmountSource(),
      );

      expect(row.title, '垫付到账');
      expect(row.supportingText, isNull);
      expect(row.iconKey, isNull);
      expect(row.avatarKind, TransactionAvatarKind.advanceCollection);
      expect(row.preferCategoryArtwork, isFalse);
    });

    test('prepayment uses its own title and icon without activity summary', () {
      final row = buildTransactionRowPresentation(
        item: _item(
          businessPurpose: BusinessPurpose.debtRepayment,
          categoryAccountId: null,
          ownership: const TransactionOwnership(
            ownerType: creditRepaymentOwnerType,
            ownerId: 'prepayment',
          ),
        ),
        businessItem: RepaymentBusinessActivityItem(
          activityKey: const BusinessActivityKey(
            type: installmentOwnerType,
            id: 'contract',
          ),
          itemKey: const BusinessActivityItemKey(
            type: creditRepaymentOwnerType,
            id: 'prepayment',
          ),
          role: BusinessActivityItemRole.followUp,
          occurredAt: DateTime(2026, 1, 15),
          projections: const [
            BusinessActivityItemProjection(transactionId: 'tx-1'),
          ],
          repaymentId: 'prepayment',
          repaymentType: RepaymentType.prepayment,
          targetType: RepaymentTargetType.contract,
          targetId: 'contract',
        ),
        accountLookup: _lookup,
        amountSource: const TransactionGroupAmountSource(),
      );

      expect(row.title, '提前还款');
      expect(row.supportingText, isNull);
      expect(row.iconKey, isNull);
      expect(row.avatarKind, TransactionAvatarKind.prepayment);
      expect(row.preferCategoryArtwork, isFalse);
    });

    test('groups transactions with daily summaries by descending date', () {
      final jan1 = DateTime(2026, 1, 1, 8);
      final jan2 = DateTime(2026, 1, 2, 9);

      final groups = groupTransactionsByDay(
        accountLookup: _lookup,
        amountSource: const TransactionGroupAmountSource(),
        items: [
          _item(id: 'a', occurredAt: jan1),
          _item(id: 'b', occurredAt: jan2),
        ],
        dailySummaries: [
          DailyCashflowSummary(
            date: DateTime(2026, 1, 1),
            income: const Money(minorUnits: 300, currency: Currency.cny),
            expense: const Money(minorUnits: 100, currency: Currency.cny),
          ),
        ],
      );

      expect(groups.map((group) => group.date), [
        DateTime(2026, 1, 2),
        DateTime(2026, 1, 1),
      ]);
      expect(groups.first.rows.single.transactionId, 'b');
      expect(groups.last.incomeMinor, 300);
      expect(groups.last.expenseMinor, 100);
    });

    test('does not create transaction groups from daily summaries alone', () {
      final groups = groupTransactionsByDay(
        accountLookup: _lookup,
        amountSource: const TransactionGroupAmountSource(),
        items: const [],
        dailySummaries: [
          DailyCashflowSummary(
            date: DateTime(2026, 1, 1),
            income: const Money(minorUnits: 0, currency: Currency.cny),
            expense: const Money(minorUnits: 0, currency: Currency.cny),
          ),
          DailyCashflowSummary(
            date: DateTime(2026, 1, 2),
            income: const Money(minorUnits: 300, currency: Currency.cny),
            expense: const Money(minorUnits: 100, currency: Currency.cny),
          ),
        ],
      );

      expect(groups, isEmpty);
    });

    test('groups controlled row presentations by descending date', () {
      final jan1 = DateTime(2026, 1, 1, 8);
      final jan2 = DateTime(2026, 1, 2, 9);

      final groups = groupTransactionsByDay(
        accountLookup: _lookup,
        amountSource: const TransactionGroupAmountSource(),
        items: [
          _item(id: 'a', occurredAt: jan1),
          _item(id: 'b', occurredAt: jan2),
        ],
        dailySummaries: [
          DailyCashflowSummary(
            date: DateTime(2026, 1, 1),
            income: const Money(minorUnits: 300, currency: Currency.cny),
            expense: const Money(minorUnits: 100, currency: Currency.cny),
          ),
        ],
      );

      expect(groups.map((group) => group.date), [
        DateTime(2026, 1, 2),
        DateTime(2026, 1, 1),
      ]);
      expect(groups.first.rows.single.transactionId, 'b');
      expect(groups.last.rows.single.title, '餐饮');
      expect(groups.last.incomeMinor, 300);
    });

    test('builds row text, tone, account flow, and badges', () {
      final item = _item(
        isExcludedFromStats: true,
        refundedTotal: const Money(minorUnits: 230, currency: Currency.cny),
      );

      final row = buildTransactionRowPresentation(
        item: item,
        accountLookup: _lookup,
        amountSource: const TransactionGroupAmountSource(),
      );

      expect(row.title, '餐饮');
      expect(row.transactionId, 'tx-1');
      expect(row.subtitle, '08:30');
      expect(row.amount.preciseText, '-10.04');
      expect(row.originalAmountText, '-12.34');
      expect(row.amountTone, FinanceTone.expense);
      expect(row.iconKey, 'meal');
      expect(row.accountFlow.out?.label, '现金');
      expect(row.badges.map((badge) => badge.label), ['不计统计']);
      expect(row.canQuickEdit, true);
    });

    test('keeps precise and compact candidates for the primary amount', () {
      final row = buildTransactionRowPresentation(
        item: _item(
          primaryAmount: const Money(
            minorUnits: 123456789,
            currency: Currency.cny,
          ),
        ),
        accountLookup: _lookup,
        amountSource: const TransactionGroupAmountSource(),
      );

      expect(row.amount.preciseText, '-1234567.89');
      expect(row.amount.compactText, '-123.46万');
      expect(row.amount.preciseText, isNot(contains('¥')));
      expect(row.amount.compactText, isNot(contains('¥')));
    });

    test('keeps comparison original amounts compact', () {
      final row = buildTransactionRowPresentation(
        item: _item(
          primaryAmount: const Money(
            minorUnits: 123456789,
            currency: Currency.cny,
          ),
          refundedTotal: const Money(
            minorUnits: 100000,
            currency: Currency.cny,
          ),
        ),
        accountLookup: _lookup,
        amountSource: const TransactionGroupAmountSource(),
      );

      expect(row.amount.preciseText, '-1233567.89');
      expect(row.amount.compactText, '-123.36万');
      expect(row.originalAmountText, '-123.46万');
    });

    for (final scenario in [
      (
        BusinessPurpose.transfer,
        TransactionRole.settlementOut,
        'cash',
        TransactionRole.settlementIn,
        'card',
        '现金 -> 银行卡',
      ),
      (
        BusinessPurpose.lending,
        TransactionRole.settlementOut,
        'cash',
        TransactionRole.receivable,
        'receivable',
        '现金 -> 应收款',
      ),
      (
        BusinessPurpose.borrowing,
        TransactionRole.liability,
        'loan',
        TransactionRole.settlementIn,
        'cash',
        '借款 -> 现金',
      ),
      (
        BusinessPurpose.debtRepayment,
        TransactionRole.settlementOut,
        'cash',
        TransactionRole.liability,
        'loan',
        '现金 -> 借款',
      ),
      (
        BusinessPurpose.receivableCollection,
        TransactionRole.receivable,
        'receivable',
        TransactionRole.settlementIn,
        'cash',
        '应收款 -> 现金',
      ),
    ]) {
      test('shows both account endpoints for ${scenario.$1.name}', () {
        final item = TransactionReadModel(
          bookingRates: testBookingRates(),
          id: 'flow',
          businessPurpose: scenario.$1,
          occurredAt: DateTime(2026, 10, 17),
          primaryAmount: const Money(minorUnits: 10000, currency: Currency.cny),
          isExcludedFromStats: false,
          isExcludedFromBudget: false,
          lines: [
            TransactionLine(
              id: 'out',
              transactionId: 'flow',
              lineNo: 1,
              role: scenario.$2,
              accountId: scenario.$3,
              amount: const Money(minorUnits: 10000, currency: Currency.cny),
            ),
            TransactionLine(
              id: 'in',
              transactionId: 'flow',
              lineNo: 2,
              role: scenario.$4,
              accountId: scenario.$5,
              amount: const Money(minorUnits: 10000, currency: Currency.cny),
            ),
          ],
        );
        final lookup = AccountLookup({
          ..._accounts,
          'receivable': _account('receivable', '应收款', iconKey: 'receivable'),
          'loan': _account(
            'loan',
            '借款',
            type: AccountType.liability,
            iconKey: 'loan',
          ),
        });
        final row = buildTransactionRowPresentation(
          item: item,
          accountLookup: lookup,
          amountSource: const TransactionGroupAmountSource(),
        );
        final flow = row.accountFlow;

        expect(transactionAccountLabel(item, lookup), scenario.$6);
        expect(
          flow.effectiveOutEndpoints.single.label,
          lookup.find(scenario.$3)!.name,
        );
        expect(
          flow.effectiveInEndpoints.single.label,
          lookup.find(scenario.$5)!.name,
        );
        expect(
          flow.effectiveOutEndpoints.single.iconKey,
          lookup.find(scenario.$3)!.iconKey,
        );
        expect(
          flow.effectiveInEndpoints.single.iconKey,
          lookup.find(scenario.$5)!.iconKey,
        );
        expect(flow.separator, '->');
        expect(row.amount.preciseText, '100');
        expect(row.iconKey, isNull);
        expect(row.copyWith(selected: true).businessPurpose, scenario.$1);
      });
    }

    test('shows the receivable account for bad debt', () {
      final item = TransactionReadModel(
        bookingRates: testBookingRates(),
        id: 'bad-debt',
        businessPurpose: BusinessPurpose.badDebt,
        occurredAt: DateTime(2026, 10, 17),
        primaryAmount: const Money(minorUnits: 10000, currency: Currency.cny),
        isExcludedFromStats: false,
        isExcludedFromBudget: false,
        lines: [
          TransactionLine(
            id: 'receivable',
            transactionId: 'bad-debt',
            lineNo: 1,
            role: TransactionRole.receivable,
            accountId: 'receivable',
            amount: const Money(minorUnits: 10000, currency: Currency.cny),
          ),
        ],
      );
      final lookup = AccountLookup({
        'receivable': _account('receivable', '应收款', iconKey: 'receivable'),
      });

      final row = buildTransactionRowPresentation(
        item: item,
        accountLookup: lookup,
        amountSource: const TransactionGroupAmountSource(),
      );

      expect(row.accountFlow.effectiveOutEndpoints.single.label, '应收款');
    });

    test('shows the liability account for debt relief', () {
      final item = TransactionReadModel(
        bookingRates: testBookingRates(),
        id: 'debt-relief',
        businessPurpose: BusinessPurpose.debtRelief,
        occurredAt: DateTime(2026, 10, 17),
        primaryAmount: const Money(minorUnits: 10000, currency: Currency.cny),
        isExcludedFromStats: false,
        isExcludedFromBudget: false,
        lines: [
          TransactionLine(
            id: 'liability',
            transactionId: 'debt-relief',
            lineNo: 1,
            role: TransactionRole.liability,
            accountId: 'payable',
            amount: const Money(minorUnits: 10000, currency: Currency.cny),
          ),
        ],
      );
      final lookup = AccountLookup({
        'payable': _account(
          'payable',
          '应付款',
          type: AccountType.liability,
          iconKey: 'payable',
        ),
      });

      final row = buildTransactionRowPresentation(
        item: item,
        accountLookup: lookup,
        amountSource: const TransactionGroupAmountSource(),
      );

      expect(row.accountFlow.effectiveInEndpoints.single.label, '应付款');
    });

    test('keeps every combined payment account for icon-only rendering', () {
      final item = TransactionReadModel(
        bookingRates: testBookingRates(),
        id: 'combined-payment',
        businessPurpose: BusinessPurpose.dailyExpense,
        occurredAt: DateTime(2026, 1, 1, 8, 30),
        primaryAmount: const Money(minorUnits: 10000, currency: Currency.cny),
        isExcludedFromStats: false,
        isExcludedFromBudget: false,
        lines: const [
          TransactionLine(
            id: 'category',
            transactionId: 'combined-payment',
            lineNo: 1,
            role: TransactionRole.category,
            accountId: 'food',
            amount: Money(minorUnits: 10000, currency: Currency.cny),
          ),
          TransactionLine(
            id: 'cash',
            transactionId: 'combined-payment',
            lineNo: 2,
            role: TransactionRole.settlementOut,
            accountId: 'cash',
            amount: Money(minorUnits: 6000, currency: Currency.cny),
          ),
          TransactionLine(
            id: 'card',
            transactionId: 'combined-payment',
            lineNo: 3,
            role: TransactionRole.settlementOut,
            accountId: 'card',
            amount: Money(minorUnits: 4000, currency: Currency.cny),
          ),
        ],
      );

      final row = buildTransactionRowPresentation(
        item: item,
        accountLookup: _lookup,
        amountSource: const TransactionGroupAmountSource(),
      );

      expect(row.accountFlow.outEndpoints.map((endpoint) => endpoint.label), [
        '现金',
        '银行卡',
      ]);
    });

    test('uses expense and income signs for bad debt and debt relief', () {
      final badDebt = buildTransactionRowPresentation(
        item: _item(businessPurpose: BusinessPurpose.badDebt),
        accountLookup: _lookup,
        amountSource: const TransactionGroupAmountSource(),
      );
      final debtRelief = buildTransactionRowPresentation(
        item: _item(businessPurpose: BusinessPurpose.debtRelief),
        accountLookup: _lookup,
        amountSource: const TransactionGroupAmountSource(),
      );

      expect(badDebt.amount.preciseText, '-12.34');
      expect(badDebt.amountTone, FinanceTone.expense);
      expect(debtRelief.amount.preciseText, '+12.34');
      expect(debtRelief.amountTone, FinanceTone.income);
    });

    test('keeps transaction adjustments out of badges', () {
      final row = buildTransactionRowPresentation(
        item: _item(
          businessPurpose: BusinessPurpose.transfer,
          adjustments: const [
            TransactionAdjustment(
              kind: TransactionAdjustmentKind.transferFee,
              amount: Money(minorUnits: 300, currency: Currency.cny),
            ),
            TransactionAdjustment(
              kind: TransactionAdjustmentKind.transferDiscount,
              amount: Money(minorUnits: 200, currency: Currency.cny),
            ),
          ],
        ),
        accountLookup: _lookup,
        amountSource: const TransactionGroupAmountSource(),
      );

      expect(row.badges, isEmpty);
    });

    test('refund still adjusts the displayed advance amount', () {
      final row = buildTransactionRowPresentation(
        accountLookup: _lookup,
        amountSource: const TransactionGroupAmountSource(),
        item: _item(
          businessPurpose: BusinessPurpose.advance,
          primaryAmount: const Money(minorUnits: 10000, currency: Currency.cny),
          refundedTotal: const Money(minorUnits: 2000, currency: Currency.cny),
          advanceCollectedTotal: const Money(
            minorUnits: 4000,
            currency: Currency.cny,
          ),
        ),
      );

      expect(row.badges, isEmpty);
      expect(row.originalAmountText, '100');
      expect(row.amount.preciseText, '80');
      expect(row.amountTone, FinanceTone.neutral);
    });

    test('keeps advance compensation out of badges', () {
      final row = buildTransactionRowPresentation(
        accountLookup: _lookup,
        amountSource: const TransactionGroupAmountSource(),
        item: _item(
          businessPurpose: BusinessPurpose.advance,
          primaryAmount: const Money(minorUnits: 10000, currency: Currency.cny),
          advanceCollectedTotal: Money.zero(Currency.cny),
          additionalChildren: [
            TransactionReadModel(
              bookingRates: testBookingRates(),
              id: 'close',
              parentTransactionId: 'tx-1',
              businessPurpose: BusinessPurpose.advanceSettlement,
              occurredAt: DateTime(2026, 1, 2),
              primaryAmount: const Money(
                minorUnits: 1000,
                currency: Currency.cny,
              ),
              isExcludedFromStats: false,
              isExcludedFromBudget: false,
              lines: const [
                TransactionLine(
                  id: 'close-compensation',
                  transactionId: 'close',
                  lineNo: 1,
                  role: TransactionRole.advanceCompensationIncome,
                  amount: Money(minorUnits: 1000, currency: Currency.cny),
                ),
              ],
            ),
          ],
        ),
      );

      expect(row.badges, isEmpty);
    });

    test('keeps receivable collection adjustments out of badges', () {
      final row = buildTransactionRowPresentation(
        accountLookup: _lookup,
        amountSource: const TransactionGroupAmountSource(),
        item: _item(
          businessPurpose: BusinessPurpose.receivableCollection,
          adjustments: const [
            TransactionAdjustment(
              kind: TransactionAdjustmentKind.receivableCollectionPrincipal,
              amount: Money(minorUnits: 10000, currency: Currency.cny),
            ),
            TransactionAdjustment(
              kind: TransactionAdjustmentKind.receivableCollectionInterest,
              amount: Money(minorUnits: 500, currency: Currency.cny),
            ),
          ],
        ),
      );

      expect(row.badges, isEmpty);
    });

    test('uses account balance delta in account ledger mode', () {
      final row = buildTransactionRowPresentation(
        item: _item(),
        accountLookup: _lookup,
        amountSource: const TransactionAccountImpactAmountSource('cash'),
      );

      expect(row.amount.preciseText, '-12.34');
      expect(row.amountTone, FinanceTone.neutral);
    });

    test(
      'uses no account label when the settlement account is unavailable',
      () {
        final row = buildTransactionRowPresentation(
          item: _item(impactsByAccountId: const {}),
          accountLookup: _lookup,
          amountSource: const TransactionGroupAmountSource(),
        );

        expect(row.accountFlow.singleEndpoint.label, '无账户');
      },
    );

    test('keeps adjustments orthogonal to account and category amounts', () {
      final parent = _item(
        id: 'parent',
        primaryAmount: const Money(minorUnits: 2000, currency: Currency.cny),
        refundedTotal: const Money(minorUnits: 200, currency: Currency.cny),
        impactsByAccountId: const {
          'food': TransactionAccountImpact(
            debitAmount: Money(minorUnits: 2000, currency: Currency.cny),
            creditAmount: Money(minorUnits: 0, currency: Currency.cny),
            netChange: Money(minorUnits: 2000, currency: Currency.cny),
          ),
          'cash': TransactionAccountImpact(
            debitAmount: Money(minorUnits: 0, currency: Currency.cny),
            creditAmount: Money(minorUnits: 2000, currency: Currency.cny),
            netChange: Money(minorUnits: -2000, currency: Currency.cny),
          ),
        },
      );
      final refund = _item(
        id: 'refund',
        businessPurpose: BusinessPurpose.refund,
        primaryAmount: const Money(minorUnits: 200, currency: Currency.cny),
        impactsByAccountId: const {
          'food': TransactionAccountImpact(
            debitAmount: Money(minorUnits: 0, currency: Currency.cny),
            creditAmount: Money(minorUnits: 200, currency: Currency.cny),
            netChange: Money(minorUnits: -200, currency: Currency.cny),
          ),
          'cash': TransactionAccountImpact(
            debitAmount: Money(minorUnits: 200, currency: Currency.cny),
            creditAmount: Money(minorUnits: 0, currency: Currency.cny),
            netChange: Money(minorUnits: 200, currency: Currency.cny),
          ),
        },
      );

      final groupRow = buildTransactionRowPresentation(
        item: parent,
        accountLookup: _lookup,
        amountSource: const TransactionGroupAmountSource(),
      );
      final accountRows = [parent, refund]
          .map(
            (item) => buildTransactionRowPresentation(
              item: item,
              accountLookup: _lookup,
              amountSource: const TransactionAccountImpactAmountSource('cash'),
            ),
          )
          .toList();
      final categoryRows = [parent, refund]
          .map(
            (item) => buildTransactionRowPresentation(
              item: item,
              accountLookup: _lookup,
              amountSource: const TransactionCategoryImpactAmountSource({
                'food',
              }),
            ),
          )
          .toList();

      expect(groupRow.amount.preciseText, '-18');
      expect(groupRow.originalAmountText, '-20');
      expect(accountRows.map((row) => row.amount.preciseText), ['-20', '+2']);
      expect(categoryRows.map((row) => row.amount.preciseText), ['-20', '+2']);
      expect(categoryRows.first.originalAmountText, isNull);
    });

    test(
      'resolves transfer flow and category metadata from account lookup',
      () {
        final item = _item(
          businessPurpose: BusinessPurpose.transfer,
          impactsByAccountId: const {
            'cash': TransactionAccountImpact(
              debitAmount: Money(minorUnits: 0, currency: Currency.cny),
              creditAmount: Money(minorUnits: 1234, currency: Currency.cny),
              netChange: Money(minorUnits: -1234, currency: Currency.cny),
            ),
            'card': TransactionAccountImpact(
              debitAmount: Money(minorUnits: 1234, currency: Currency.cny),
              creditAmount: Money(minorUnits: 0, currency: Currency.cny),
              netChange: Money(minorUnits: 1234, currency: Currency.cny),
            ),
          },
        );

        final row = buildTransactionRowPresentation(
          item: item,
          accountLookup: _lookup,
          amountSource: const TransactionGroupAmountSource(),
        );

        expect(row.accountFlow.out?.label, '现金');
        expect(row.accountFlow.in_?.label, '银行卡');
      },
    );

    test('labels a transfer funded by multiple accounts', () {
      final base = _item(
        businessPurpose: BusinessPurpose.transfer,
        primaryAmount: const Money(minorUnits: 1000, currency: Currency.cny),
      );
      final item = base.copyWith(
        lines: [
          const TransactionLine(
            id: 'out-1',
            transactionId: 'tx-1',
            lineNo: 1,
            role: TransactionRole.settlementOut,
            accountId: 'cash',
            amount: Money(minorUnits: 400, currency: Currency.cny),
          ),
          const TransactionLine(
            id: 'out-2',
            transactionId: 'tx-1',
            lineNo: 2,
            role: TransactionRole.settlementOut,
            accountId: 'bank',
            amount: Money(minorUnits: 600, currency: Currency.cny),
          ),
          const TransactionLine(
            id: 'in-1',
            transactionId: 'tx-1',
            lineNo: 3,
            role: TransactionRole.settlementIn,
            accountId: 'card',
            amount: Money(minorUnits: 1000, currency: Currency.cny),
          ),
        ],
      );

      expect(transactionAccountLabel(item, _lookup), '多账户');
    });

    test('reflects account metadata changes without rebuilding read model', () {
      final item = _item();
      final renamedLookup = AccountLookup({
        ..._accounts,
        'food': _account(
          'food',
          '外食',
          type: AccountType.expense,
          iconKey: 'fork',
        ),
      });

      final row = buildTransactionRowPresentation(
        item: item,
        accountLookup: renamedLookup,
        amountSource: const TransactionGroupAmountSource(),
      );

      expect(row.title, '外食');
      expect(row.iconKey, 'fork');
    });

    test('formats home comparison captions per selected period metric', () {
      CashflowSummaryPresentation buildFor(CashflowPeriodMetric metric) {
        return buildMonthlySummaryPresentation(
          const CashflowComparison(
            current: CashflowSummary(
              income: Money(minorUnits: 12400 * 100, currency: Currency.cny),
              expense: Money(minorUnits: 3000 * 100, currency: Currency.cny),
            ),
            previousSamePeriod: CashflowSummary(
              income: Money(minorUnits: 0, currency: Currency.cny),
              expense: Money(minorUnits: 6200 * 100, currency: Currency.cny),
            ),
            previousFullPeriod: CashflowSummary(
              income: Money(minorUnits: 6200 * 100, currency: Currency.cny),
              expense: Money(minorUnits: 5000 * 100, currency: Currency.cny),
            ),
          ),
          metric: metric,
        );
      }

      final delta = buildFor(CashflowPeriodMetric.periodDelta);
      expect(delta.metrics[0].caption, '较上月同期 +1.24万');
      expect(delta.metrics[1].caption, '较上月同期 -3200');

      final ratio = buildFor(CashflowPeriodMetric.periodRatio);
      expect(ratio.metrics[0].caption, '较上月同期 --%');
      expect(ratio.metrics[1].caption, '较上月同期 -52%');

      final previousMonth = buildFor(CashflowPeriodMetric.previousMonthRatio);
      expect(previousMonth.metrics[0].caption, '已达上月 200%');
      expect(previousMonth.metrics[1].caption, '已达上月 60%');
    });

    test('shows flat caption for unchanged same-period amount', () {
      final presentation = buildMonthlySummaryPresentation(
        const CashflowComparison(
          current: CashflowSummary(
            income: Money(minorUnits: 1000 * 100, currency: Currency.cny),
            expense: Money(minorUnits: 0, currency: Currency.cny),
          ),
          previousSamePeriod: CashflowSummary(
            income: Money(minorUnits: 1000 * 100, currency: Currency.cny),
            expense: Money(minorUnits: 0, currency: Currency.cny),
          ),
          previousFullPeriod: CashflowSummary(
            income: Money(minorUnits: 1000 * 100, currency: Currency.cny),
            expense: Money(minorUnits: 0, currency: Currency.cny),
          ),
        ),
        metric: CashflowPeriodMetric.periodDelta,
      );

      expect(presentation.metrics[0].caption, '与上月同期持平');
    });

    test('shows signed remaining budget and used percentage', () {
      final presentation = buildMonthlySummaryPresentation(
        const CashflowComparison(
          current: CashflowSummary(
            income: Money(minorUnits: 0, currency: Currency.cny),
            expense: Money(minorUnits: 0, currency: Currency.cny),
          ),
          previousSamePeriod: CashflowSummary(
            income: Money(minorUnits: 0, currency: Currency.cny),
            expense: Money(minorUnits: 0, currency: Currency.cny),
          ),
          previousFullPeriod: CashflowSummary(
            income: Money(minorUnits: 0, currency: Currency.cny),
            expense: Money(minorUnits: 0, currency: Currency.cny),
          ),
        ),
        totalBudget: BudgetProgress(
          id: 'total',
          name: '总预算',
          budget: const Money(minorUnits: 100000, currency: Currency.cny),
          spent: const Money(minorUnits: 120000, currency: Currency.cny),
          sortOrder: 0,
          trend: const [],
        ),
        metric: CashflowPeriodMetric.periodDelta,
      );

      final budget = presentation.metrics[2];
      expect(budget.label, '剩余预算');
      expect(
        budget.amount,
        const Money(minorUnits: -20000, currency: Currency.cny),
      );
      expect(budget.caption, '120%/1000');
    });

    test('amortization uses category identity and standard summary copy', () {
      final item = _businessActivity(
        summary: const AmortizationBusinessActivitySummary(
          kind: AmortizationKind.prepaidExpense,
          status: AmortizationStatus.active,
          originalAmount: Money(minorUnits: 10000, currency: Currency.cny),
          recognizedAmount: Money(minorUnits: 2000, currency: Currency.cny),
          remainingAmount: Money(minorUnits: 8000, currency: Currency.cny),
          postedPeriodCount: 2,
          totalPeriodCount: 5,
        ),
      );

      final row = buildBusinessActivityRowPresentation(
        item: item,
        accountLookup: _lookup,
      );

      expect(row.title, '餐饮');
      expect(row.preferCategoryArtwork, isTrue);
      expect(row.supportingText, '摊销预付 · 已确认 2/5 · 待摊 80');
      expect(row.badges, isEmpty);
    });

    test('amortization uses plan categories when the anchor has no lines', () {
      final item = _businessActivity(
        transaction: _item(
          businessPurpose: BusinessPurpose.transfer,
          categoryAccountId: null,
          impactsByAccountId: const {},
        ),
        summary: const AmortizationBusinessActivitySummary(
          kind: AmortizationKind.prepaidExpense,
          status: AmortizationStatus.active,
          originalAmount: Money(minorUnits: 10000, currency: Currency.cny),
          recognizedAmount: Money(minorUnits: 2000, currency: Currency.cny),
          remainingAmount: Money(minorUnits: 8000, currency: Currency.cny),
          postedPeriodCount: 2,
          totalPeriodCount: 5,
          categoryAccountIds: ['food'],
        ),
      );

      final row = buildBusinessActivityRowPresentation(
        item: item,
        accountLookup: _lookup,
      );

      expect(row.title, '餐饮');
      expect(row.iconKey, 'meal');
      expect(row.preferCategoryArtwork, isTrue);
    });

    test('installments use category identity and remaining principal copy', () {
      final item = _businessActivity(
        summary: const InstallmentBusinessActivitySummary(
          installmentType: InstallmentType.purchase,
          status: InstallmentContractStatus.active,
          principal: Money(minorUnits: 12000, currency: Currency.cny),
          remainingPrincipal: Money(minorUnits: 6000, currency: Currency.cny),
          completedPeriodCount: 1,
          totalPeriodCount: 2,
        ),
      );

      final row = buildBusinessActivityRowPresentation(
        item: item,
        accountLookup: _lookup,
      );

      expect(row.title, '餐饮');
      expect(row.supportingText, '消费分期 · 已还 1/2 · 待还本金 60');
    });

    test('compact mode moves one business summary into badges', () {
      final item = _businessActivity(
        summary: const InstallmentBusinessActivitySummary(
          installmentType: InstallmentType.purchase,
          status: InstallmentContractStatus.active,
          principal: Money(minorUnits: 12000, currency: Currency.cny),
          remainingPrincipal: Money(minorUnits: 6000, currency: Currency.cny),
          completedPeriodCount: 1,
          totalPeriodCount: 2,
        ),
      );

      final row = buildBusinessActivityRowPresentation(
        item: item,
        accountLookup: _lookup,
        displayMode: TransactionListDisplayMode.compact,
      );

      expect(row.title, '餐饮');
      expect(row.supportingText, isNull);
      expect(row.badges.map((badge) => badge.label), ['分期 1/2']);
    });

    test('AA summaries include participant count in both display modes', () {
      final base = _item(
        businessPurpose: BusinessPurpose.advance,
        primaryAmount: const Money(minorUnits: 10000, currency: Currency.cny),
        advanceCollectedTotal: const Money(
          minorUnits: 2000,
          currency: Currency.cny,
        ),
        additionalChildren: [
          TransactionReadModel(
            bookingRates: testBookingRates(),
            id: 'self-borne',
            parentTransactionId: 'tx-1',
            businessPurpose: BusinessPurpose.advanceSettlement,
            occurredAt: DateTime(2026, 1, 2),
            primaryAmount: const Money(
              minorUnits: 2000,
              currency: Currency.cny,
            ),
            isExcludedFromStats: false,
            isExcludedFromBudget: false,
            lines: const [
              TransactionLine(
                id: 'self-borne-category',
                transactionId: 'self-borne',
                lineNo: 1,
                role: TransactionRole.advanceSelfBorne,
                amount: Money(minorUnits: 2000, currency: Currency.cny),
              ),
            ],
          ),
        ],
      );
      final transaction = base.copyWith(
        lines: [
          ...base.lines,
          const TransactionLine(
            id: 'advance-receivable',
            transactionId: 'tx-1',
            lineNo: 9,
            role: TransactionRole.receivable,
            accountId: 'receivable',
            amount: Money(minorUnits: 8000, currency: Currency.cny),
          ),
        ],
      );
      final item = _businessActivity(
        transaction: transaction,
        summary: const AdvanceBusinessActivitySummary(
          scenario: AdvanceScenario.aa,
          trackingMode: AdvanceTrackingMode.itemized,
          outstanding: Money(minorUnits: 6000, currency: Currency.cny),
          isClosed: false,
          aaPeopleCount: 4,
        ),
      );

      final standard = buildBusinessActivityRowPresentation(
        item: item,
        accountLookup: _lookup,
      );
      final compact = buildBusinessActivityRowPresentation(
        item: item,
        accountLookup: _lookup,
        displayMode: TransactionListDisplayMode.compact,
      );

      expect(standard.supportingText, 'AA 4人 · 已到账 20/80 · 自承担 20');
      expect(compact.badges.map((badge) => badge.label), ['AA 4人']);
      expect(compact.supportingText, isNull);
    });

    test('reimbursement uses received over total copy', () {
      final base = _item(
        businessPurpose: BusinessPurpose.advance,
        primaryAmount: const Money(minorUnits: 30000, currency: Currency.cny),
        advanceCollectedTotal: const Money(
          minorUnits: 10000,
          currency: Currency.cny,
        ),
      );
      final transaction = base.copyWith(
        lines: [
          ...base.lines,
          const TransactionLine(
            id: 'reimbursement-receivable',
            transactionId: 'tx-1',
            lineNo: 9,
            role: TransactionRole.receivable,
            accountId: 'receivable',
            amount: Money(minorUnits: 20000, currency: Currency.cny),
          ),
        ],
      );
      final item = _businessActivity(
        transaction: transaction,
        summary: const AdvanceBusinessActivitySummary(
          scenario: AdvanceScenario.reimbursement,
          trackingMode: AdvanceTrackingMode.itemized,
          outstanding: Money(minorUnits: 10000, currency: Currency.cny),
          isClosed: false,
        ),
      );

      final standard = buildBusinessActivityRowPresentation(
        item: item,
        accountLookup: _lookup,
      );
      final compact = buildBusinessActivityRowPresentation(
        item: item,
        accountLookup: _lookup,
        displayMode: TransactionListDisplayMode.compact,
      );

      expect(standard.supportingText, '报销 100/200');
      expect(compact.badges.map((badge) => badge.label), ['报销 100/200']);
    });

    test('refund reduces the advance receivable shown in progress copy', () {
      final base = _item(
        businessPurpose: BusinessPurpose.advance,
        primaryAmount: const Money(minorUnits: 60000, currency: Currency.cny),
        refundedTotal: const Money(minorUnits: 30000, currency: Currency.cny),
        advanceCollectedTotal: Money.zero(Currency.cny),
      );
      final transaction = base.copyWith(
        lines: [
          ...base.lines,
          const TransactionLine(
            id: 'refunded-receivable',
            transactionId: 'tx-1',
            lineNo: 9,
            role: TransactionRole.receivable,
            accountId: 'receivable',
            amount: Money(minorUnits: 60000, currency: Currency.cny),
          ),
        ],
      );
      final item = _businessActivity(
        transaction: transaction,
        summary: const AdvanceBusinessActivitySummary(
          scenario: AdvanceScenario.reimbursement,
          trackingMode: AdvanceTrackingMode.itemized,
          outstanding: Money(minorUnits: 30000, currency: Currency.cny),
          isClosed: false,
        ),
      );

      final standard = buildBusinessActivityRowPresentation(
        item: item,
        accountLookup: _lookup,
      );
      final compact = buildBusinessActivityRowPresentation(
        item: item,
        accountLookup: _lookup,
        displayMode: TransactionListDisplayMode.compact,
      );

      expect(standard.supportingText, '报销 0/300');
      expect(compact.badges.map((badge) => badge.label), ['报销 0/300']);
    });

    test('account-tracked AA keeps participant count in a fallback badge', () {
      final item = _businessActivity(
        summary: const AdvanceBusinessActivitySummary(
          scenario: AdvanceScenario.aa,
          trackingMode: AdvanceTrackingMode.account,
          outstanding: Money(minorUnits: 8000, currency: Currency.cny),
          isClosed: false,
          aaPeopleCount: 4,
        ),
      );

      final row = buildBusinessActivityRowPresentation(
        item: item,
        accountLookup: _lookup,
      );

      expect(row.supportingText, isNull);
      expect(row.badges.map((badge) => badge.label), ['AA 4人']);
    });

    test('account-tracked advances do not reserve a supporting line', () {
      final item = _businessActivity(
        summary: const AdvanceBusinessActivitySummary(
          scenario: AdvanceScenario.reimbursement,
          trackingMode: AdvanceTrackingMode.account,
          outstanding: Money(minorUnits: 8000, currency: Currency.cny),
          isClosed: false,
        ),
      );

      final row = buildBusinessActivityRowPresentation(
        item: item,
        accountLookup: _lookup,
      );

      expect(row.supportingText, isNull);
    });

    test('ordinary ledger items do not reserve a supporting line', () {
      final item = _businessActivity(
        summary: const LedgerBusinessActivitySummary(),
      );

      final row = buildBusinessActivityRowPresentation(
        item: item,
        accountLookup: _lookup,
      );

      expect(row.supportingText, isNull);
    });

    test('builds a transactionless activity row from activity facts', () {
      final activityAt = DateTime(2026, 1, 3, 11, 45);
      final item = _businessActivity(
        summary: const RepaymentBusinessActivitySummary(
          repaymentType: RepaymentType.bill,
          targetType: RepaymentTargetType.bill,
        ),
        includeDisplayTransaction: false,
        activityAt: activityAt,
      );

      final row = buildBusinessActivityRowPresentation(
        item: item,
        accountLookup: _lookup,
      );
      final groups = groupBusinessActivitiesByDay(
        items: [item],
        accountLookup: _lookup,
      );

      expect(row.title, '账单还款');
      expect(row.subtitle, '11:45');
      expect(row.accountFlow.singleEndpoint.label, '无账户');
      expect(row.canOpenTransaction, isFalse);
      expect(row.canQuickEdit, isFalse);
      expect(row.supportingText, '账单还款 · 账单');
      expect(groups.single.date, DateTime(2026, 1, 3));
      expect(groups.single.rows.single.title, '账单还款');
    });
  });
}

final _accounts = <String, Account>{
  'cash': _account('cash', '现金', iconKey: 'cash'),
  'card': _account('card', '银行卡', iconKey: 'card'),
  'food': _account('food', '餐饮', type: AccountType.expense, iconKey: 'meal'),
};
final _lookup = AccountLookup(_accounts);

TransactionReadModel _item({
  String id = 'tx-1',
  DateTime? occurredAt,
  BusinessPurpose businessPurpose = BusinessPurpose.dailyExpense,
  Money primaryAmount = const Money(minorUnits: 1234, currency: Currency.cny),
  bool isExcludedFromStats = false,
  Money? refundedTotal,
  Money? advanceCollectedTotal,
  String? categoryAccountId = 'food',
  Map<String, TransactionAccountImpact>? impactsByAccountId,
  List<TransactionAdjustment> adjustments = const [],
  List<TransactionReadModel> additionalChildren = const [],
  TransactionOwnership? ownership,
}) {
  final refundSummary = refundedTotal == null
      ? null
      : RefundSummary(
          refundedTotal: refundedTotal,
          originalCategoryAllocations: categoryAccountId == null
              ? const []
              : [
                  AccountAmountAllocation(
                    accountId: categoryAccountId,
                    amount: primaryAmount,
                  ),
                ],
          refundedCategoryAllocations: const [],
        );
  final advanceSummary =
      businessPurpose == BusinessPurpose.advance &&
          (refundedTotal != null || advanceCollectedTotal != null)
      ? AdvanceSummary(
          advanceAmount: primaryAmount,
          refundedAmount: refundedTotal ?? Money.zero(Currency.cny),
          receivedAmount: advanceCollectedTotal ?? Money.zero(Currency.cny),
          outstanding:
              primaryAmount -
              (refundedTotal ?? Money.zero(Currency.cny)) -
              (advanceCollectedTotal ?? Money.zero(Currency.cny)),
          isClosed: false,
          advanceRefundedAmount: const Money(
            minorUnits: 0,
            currency: Currency.cny,
          ),
          gapAmount: const Money(minorUnits: 0, currency: Currency.cny),
        )
      : null;
  return TransactionReadModel(
    bookingRates: testBookingRates(),
    id: id,
    businessPurpose: businessPurpose,
    occurredAt: occurredAt ?? DateTime(2026, 1, 1, 8, 30),
    primaryAmount: primaryAmount,
    isExcludedFromStats: isExcludedFromStats,
    isExcludedFromBudget: false,
    ownership: ownership,
    lines: [
      if (categoryAccountId != null)
        TransactionLine(
          id: '$id-category',
          transactionId: id,
          lineNo: 1,
          role: businessPurpose == BusinessPurpose.advance
              ? TransactionRole.advanceExpenseCategory
              : TransactionRole.category,
          accountId: categoryAccountId,
          amount: primaryAmount,
        ),
      if (impactsByAccountId?.isNotEmpty ?? true)
        TransactionLine(
          id: '$id-out',
          transactionId: id,
          lineNo: 2,
          role: TransactionRole.settlementOut,
          accountId: 'cash',
          amount: primaryAmount,
        ),
      if (impactsByAccountId?.isNotEmpty ?? true)
        TransactionLine(
          id: '$id-in',
          transactionId: id,
          lineNo: 3,
          role: TransactionRole.settlementIn,
          accountId: 'card',
          amount: primaryAmount,
        ),
      for (final adjustment in adjustments)
        if (switch (adjustment.kind) {
              TransactionAdjustmentKind.transferFee ||
              TransactionAdjustmentKind.repaymentFee => TransactionRole.fee,
              TransactionAdjustmentKind.repaymentInterest ||
              TransactionAdjustmentKind.receivableCollectionInterest =>
                TransactionRole.interest,
              TransactionAdjustmentKind.transferDiscount ||
              TransactionAdjustmentKind.repaymentDiscount =>
                TransactionRole.discount,
              TransactionAdjustmentKind.receivableCollectionPrincipal =>
                TransactionRole.receivable,
              _ => null,
            }
            case final role?)
          TransactionLine(
            id: '$id-${adjustment.kind.name}',
            transactionId: id,
            lineNo: 4,
            role: role,
            accountId: role == TransactionRole.receivable ? 'cash' : null,
            amount: adjustment.amount,
          ),
    ],
    impactsByAccountId:
        impactsByAccountId ??
        {
          'food': TransactionAccountImpact(
            debitAmount: primaryAmount,
            creditAmount: Money.zero(Currency.cny),
            netChange: primaryAmount,
          ),
          'cash': TransactionAccountImpact(
            debitAmount: Money.zero(Currency.cny),
            creditAmount: primaryAmount,
            netChange: Money(
              minorUnits: -primaryAmount.minorUnits,
              currency: Currency.cny,
            ),
          ),
        },
    children: [
      if (refundedTotal != null)
        TransactionReadModel(
          bookingRates: testBookingRates(),
          id: '$id-refund',
          parentTransactionId: id,
          businessPurpose: BusinessPurpose.refund,
          occurredAt: occurredAt ?? DateTime(2026, 1, 1),
          primaryAmount: refundedTotal,
          isExcludedFromStats: false,
          isExcludedFromBudget: false,
          lines: [
            TransactionLine(
              id: '$id-refund-settlement',
              transactionId: '$id-refund',
              lineNo: 1,
              role: TransactionRole.settlementIn,
              accountId: 'cash',
              amount: refundedTotal,
            ),
          ],
        ),
      if (advanceCollectedTotal != null)
        TransactionReadModel(
          bookingRates: testBookingRates(),
          id: '$id-receipt',
          parentTransactionId: id,
          businessPurpose: BusinessPurpose.advanceCollection,
          occurredAt: occurredAt ?? DateTime(2026, 1, 1),
          primaryAmount: advanceCollectedTotal,
          isExcludedFromStats: false,
          isExcludedFromBudget: false,
          lines: [
            TransactionLine(
              id: '$id-receipt-settlement',
              transactionId: '$id-receipt',
              lineNo: 1,
              role: TransactionRole.settlementIn,
              accountId: 'cash',
              amount: advanceCollectedTotal,
            ),
          ],
        ),
      ...additionalChildren,
    ],
    refundSummary: refundSummary,
    advanceSummary: advanceSummary,
  );
}

BusinessActivityReadModel _businessActivity({
  required BusinessActivitySummary summary,
  TransactionReadModel? transaction,
  bool includeDisplayTransaction = true,
  DateTime? activityAt,
}) {
  final displayTransaction = transaction ?? _item();
  final resolvedActivityAt = activityAt ?? displayTransaction.occurredAt;
  return BusinessActivityReadModel.fromCandidate(
    candidate: BusinessActivityCandidate(
      activityKey: BusinessActivityKey.transactionGroup(displayTransaction.id),
      displayTransactionId: includeDisplayTransaction
          ? displayTransaction.id
          : null,
      activityAt: resolvedActivityAt,
    ),
    displayTransaction: includeDisplayTransaction ? displayTransaction : null,
    summary: summary,
  );
}

Account _account(
  String id,
  String name, {
  AccountType type = AccountType.asset,
  String? iconKey,
}) {
  return Account(
    id: id,
    name: name,
    type: type,
    iconKey: iconKey,
    balance: const Money(minorUnits: 0, currency: Currency.cny),
  );
}
