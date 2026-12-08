import 'package:smartflow/core/money/currency.dart';
import '../../../../helper/booking_context_fixtures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/domain/ledger/entity/account.dart';
import 'package:smartflow/domain/ledger/service/posting/posting_engine.dart';
import 'package:smartflow/domain/ledger/service/posting/posting_instruction_resolver.dart';
import 'package:smartflow/domain/ledger/service/posting/posting_rule.dart';
import 'package:smartflow/domain/ledger/valobj/ledger_enum.dart';
import 'package:smartflow/domain/ledger/valobj/account_amount_allocation.dart';
import 'package:smartflow/domain/ledger/valobj/posting_instruction.dart';
import 'package:smartflow/domain/ledger/valobj/transaction_ownership.dart';

import '../../../../helper/sequential_id_generator.dart';
import '../../../../helper/posting_instruction_fixtures.dart';

void main() {
  group('PostingEngine', () {
    test('creates balanced expense transaction', () {
      final engine = PostingEngine(
        idGenerator: SequentialIdGenerator(prefix: 'tx'),
      );

      final transaction = engine.createExpense(
        singleExpenseInstruction(
          amount: Money.parse('12.30', currency: Currency.cny),
          paidFromAccountId: 'cash',
          expenseAccountId: 'food',
          occurredAt: DateTime(2026, 5, 1),
        ),
      );

      expect(transaction.businessPurpose, BusinessPurpose.dailyExpense);
      expect(transaction.postedAt, transaction.occurredAt);
      expect(transaction.lines.map((line) => line.role), [
        TransactionRole.category,
        TransactionRole.settlementOut,
      ]);
      expect(entriesAreBalanced(transaction.entries), isTrue);
      expect(
        transaction.entries.map((entry) => (entry.accountId, entry.direction)),
        containsAll([
          ('food', EntryDirection.debit),
          ('cash', EntryDirection.credit),
        ]),
      );
    });

    test('preserves import source and independent posted time', () {
      final engine = PostingEngine(
        idGenerator: SequentialIdGenerator(prefix: 'tx'),
      );
      final occurredAt = DateTime(2026, 5, 1, 9);
      final postedAt = DateTime(2026, 5, 3, 18);

      final transaction = engine.createExpense(
        singleExpenseInstruction(
          amount: Money.parse('12.30', currency: Currency.cny),
          paidFromAccountId: 'cash',
          expenseAccountId: 'food',
          occurredAt: occurredAt,
          postedAt: postedAt,
          sourceKind: SourceKind.import,
        ),
      );

      expect(transaction.sourceKind, SourceKind.import);
      expect(transaction.occurredAt, occurredAt);
      expect(transaction.postedAt, postedAt);
    });

    test('propagates import metadata to advance children', () {
      final engine = PostingEngine(
        idGenerator: SequentialIdGenerator(prefix: 'tx'),
      );
      final advance = engine.createAdvance(
        singleAdvanceInstruction(
          amount: Money.parse('100.00', currency: Currency.cny),
          receivableAccountId: 'receivable',
          paidFromAccountId: 'cash',
          expenseAccountId: 'travel',
          occurredAt: DateTime(2026, 5, 1),
          postedAt: DateTime(2026, 5, 2),
          sourceKind: SourceKind.import,
        ),
      );
      final receipt = engine.createAdvanceCollection(
        instruction: singleAdvanceCollectionInstruction(
          advanceTransactionId: advance.id,
          amount: Money.parse('100.00', currency: Currency.cny),
          receivableAccountId: 'receivable',
          receiveAccountId: 'bank',
          occurredAt: DateTime(2026, 5, 3),
          postedAt: DateTime(2026, 5, 4),
        ),
        advance: advance,
      );

      expect(advance.sourceKind, SourceKind.import);
      expect(advance.postedAt, DateTime(2026, 5, 2));
      expect(receipt.sourceKind, SourceKind.import);
      expect(receipt.postedAt, DateTime(2026, 5, 4));
    });

    test('allows import opening balance to carry its source kind', () {
      final engine = PostingEngine(
        idGenerator: SequentialIdGenerator(prefix: 'tx'),
      );
      final account = Account(
        id: 'loan',
        name: 'loan',
        type: AccountType.liability,
        balance: Money.zero(Currency.cny),
      );

      final transaction = engine.createOpeningBalance(
        instruction: OpeningBalanceInstruction(
          bookingRates: testBookingRates(),
          accountId: account.id,
          amount: Money.parse('100.00', currency: Currency.cny),
          occurredAt: DateTime(2026, 5, 1),
          postedAt: DateTime(2026, 5, 2),
          sourceKind: SourceKind.import,
        ),
        account: account,
        equityAccountId: 'opening',
      );

      expect(transaction.sourceKind, SourceKind.import);
      expect(transaction.postedAt, DateTime(2026, 5, 2));
    });

    test('creates and resolves interest-only repayment', () {
      final engine = PostingEngine(
        idGenerator: SequentialIdGenerator(prefix: 'tx'),
      );

      final transaction = engine.createRepayment(
        RepaymentInstruction(
          bookingRates: testBookingRates(),
          principal: Money.zero(Currency.cny),
          interest: Money.parse('1.00', currency: Currency.cny),
          liabilityAccountId: 'loan',
          paidFromAccountId: 'cash',
          occurredAt: DateTime(2026, 5, 1),
        ),
        systemAccountIds: const {SystemKey.interestExpense: 'interest-expense'},
      );

      expect(transaction.businessPurpose, BusinessPurpose.debtRepayment);
      expect(entriesAreBalanced(transaction.entries), isTrue);
      expect(transaction.lines.first.role, TransactionRole.liability);
      expect(transaction.lines.first.amount, Money.zero(Currency.cny));
      final resolved = const DefaultPostingInstructionResolver().resolve(
        transaction,
      );
      expect(resolved, isA<RepaymentInstruction>());
      expect(
        (resolved as RepaymentInstruction).principal,
        Money.zero(Currency.cny),
      );
      expect(resolved.liabilityAccountId, 'loan');
      expect(resolved.interest, Money.parse('1.00', currency: Currency.cny));
    });

    test('creates refund inheriting parent reporting flags', () {
      final engine = PostingEngine(
        idGenerator: SequentialIdGenerator(prefix: 'tx'),
      );
      final parent = engine.createExpense(
        singleExpenseInstruction(
          amount: Money.parse('20.00', currency: Currency.cny),
          paidFromAccountId: 'cash',
          expenseAccountId: 'food',
          occurredAt: DateTime(2026, 5, 1),
          isExcludedFromStats: true,
          isExcludedFromBudget: true,
        ),
      );

      final refund = engine.createRefund(
        instruction: singleRefundInstruction(
          parentTransactionId: parent.id,
          amount: Money.parse('8.00', currency: Currency.cny),
          refundToAccountId: 'cash',
          occurredAt: DateTime(2026, 5, 2),
        ),
        parent: parent,
      );

      expect(refund.parentTransactionId, parent.id);
      expect(refund.postedAt, DateTime(2026, 5, 2));
      expect(refund.isExcludedFromStats, isTrue);
      expect(refund.isExcludedFromBudget, isTrue);
      expect(entriesAreBalanced(refund.entries), isTrue);
    });

    test('keeps posting time independent when transaction time changes', () {
      final engine = PostingEngine(
        idGenerator: SequentialIdGenerator(prefix: 'tx'),
      );
      final transaction = engine.createExpense(
        singleExpenseInstruction(
          amount: Money.parse('12.30', currency: Currency.cny),
          paidFromAccountId: 'cash',
          expenseAccountId: 'food',
          occurredAt: DateTime(2026, 5, 1),
        ),
      );
      final postedAt = transaction.postedAt;

      transaction.updateBasicInfo(occurredAt: DateTime(2026, 5, 2));

      expect(transaction.occurredAt, DateTime(2026, 5, 2));
      expect(transaction.postedAt, postedAt);
    });

    test('expense edit patch converts an advance to expense', () {
      final current = singleAdvanceInstruction(
        amount: Money.parse('12.30', currency: Currency.cny),
        receivableAccountId: 'receivable',
        paidFromAccountId: 'cash',
        expenseAccountId: 'food',
        occurredAt: DateTime(2026, 5, 1),
        postedAt: DateTime(2026, 5, 2),
        isExcludedFromStats: true,
        isExcludedFromBudget: true,
      );

      final edited = const ExpenseEditPatch().applyTo(current);

      expect(edited.amount, current.amount);
      expect(edited.settlementAllocations.single.accountId, 'cash');
      expect(edited.categoryAllocations.single.accountId, 'food');
      expect(edited.postedAt, current.postedAt);
      expect(edited.isExcludedFromStats, isTrue);
      expect(edited.isExcludedFromBudget, isTrue);
    });

    test('advance edit patch converts an expense to advance', () {
      final current = singleExpenseInstruction(
        amount: Money.parse('12.30', currency: Currency.cny),
        paidFromAccountId: 'cash',
        expenseAccountId: 'food',
        occurredAt: DateTime(2026, 5, 1),
        postedAt: DateTime(2026, 5, 2),
        isExcludedFromStats: true,
        isExcludedFromBudget: true,
      );

      final edited = const AdvanceEditPatch(
        receivableAccountId: 'receivable',
      ).applyTo(current);

      expect(edited.amount, current.amount);
      expect(edited.receivableAccountId, 'receivable');
      expect(edited.settlementAllocations.single.accountId, 'cash');
      expect(edited.categoryAllocations.single.accountId, 'food');
      expect(edited.postedAt, current.postedAt);
      expect(edited.isExcludedFromStats, isTrue);
      expect(edited.isExcludedFromBudget, isTrue);
    });

    test(
      'transfer edit patch preserves posting time and accepts zero adjustments',
      () {
        const ownership = TransactionOwnership(
          ownerType: 'orchestration.amortization',
          ownerId: 'plan',
        );
        final current = TransferInstruction.simple(
          bookingRates: testBookingRates(),
          amount: Money.parse('12.30', currency: Currency.cny),
          fromAccountId: 'cash',
          toAccountId: 'bank',
          feeAmount: Money.parse('1.00', currency: Currency.cny),
          discountAmount: Money.parse('0.50', currency: Currency.cny),
          occurredAt: DateTime(2026, 5, 1),
          postedAt: DateTime(2026, 5, 2),
          ownership: ownership,
          isExcludedFromStats: true,
          isExcludedFromBudget: true,
        );

        final edited = TransferEditPatch(
          amount: Money.parse('20.00', currency: Currency.cny),
          feeAmount: Money.zero(Currency.cny),
          discountAmount: Money.zero(Currency.cny),
        ).applyTo(current);

        expect(edited.amount, Money.parse('20.00', currency: Currency.cny));
        expect(edited.feeAmount, Money.zero(Currency.cny));
        expect(edited.discountAmount, Money.zero(Currency.cny));
        expect(edited.postedAt, current.postedAt);
        expect(edited.ownership, ownership);
        expect(edited.isExcludedFromStats, isTrue);
        expect(edited.isExcludedFromBudget, isTrue);

        final unchanged = const TransferEditPatch().applyTo(current);
        expect(unchanged.feeAmount, current.feeAmount);
        expect(unchanged.discountAmount, current.discountAmount);
      },
    );

    test('creates a discounted transfer with fee and discount together', () {
      final engine = PostingEngine(
        idGenerator: SequentialIdGenerator(prefix: 'tx'),
      );
      final transaction = engine.createTransfer(
        TransferInstruction.simple(
          bookingRates: testBookingRates(),
          amount: Money.parse('100', currency: Currency.cny),
          fromAccountId: 'cash',
          toAccountId: 'bank',
          feeAmount: Money.parse('5', currency: Currency.cny),
          discountAmount: Money.parse('2', currency: Currency.cny),
          occurredAt: DateTime(2026, 5, 1),
        ),
        systemAccountIds: const {
          SystemKey.feeExpense: 'fee-expense',
          SystemKey.discountIncome: 'discount-income',
        },
      );

      expect(transaction.lines.map((line) => line.role), [
        TransactionRole.settlementOut,
        TransactionRole.settlementIn,
        TransactionRole.fee,
        TransactionRole.discount,
      ]);
      expect(entriesAreBalanced(transaction.entries), isTrue);
      expect(
        transaction.entries
            .singleWhere((entry) => entry.accountId == 'cash')
            .amount,
        Money.parse('103', currency: Currency.cny),
      );
      expect(
        transaction.entries
            .singleWhere((entry) => entry.accountId == 'fee-expense')
            .amount,
        Money.parse('5', currency: Currency.cny),
      );
      expect(
        transaction.entries
            .singleWhere((entry) => entry.accountId == 'discount-income')
            .amount,
        Money.parse('2', currency: Currency.cny),
      );
    });

    test(
      'transfer discount reduces source while recipient gets full amount',
      () {
        final engine = PostingEngine(
          idGenerator: SequentialIdGenerator(prefix: 'tx'),
        );
        final transaction = engine.createTransfer(
          TransferInstruction.simple(
            bookingRates: testBookingRates(),
            amount: Money.parse('10000', currency: Currency.cny),
            fromAccountId: 'cash',
            toAccountId: 'bank',
            discountAmount: Money.parse('5', currency: Currency.cny),
            occurredAt: DateTime(2026, 5, 1),
          ),
          systemAccountIds: const {SystemKey.discountIncome: 'discount-income'},
        );

        expect(entriesAreBalanced(transaction.entries), isTrue);
        expect(
          transaction.entries
              .singleWhere((entry) => entry.accountId == 'cash')
              .amount,
          Money.parse('9995', currency: Currency.cny),
        );
        expect(
          transaction.entries
              .singleWhere((entry) => entry.accountId == 'bank')
              .amount,
          Money.parse('10000', currency: Currency.cny),
        );
      },
    );

    test('rejects transfer discount above the transfer amount', () {
      final engine = PostingEngine(
        idGenerator: SequentialIdGenerator(prefix: 'tx'),
      );

      expect(
        () => engine.createTransfer(
          TransferInstruction.simple(
            bookingRates: testBookingRates(),
            amount: Money.parse('100', currency: Currency.cny),
            fromAccountId: 'cash',
            toAccountId: 'bank',
            discountAmount: Money.parse('101', currency: Currency.cny),
            occurredAt: DateTime(2026, 5, 1),
          ),
          systemAccountIds: const {SystemKey.discountIncome: 'discount-income'},
        ),
        throwsA(isA<BusinessException>()),
      );
    });

    test('creates a balanced transfer from multiple accounts', () {
      final engine = PostingEngine(
        idGenerator: SequentialIdGenerator(prefix: 'tx'),
      );
      final transaction = engine.createTransfer(
        TransferInstruction(
          bookingRates: testBookingRates(),
          amount: const Money(minorUnits: 30000, currency: Currency.cny),
          outgoingAllocations: const [
            AccountAmountAllocation(
              accountId: 'cash',
              amount: Money(minorUnits: 10000, currency: Currency.cny),
            ),
            AccountAmountAllocation(
              accountId: 'bank',
              amount: Money(minorUnits: 20000, currency: Currency.cny),
            ),
          ],
          incomingAllocations: singleAllocation(
            accountId: 'prepaid',
            amount: const Money(minorUnits: 30000, currency: Currency.cny),
          ),
          occurredAt: DateTime(2026, 5, 1),
        ),
      );

      expect(transaction.linesOf(TransactionRole.settlementOut), hasLength(2));
      expect(transaction.linesOf(TransactionRole.settlementIn), hasLength(1));
      expect(entriesAreBalanced(transaction.entries), isTrue);
      expect(
        transaction.entries
            .where((entry) => entry.accountId == 'prepaid')
            .single
            .direction,
        EntryDirection.debit,
      );
      expect(
        transaction.entries
            .where(
              (entry) => entry.accountId == 'cash' || entry.accountId == 'bank',
            )
            .map((entry) => entry.direction),
        everyElement(EntryDirection.credit),
      );

      final resolved = const DefaultPostingInstructionResolver().resolve(
        transaction,
      );
      expect(resolved, isA<TransferInstruction>());
      expect(
        (resolved as TransferInstruction).outgoingAllocations.map(
          (allocation) => (allocation.accountId, allocation.amount.minorUnits),
        ),
        [('cash', 10000), ('bank', 20000)],
      );
    });

    test('rejects a fee when multiple accounts fund one transfer', () {
      final engine = PostingEngine(
        idGenerator: SequentialIdGenerator(prefix: 'tx'),
      );

      expect(
        () => engine.createTransfer(
          TransferInstruction(
            bookingRates: testBookingRates(),
            amount: const Money(minorUnits: 30000, currency: Currency.cny),
            outgoingAllocations: const [
              AccountAmountAllocation(
                accountId: 'cash',
                amount: Money(minorUnits: 10000, currency: Currency.cny),
              ),
              AccountAmountAllocation(
                accountId: 'bank',
                amount: Money(minorUnits: 20000, currency: Currency.cny),
              ),
            ],
            incomingAllocations: singleAllocation(
              accountId: 'prepaid',
              amount: const Money(minorUnits: 30000, currency: Currency.cny),
            ),
            feeAmount: const Money(minorUnits: 500, currency: Currency.cny),
            occurredAt: DateTime(2026, 5, 1),
          ),
          systemAccountIds: const {SystemKey.feeExpense: 'fee-expense'},
        ),
        throwsA(isA<BusinessException>()),
      );
    });

    test('repayment edit patch preserves posting time', () {
      final current = RepaymentInstruction(
        bookingRates: testBookingRates(),
        principal: Money.parse('100.00', currency: Currency.cny),
        liabilityAccountId: 'loan',
        paidFromAccountId: 'cash',
        occurredAt: DateTime(2026, 5, 1),
        postedAt: DateTime(2026, 5, 2),
      );

      final edited = RepaymentEditPatch(
        principal: Money.parse('80.00', currency: Currency.cny),
      ).applyTo(current);

      expect(edited.principal, Money.parse('80.00', currency: Currency.cny));
      expect(edited.postedAt, current.postedAt);
    });

    test('refund edit patch preserves posting time', () {
      final current = RefundInstruction(
        bookingRates: testBookingRates(),
        parentTransactionId: 'parent',
        amount: Money.parse('12.30', currency: Currency.cny),
        categoryAllocations: const [
          AccountAmountAllocation(
            accountId: 'food',
            amount: Money(minorUnits: 1230, currency: Currency.cny),
          ),
        ],
        settlementAllocations: singleAllocation(
          accountId: 'cash',
          amount: Money.parse('12.30', currency: Currency.cny),
        ),
        occurredAt: DateTime(2026, 5, 1),
        postedAt: DateTime(2026, 5, 2),
      );

      final edited = RefundEditPatch(
        amount: Money.parse('10.00', currency: Currency.cny),
      ).applyTo(current);

      expect(edited.amount, Money.parse('10.00', currency: Currency.cny));
      expect(
        edited.categoryAllocations.single.amount,
        Money.parse('10.00', currency: Currency.cny),
      );
      expect(
        edited.settlementAllocations.single.amount,
        Money.parse('10.00', currency: Currency.cny),
      );
      expect(edited.postedAt, current.postedAt);
    });

    test('advance children inherit parent reporting flags', () {
      final engine = PostingEngine(
        idGenerator: SequentialIdGenerator(prefix: 'tx'),
      );
      final advance = engine.createAdvance(
        singleAdvanceInstruction(
          amount: Money.parse('100.00', currency: Currency.cny),
          receivableAccountId: 'receivable',
          paidFromAccountId: 'cash',
          expenseAccountId: 'travel',
          occurredAt: DateTime(2026, 5, 1),
          isExcludedFromStats: true,
          isExcludedFromBudget: true,
        ),
      );

      final receipt = engine.createAdvanceCollection(
        instruction: singleAdvanceCollectionInstruction(
          advanceTransactionId: advance.id,
          amount: Money.parse('20.00', currency: Currency.cny),
          receivableAccountId: 'receivable',
          receiveAccountId: 'bank',
          occurredAt: DateTime(2026, 5, 2),
        ),
        advance: advance,
      );
      final close = engine.createAdvanceSettlement(
        instruction: singleAdvanceSettlementInstruction(
          advanceTransactionId: advance.id,
          actualReceivedAmount: Money.parse('80.00', currency: Currency.cny),
          receivableAccountId: 'receivable',
          receiveAccountId: 'bank',
          occurredAt: DateTime(2026, 5, 3),
        ),
        advance: advance,
        outstanding: Money.parse('80.00', currency: Currency.cny),
        gapIncomeAccountId: null,
      );

      expect(receipt.isExcludedFromStats, isTrue);
      expect(receipt.isExcludedFromBudget, isTrue);
      expect(close.isExcludedFromStats, isTrue);
      expect(close.isExcludedFromBudget, isTrue);
    });

    test('zero-cash advance close keeps zero primary amount', () {
      final engine = PostingEngine(
        idGenerator: SequentialIdGenerator(prefix: 'tx'),
      );
      final advance = engine.createAdvance(
        singleAdvanceInstruction(
          amount: Money.parse('100.00', currency: Currency.cny),
          receivableAccountId: 'receivable',
          paidFromAccountId: 'cash',
          expenseAccountId: 'travel',
          occurredAt: DateTime(2026, 5, 1),
        ),
      );

      final close = engine.createAdvanceSettlement(
        instruction: singleAdvanceSettlementInstruction(
          advanceTransactionId: advance.id,
          actualReceivedAmount: Money.zero(Currency.cny),
          receivableAccountId: 'receivable',
          receiveAccountId: 'bank',
          occurredAt: DateTime(2026, 5, 2),
          gapExpenseAllocations: singleAllocation(
            accountId: 'travel',
            amount: Money.parse('100.00', currency: Currency.cny),
          ),
        ),
        advance: advance,
        outstanding: Money.parse('100.00', currency: Currency.cny),
        gapIncomeAccountId: null,
      );

      expect(close.primaryAmount, Money.zero(Currency.cny));
      expect(
        close.lines
            .singleWhere((line) => line.role == TransactionRole.settlementIn)
            .amount,
        Money.zero(Currency.cny),
      );
      expect(close.entries.any((entry) => entry.accountId == 'bank'), isFalse);
      expect(
        close.entries.every(
          (entry) => entry.amount != Money.zero(Currency.cny),
        ),
        isTrue,
      );
    });

    test('requires explicit gap allocations when a close is short', () {
      final engine = PostingEngine(
        idGenerator: SequentialIdGenerator(prefix: 'tx'),
      );
      final advance = engine.createAdvance(
        AdvanceInstruction(
          bookingRates: testBookingRates(),
          amount: Money.parse('100.00', currency: Currency.cny),
          advanceAmount: Money.parse('100.00', currency: Currency.cny),
          receivableAccountId: 'receivable',
          categoryAllocations: singleAllocation(
            accountId: 'food',
            amount: Money.parse('100.00', currency: Currency.cny),
          ),
          settlementAllocations: singleAllocation(
            accountId: 'cash',
            amount: Money.parse('100.00', currency: Currency.cny),
          ),
          occurredAt: DateTime(2026, 5, 1),
          ownership: const TransactionOwnership(
            ownerType: 'orchestration.advance',
            ownerId: 'case',
          ),
        ),
      );

      expect(
        () => engine.createAdvanceSettlement(
          instruction: singleAdvanceSettlementInstruction(
            advanceTransactionId: advance.id,
            actualReceivedAmount: Money.parse('80.00', currency: Currency.cny),
            receivableAccountId: 'receivable',
            receiveAccountId: 'bank',
            occurredAt: DateTime(2026, 5, 2),
          ),
          advance: advance,
          outstanding: Money.parse('100.00', currency: Currency.cny),
          gapIncomeAccountId: null,
        ),
        throwsA(isA<BusinessException>()),
      );

      final close = engine.createAdvanceSettlement(
        instruction: singleAdvanceSettlementInstruction(
          advanceTransactionId: advance.id,
          actualReceivedAmount: Money.parse('80.00', currency: Currency.cny),
          receivableAccountId: 'receivable',
          receiveAccountId: 'bank',
          occurredAt: DateTime(2026, 5, 2),
          gapExpenseAllocations: const [
            AccountAmountAllocation(
              accountId: 'food',
              amount: Money(minorUnits: 1000, currency: Currency.cny),
            ),
            AccountAmountAllocation(
              accountId: 'travel',
              amount: Money(minorUnits: 1000, currency: Currency.cny),
            ),
          ],
        ),
        advance: advance,
        outstanding: Money.parse('100.00', currency: Currency.cny),
        gapIncomeAccountId: null,
      );

      expect(
        close.lines
            .where((line) => line.role == TransactionRole.advanceSelfBorne)
            .map((line) => line.accountId),
        ['food', 'travel'],
      );
    });
  });
}
