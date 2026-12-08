import 'package:smartflow/core/money/currency.dart';
import '../../../../helper/booking_context_fixtures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/domain/ledger/entity/account.dart';
import 'package:smartflow/domain/ledger/entity/transaction.dart';
import 'package:smartflow/domain/ledger/service/posting/posting_engine.dart';
import 'package:smartflow/domain/ledger/service/posting/posting_instruction_resolver.dart';
import 'package:smartflow/domain/ledger/service/posting/posting_rule.dart';
import 'package:smartflow/domain/ledger/valobj/account_amount_allocation.dart';
import 'package:smartflow/domain/ledger/valobj/ledger_enum.dart';
import 'package:smartflow/domain/ledger/valobj/posting_instruction.dart';

import '../../../../helper/sequential_id_generator.dart';
import '../../../../helper/posting_instruction_fixtures.dart';

void main() {
  final occurredAt = DateTime(2026, 8, 1, 9);
  final postedAt = DateTime(2026, 8, 2, 10);
  const systemAccountIds = <SystemKey, String>{
    SystemKey.openingBalance: 'system-opening',
    SystemKey.advanceCompensationIncome: 'system-gap-income',
    SystemKey.interestExpense: 'system-interest-expense',
    SystemKey.feeExpense: 'system-fee-expense',
    SystemKey.discountIncome: 'system-discount-income',
    SystemKey.interestIncome: 'system-interest-income',
    SystemKey.badDebtExpense: 'system-bad-debt-expense',
    SystemKey.debtReliefIncome: 'system-debt-relief-income',
    SystemKey.ghostAccount: 'system-ghost',
  };
  const accountTypes = <String, AccountType>{
    'cash': AccountType.asset,
    'bank': AccountType.asset,
    'receivable': AccountType.asset,
    'liability': AccountType.liability,
    'food': AccountType.expense,
    'travel': AccountType.expense,
    'salary': AccountType.income,
    'bonus': AccountType.income,
  };

  test('advance bad debt resolves to the system expense classification', () {
    expect(roleCarriesAccount(TransactionRole.advanceBadDebtExpense), isFalse);
    expect(
      systemKeyForRole(
        businessPurpose: BusinessPurpose.advanceSettlement,
        role: TransactionRole.advanceBadDebtExpense,
      ),
      SystemKey.badDebtExpense,
    );
  });

  test('posting instructions round-trip through transaction lines', () {
    final engine = PostingEngine(
      idGenerator: SequentialIdGenerator(prefix: 'round-trip'),
    );
    const resolver = DefaultPostingInstructionResolver();
    final instructions = <PostingInstruction>[
      singleExpenseInstruction(
        amount: const Money(minorUnits: 1200, currency: Currency.cny),
        paidFromAccountId: 'cash',
        expenseAccountId: 'food',
        occurredAt: occurredAt,
        postedAt: postedAt,
        counterpartyId: 'merchant',
        note: 'expense',
        isExcludedFromStats: true,
        isExcludedFromBudget: true,
        sourceKind: SourceKind.import,
      ),
      IncomeInstruction(
        bookingRates: testBookingRates(),
        amount: const Money(minorUnits: 2300, currency: Currency.cny),
        categoryAllocations: const [
          AccountAmountAllocation(
            accountId: 'salary',
            amount: Money(minorUnits: 1800, currency: Currency.cny),
          ),
          AccountAmountAllocation(
            accountId: 'bonus',
            amount: Money(minorUnits: 500, currency: Currency.cny),
          ),
        ],
        settlementAllocations: const [
          AccountAmountAllocation(
            accountId: 'bank',
            amount: Money(minorUnits: 2000, currency: Currency.cny),
          ),
          AccountAmountAllocation(
            accountId: 'cash',
            amount: Money(minorUnits: 300, currency: Currency.cny),
          ),
        ],
        occurredAt: occurredAt,
        postedAt: postedAt,
        counterpartyId: 'employer',
        note: 'income',
        isExcludedFromStats: true,
        sourceKind: SourceKind.import,
      ),
      singleAdvanceInstruction(
        amount: const Money(minorUnits: 3400, currency: Currency.cny),
        receivableAccountId: 'receivable',
        paidFromAccountId: 'cash',
        expenseAccountId: 'travel',
        occurredAt: occurredAt,
        postedAt: postedAt,
        counterpartyId: 'hotel',
        note: 'advance',
        sourceKind: SourceKind.import,
      ),
      TransferInstruction.simple(
        bookingRates: testBookingRates(),
        amount: const Money(minorUnits: 4500, currency: Currency.cny),
        fromAccountId: 'cash',
        toAccountId: 'bank',
        feeAmount: const Money(minorUnits: 50, currency: Currency.cny),
        occurredAt: occurredAt,
        postedAt: postedAt,
        counterpartyId: 'bank',
        note: 'transfer',
        sourceKind: SourceKind.import,
      ),
      RepaymentInstruction(
        bookingRates: testBookingRates(),
        principal: const Money(minorUnits: 5000, currency: Currency.cny),
        interest: const Money(minorUnits: 300, currency: Currency.cny),
        fee: const Money(minorUnits: 100, currency: Currency.cny),
        discount: const Money(minorUnits: 50, currency: Currency.cny),
        liabilityAccountId: 'liability',
        paidFromAccountId: 'cash',
        occurredAt: occurredAt,
        postedAt: postedAt,
        counterpartyId: 'lender',
        note: 'repayment',
        sourceKind: SourceKind.import,
      ),
      BorrowingInstruction(
        bookingRates: testBookingRates(),
        amount: const Money(minorUnits: 6100, currency: Currency.cny),
        liabilityAccountId: 'liability',
        receiveAccountId: 'bank',
        occurredAt: occurredAt,
        postedAt: postedAt,
        counterpartyId: 'lender',
        note: 'borrowing',
        sourceKind: SourceKind.import,
      ),
      LendingInstruction(
        bookingRates: testBookingRates(),
        amount: const Money(minorUnits: 7200, currency: Currency.cny),
        receivableAccountId: 'receivable',
        paidFromAccountId: 'cash',
        occurredAt: occurredAt,
        postedAt: postedAt,
        counterpartyId: 'borrower',
        note: 'lending',
        sourceKind: SourceKind.import,
      ),
      ReceivableCollectionInstruction(
        bookingRates: testBookingRates(),
        principal: const Money(minorUnits: 7000, currency: Currency.cny),
        interest: const Money(minorUnits: 300, currency: Currency.cny),
        receivableAccountId: 'receivable',
        receiveAccountId: 'bank',
        occurredAt: occurredAt,
        postedAt: postedAt,
        counterpartyId: 'borrower',
        note: 'collection',
        sourceKind: SourceKind.import,
      ),
      BadDebtInstruction(
        bookingRates: testBookingRates(),
        amount: const Money(minorUnits: 8400, currency: Currency.cny),
        receivableAccountId: 'receivable',
        occurredAt: occurredAt,
        postedAt: postedAt,
        counterpartyId: 'borrower',
        note: 'bad debt',
        isExcludedFromStats: true,
        isExcludedFromBudget: true,
        sourceKind: SourceKind.import,
      ),
      DebtReliefInstruction(
        bookingRates: testBookingRates(),
        amount: const Money(minorUnits: 9500, currency: Currency.cny),
        liabilityAccountId: 'liability',
        occurredAt: occurredAt,
        postedAt: postedAt,
        counterpartyId: 'lender',
        note: 'relief',
        isExcludedFromStats: true,
        sourceKind: SourceKind.import,
      ),
    ];

    for (final instruction in instructions) {
      final transaction = engine.create(
        instruction,
        systemAccountIds: systemAccountIds,
      );
      final withReversedEntries = transaction.copyWith(
        entries: transaction.entries.reversed.toList(),
      );
      final resolved = resolver.resolve(withReversedEntries);
      final recreated = engine.create(
        resolved,
        systemAccountIds: systemAccountIds,
      );

      expect(recreated.businessPurpose, transaction.businessPurpose);
      expect(recreated.primaryAmount, transaction.primaryAmount);
      expect(recreated.occurredAt, transaction.occurredAt);
      expect(recreated.postedAt, transaction.postedAt);
      expect(recreated.counterpartyId, transaction.counterpartyId);
      expect(recreated.note, transaction.note);
      expect(recreated.isExcludedFromStats, transaction.isExcludedFromStats);
      expect(recreated.isExcludedFromBudget, transaction.isExcludedFromBudget);
      expect(recreated.sourceKind, transaction.sourceKind);
      expect(sameLines(recreated.lines, transaction.lines), isTrue);
    }
  });

  test('posting transaction lines is reproducible and idempotent', () {
    final engine = PostingEngine(
      idGenerator: SequentialIdGenerator(prefix: 'replay'),
    );
    final expense = engine.createExpense(
      singleExpenseInstruction(
        amount: const Money(minorUnits: 10000, currency: Currency.cny),
        paidFromAccountId: 'cash',
        expenseAccountId: 'food',
        occurredAt: occurredAt,
      ),
    );
    final advance = engine.createAdvance(
      singleAdvanceInstruction(
        amount: const Money(minorUnits: 10000, currency: Currency.cny),
        receivableAccountId: 'receivable',
        paidFromAccountId: 'cash',
        expenseAccountId: 'travel',
        occurredAt: occurredAt,
      ),
    );
    final advanceRefund = engine.createRefund(
      instruction: singleRefundInstruction(
        parentTransactionId: advance.id,
        amount: const Money(minorUnits: 500, currency: Currency.cny),
        refundToAccountId: 'cash',
        occurredAt: occurredAt,
      ),
      parent: advance,
    );
    final asset = Account(
      id: 'bank',
      name: 'bank',
      type: AccountType.asset,
      balance: const Money(minorUnits: 10000, currency: Currency.cny),
    );
    final transactions = <Transaction>[
      expense,
      engine.createIncome(
        IncomeInstruction(
          bookingRates: testBookingRates(),
          amount: const Money(minorUnits: 1000, currency: Currency.cny),
          categoryAllocations: singleAllocation(
            accountId: 'salary',
            amount: const Money(minorUnits: 1000, currency: Currency.cny),
          ),
          settlementAllocations: singleAllocation(
            accountId: 'bank',
            amount: const Money(minorUnits: 1000, currency: Currency.cny),
          ),
          occurredAt: occurredAt,
        ),
      ),
      engine.createTransfer(
        TransferInstruction.simple(
          bookingRates: testBookingRates(),
          amount: const Money(minorUnits: 1000, currency: Currency.cny),
          fromAccountId: 'cash',
          toAccountId: 'bank',
          feeAmount: const Money(minorUnits: 50, currency: Currency.cny),
          occurredAt: occurredAt,
        ),
        systemAccountIds: systemAccountIds,
      ),
      engine.createRefund(
        instruction: singleRefundInstruction(
          parentTransactionId: expense.id,
          amount: const Money(minorUnits: 500, currency: Currency.cny),
          refundToAccountId: 'cash',
          occurredAt: occurredAt,
        ),
        parent: expense,
      ),
      advance,
      advanceRefund,
      engine.createAdvanceCollection(
        instruction: singleAdvanceCollectionInstruction(
          advanceTransactionId: advance.id,
          amount: const Money(minorUnits: 2000, currency: Currency.cny),
          receivableAccountId: 'receivable',
          receiveAccountId: 'bank',
          occurredAt: occurredAt,
        ),
        advance: advance,
      ),
      engine.createAdvanceSettlement(
        instruction: singleAdvanceSettlementInstruction(
          advanceTransactionId: advance.id,
          actualReceivedAmount: const Money(
            minorUnits: 8500,
            currency: Currency.cny,
          ),
          receivableAccountId: 'receivable',
          receiveAccountId: 'bank',
          occurredAt: occurredAt,
        ),
        advance: advance,
        outstanding: const Money(minorUnits: 8000, currency: Currency.cny),
        gapIncomeAccountId:
            systemAccountIds[SystemKey.advanceCompensationIncome],
      ),
      engine.createRepayment(
        RepaymentInstruction(
          bookingRates: testBookingRates(),
          principal: const Money(minorUnits: 1000, currency: Currency.cny),
          interest: const Money(minorUnits: 100, currency: Currency.cny),
          fee: const Money(minorUnits: 50, currency: Currency.cny),
          discount: const Money(minorUnits: 25, currency: Currency.cny),
          liabilityAccountId: 'liability',
          paidFromAccountId: 'cash',
          occurredAt: occurredAt,
        ),
        systemAccountIds: systemAccountIds,
      ),
      engine.createBorrowing(
        BorrowingInstruction(
          bookingRates: testBookingRates(),
          amount: const Money(minorUnits: 1000, currency: Currency.cny),
          liabilityAccountId: 'liability',
          receiveAccountId: 'bank',
          occurredAt: occurredAt,
        ),
      ),
      engine.createLending(
        LendingInstruction(
          bookingRates: testBookingRates(),
          amount: const Money(minorUnits: 1000, currency: Currency.cny),
          receivableAccountId: 'receivable',
          paidFromAccountId: 'cash',
          occurredAt: occurredAt,
        ),
      ),
      engine.createReceivableCollection(
        ReceivableCollectionInstruction(
          bookingRates: testBookingRates(),
          principal: const Money(minorUnits: 1000, currency: Currency.cny),
          interest: const Money(minorUnits: 100, currency: Currency.cny),
          receivableAccountId: 'receivable',
          receiveAccountId: 'bank',
          occurredAt: occurredAt,
        ),
        systemAccountIds: systemAccountIds,
      ),
      engine.createBadDebt(
        BadDebtInstruction(
          bookingRates: testBookingRates(),
          amount: const Money(minorUnits: 1000, currency: Currency.cny),
          receivableAccountId: 'receivable',
          occurredAt: occurredAt,
        ),
        systemAccountIds: systemAccountIds,
      ),
      engine.createDebtRelief(
        DebtReliefInstruction(
          bookingRates: testBookingRates(),
          amount: const Money(minorUnits: 1000, currency: Currency.cny),
          liabilityAccountId: 'liability',
          occurredAt: occurredAt,
        ),
        systemAccountIds: systemAccountIds,
      ),
      engine.createOpeningBalance(
        instruction: OpeningBalanceInstruction(
          bookingRates: testBookingRates(),
          accountId: asset.id,
          amount: const Money(minorUnits: 1000, currency: Currency.cny),
          occurredAt: occurredAt,
        ),
        account: asset,
        equityAccountId: systemAccountIds[SystemKey.openingBalance]!,
      ),
      engine.createBalanceAdjustment(
        instruction: BalanceAdjustmentInstruction(
          bookingRates: testBookingRates(),
          accountId: asset.id,
          targetBalance: const Money(minorUnits: 9000, currency: Currency.cny),
          occurredAt: occurredAt,
        ),
        account: asset,
        signedDelta: const Money(minorUnits: -1000, currency: Currency.cny),
        equityAccountId: systemAccountIds[SystemKey.openingBalance]!,
      ),
    ];

    expect(
      transactions.map((transaction) => transaction.businessPurpose).toSet(),
      BusinessPurpose.values.toSet(),
    );
    for (final transaction in transactions) {
      final firstReplay = engine.postEntries(
        transactionId: transaction.id,
        businessPurpose: transaction.businessPurpose,
        lines: transaction.lines,
        systemAccountIds: systemAccountIds,
        accountTypes: accountTypes,
      );
      final secondReplay = engine.postEntries(
        transactionId: transaction.id,
        businessPurpose: transaction.businessPurpose,
        lines: transaction.lines,
        systemAccountIds: systemAccountIds,
        accountTypes: accountTypes,
      );

      expect(sameEntries(firstReplay, transaction.entries), isTrue);
      expect(sameEntries(secondReplay, firstReplay), isTrue);
    }
  });
}
