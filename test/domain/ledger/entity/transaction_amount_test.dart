import 'package:smartflow/core/money/currency.dart';
import '../../../helper/booking_context_fixtures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/domain/ledger/entity/transaction.dart';
import 'package:smartflow/domain/ledger/entity/transaction_group.dart';
import 'package:smartflow/domain/ledger/entity/transaction_line.dart';
import 'package:smartflow/domain/ledger/valobj/ledger_enum.dart';

void main() {
  test('advance receipt and settlement require an advance parent', () {
    for (final purpose in [
      BusinessPurpose.advanceCollection,
      BusinessPurpose.advanceSettlement,
    ]) {
      final transaction = Transaction(
        bookingRates: testBookingRates(),
        id: purpose.name,
        businessPurpose: purpose,
        occurredAt: DateTime(2026, 10, 28),
        primaryAmount: const Money(minorUnits: 1000, currency: Currency.cny),
        isExcludedFromStats: false,
        isExcludedFromBudget: false,
        sourceKind: SourceKind.manual,
      );

      expect(transaction.validateSelf, throwsA(isA<BusinessException>()));
    }
  });

  test('amountOf sums every line for the role', () {
    final transaction = Transaction(
      bookingRates: testBookingRates(),
      id: 'receipt',
      businessPurpose: BusinessPurpose.advanceCollection,
      occurredAt: DateTime(2026, 7, 23),
      primaryAmount: const Money(minorUnits: 9999, currency: Currency.cny),
      isExcludedFromStats: false,
      isExcludedFromBudget: false,
      sourceKind: SourceKind.manual,
      lines: [_line(1, 1200, 'cash'), _line(2, 800, 'bank')],
    );

    expect(
      transaction.amountOf(TransactionRole.settlementIn),
      const Money(minorUnits: 2000, currency: Currency.cny),
    );
  });

  test('accountAllocationsOf preserves every account-bearing line', () {
    final transaction = Transaction(
      bookingRates: testBookingRates(),
      id: 'expense',
      businessPurpose: BusinessPurpose.dailyExpense,
      occurredAt: DateTime(2026, 7, 23),
      primaryAmount: const Money(minorUnits: 2000, currency: Currency.cny),
      isExcludedFromStats: false,
      isExcludedFromBudget: false,
      sourceKind: SourceKind.manual,
      lines: [
        TransactionLine(
          id: 'expense-1',
          transactionId: 'expense',
          lineNo: 1,
          role: TransactionRole.category,
          accountId: 'food',
          amount: const Money(minorUnits: 1200, currency: Currency.cny),
        ),
        TransactionLine(
          id: 'expense-2',
          transactionId: 'expense',
          lineNo: 2,
          role: TransactionRole.category,
          accountId: 'travel',
          amount: const Money(minorUnits: 800, currency: Currency.cny),
        ),
      ],
    );

    expect(
      transaction.accountAllocationsOf(TransactionRole.category),
      hasLength(2),
    );
    expect(
      transaction
          .accountAllocationsOf(TransactionRole.category)
          .map((allocation) => allocation.accountId),
      ['food', 'travel'],
    );
  });

  test('accountAllocationsOf rejects a missing account consistently', () {
    final transaction = Transaction(
      bookingRates: testBookingRates(),
      id: 'expense',
      businessPurpose: BusinessPurpose.dailyExpense,
      occurredAt: DateTime(2026, 7, 23),
      primaryAmount: const Money(minorUnits: 1000, currency: Currency.cny),
      isExcludedFromStats: false,
      isExcludedFromBudget: false,
      sourceKind: SourceKind.manual,
      lines: [
        TransactionLine(
          id: 'expense-1',
          transactionId: 'expense',
          lineNo: 1,
          role: TransactionRole.category,
          amount: const Money(minorUnits: 1000, currency: Currency.cny),
        ),
      ],
    );

    expect(
      () => transaction.accountAllocationsOf(TransactionRole.category),
      throwsA(isA<BusinessException>()),
    );
  });

  test(
    'transaction group totals use settlement lines instead of child headers',
    () {
      final parent = _transaction(
        id: 'parent',
        purpose: BusinessPurpose.advance,
        primaryAmount: 10000,
        receivableAmount: 10000,
      );
      final refund = _transaction(
        id: 'refund',
        purpose: BusinessPurpose.refund,
        primaryAmount: 9999,
        parentId: parent.id,
        settlementAmounts: const [1200, 800],
        receivableAmount: 2000,
      );
      final receipt = _transaction(
        id: 'receipt',
        purpose: BusinessPurpose.advanceCollection,
        primaryAmount: 8888,
        parentId: parent.id,
        settlementAmounts: const [2500, 3500],
      );
      final group = TransactionGroup(
        parentTransaction: parent,
        childTransactions: [refund, receipt],
      );

      expect(
        group.refundedTotal(),
        const Money(minorUnits: 2000, currency: Currency.cny),
      );
      expect(
        group.advanceRefundedTotal(),
        const Money(minorUnits: 2000, currency: Currency.cny),
      );
      expect(
        group.advanceCollectedTotal(),
        const Money(minorUnits: 6000, currency: Currency.cny),
      );
      expect(
        group.refundSummary?.refundedTotal,
        const Money(minorUnits: 2000, currency: Currency.cny),
      );
      expect(
        group.advanceSummary?.refundedAmount,
        const Money(minorUnits: 2000, currency: Currency.cny),
      );
      expect(
        group.advanceSummary?.receivedAmount,
        const Money(minorUnits: 6000, currency: Currency.cny),
      );
      expect(
        group.advanceSummary?.outstanding,
        const Money(minorUnits: 2000, currency: Currency.cny),
      );
    },
  );
}

TransactionLine _line(
  int lineNo,
  int amount,
  String accountId, {
  String transactionId = 'receipt',
}) => TransactionLine(
  id: '$transactionId-$lineNo',
  transactionId: transactionId,
  lineNo: lineNo,
  role: TransactionRole.settlementIn,
  accountId: accountId,
  amount: Money(minorUnits: amount, currency: Currency.cny),
);

Transaction _transaction({
  required String id,
  required BusinessPurpose purpose,
  required int primaryAmount,
  String? parentId,
  List<int> settlementAmounts = const [],
  int? receivableAmount,
}) => Transaction(
  bookingRates: testBookingRates(),
  id: id,
  parentTransactionId: parentId,
  businessPurpose: purpose,
  occurredAt: DateTime(2026, 7, 23),
  primaryAmount: Money(minorUnits: primaryAmount, currency: Currency.cny),
  isExcludedFromStats: false,
  isExcludedFromBudget: false,
  sourceKind: SourceKind.manual,
  lines: [
    for (var index = 0; index < settlementAmounts.length; index++)
      _line(
        index + 1,
        settlementAmounts[index],
        'account-$index',
        transactionId: id,
      ),
    if (receivableAmount != null)
      TransactionLine(
        id: '$id-receivable',
        transactionId: id,
        lineNo: settlementAmounts.length + 1,
        role: TransactionRole.receivable,
        accountId: 'receivable',
        amount: Money(minorUnits: receivableAmount, currency: Currency.cny),
      ),
  ],
);
