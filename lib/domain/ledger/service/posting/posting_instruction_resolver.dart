import 'package:smartflow/core/money/money.dart';
import '../../entity/transaction.dart';
import '../../valobj/ledger_enum.dart';
import '../../valobj/ledger_violation_reason.dart';
import '../../valobj/posting_instruction.dart';

/// `Instruction → 分项` 的逆。分项是过账输入的持久化形态,因此这里是纯查表:
/// 不读分录,也不依赖分录顺序。
abstract interface class PostingInstructionResolver {
  PostingInstruction resolve(Transaction transaction);

  RefundInstruction resolveRefund(Transaction transaction);
}

class DefaultPostingInstructionResolver implements PostingInstructionResolver {
  const DefaultPostingInstructionResolver();

  @override
  PostingInstruction resolve(Transaction transaction) {
    return switch (transaction.businessPurpose) {
      BusinessPurpose.dailyExpense => _resolveExpense(transaction),
      BusinessPurpose.dailyIncome => _resolveIncome(transaction),
      BusinessPurpose.advance => _resolveAdvance(transaction),
      BusinessPurpose.transfer => _resolveTransfer(transaction),
      BusinessPurpose.debtRepayment => _resolveRepayment(transaction),
      BusinessPurpose.borrowing => _resolveBorrowing(transaction),
      BusinessPurpose.lending => _resolveLending(transaction),
      BusinessPurpose.receivableCollection => _resolveCollection(transaction),
      BusinessPurpose.badDebt => _resolveBadDebt(transaction),
      BusinessPurpose.debtRelief => _resolveDebtRelief(transaction),
      _ =>
        LedgerViolationReason.unsupportedPostingInstructionResolution
            .throwException(
              message:
                  'Cannot resolve ${transaction.businessPurpose.name} as a '
                  'posting instruction.',
            ),
    };
  }

  @override
  RefundInstruction resolveRefund(Transaction transaction) {
    if (transaction.businessPurpose != BusinessPurpose.refund ||
        transaction.parentTransactionId == null) {
      return LedgerViolationReason.refundTransactionRequired.throwException(
        message: 'A refund transaction is required.',
      );
    }
    final settlements = transaction.accountAllocationsOf(
      TransactionRole.settlementIn,
    );
    final refundOffsets = transaction.accountAllocationsOf(
      TransactionRole.refundOffset,
    );
    final advanceCategories = transaction.accountAllocationsOf(
      TransactionRole.advanceExpenseCategory,
    );
    final selfBorneAllocations = transaction.accountAllocationsOf(
      TransactionRole.advanceSelfBorne,
    );
    // Ordinary refunds use refundOffset for their category allocations;
    // advance refunds use advanceExpenseCategory. Both are independent from
    // settlementIn.
    final categories = advanceCategories.isNotEmpty
        ? advanceCategories
        : refundOffsets;
    if (settlements.isEmpty || categories.isEmpty) {
      return LedgerViolationReason.refundToAccountNotFound.throwException(
        message: 'Refund allocations cannot be resolved.',
      );
    }
    return RefundInstruction(
      bookingRates: transaction.bookingRates,
      bookId: transaction.bookId,
      parentTransactionId: transaction.parentTransactionId!,
      amount: transaction.primaryAmount,
      categoryAllocations: categories,
      selfBorneAllocations: selfBorneAllocations,
      settlementAllocations: settlements,
      occurredAt: transaction.occurredAt,
      postedAt: transaction.postedAt,
      counterpartyId: transaction.counterpartyId,
      note: transaction.note,
    );
  }

  ExpenseInstruction _resolveExpense(Transaction transaction) {
    final categories = transaction.accountAllocationsOf(
      TransactionRole.category,
    );
    final settlements = transaction.accountAllocationsOf(
      TransactionRole.settlementOut,
    );
    if (categories.isEmpty || settlements.isEmpty) {
      return LedgerViolationReason.expenseInstructionUnresolvable
          .throwException(message: 'Expense accounts cannot be resolved.');
    }
    return ExpenseInstruction(
      bookingRates: transaction.bookingRates,
      bookId: transaction.bookId,
      amount: transaction.primaryAmount,
      categoryAllocations: categories,
      settlementAllocations: settlements,
      occurredAt: transaction.occurredAt,
      postedAt: transaction.postedAt,
      counterpartyId: transaction.counterpartyId,
      note: transaction.note,
      isExcludedFromStats: transaction.isExcludedFromStats,
      isExcludedFromBudget: transaction.isExcludedFromBudget,
      sourceKind: transaction.sourceKind,
      ownership: transaction.ownership,
    );
  }

  IncomeInstruction _resolveIncome(Transaction transaction) {
    final categories = transaction.accountAllocationsOf(
      TransactionRole.category,
    );
    final settlements = transaction.accountAllocationsOf(
      TransactionRole.settlementIn,
    );
    if (categories.isEmpty || settlements.isEmpty) {
      return LedgerViolationReason.incomeInstructionUnresolvable.throwException(
        message: 'Income accounts cannot be resolved.',
      );
    }
    return IncomeInstruction(
      bookingRates: transaction.bookingRates,
      bookId: transaction.bookId,
      amount: transaction.primaryAmount,
      categoryAllocations: categories,
      settlementAllocations: settlements,
      occurredAt: transaction.occurredAt,
      postedAt: transaction.postedAt,
      counterpartyId: transaction.counterpartyId,
      note: transaction.note,
      isExcludedFromStats: transaction.isExcludedFromStats,
      isExcludedFromBudget: transaction.isExcludedFromBudget,
      sourceKind: transaction.sourceKind,
      ownership: transaction.ownership,
    );
  }

  AdvanceInstruction _resolveAdvance(Transaction transaction) {
    final categories = transaction.accountAllocationsOf(
      TransactionRole.advanceExpenseCategory,
    );
    final selfBorne = transaction.accountAllocationsOf(
      TransactionRole.advanceSelfBorne,
    );
    final receivableAccountId = transaction.accountOf(
      TransactionRole.receivable,
    );
    final advanceAmount = transaction.amountOf(TransactionRole.receivable);
    final settlements = transaction.accountAllocationsOf(
      TransactionRole.settlementOut,
    );
    if (receivableAccountId == null ||
        advanceAmount == null ||
        settlements.isEmpty) {
      return LedgerViolationReason.advanceInstructionUnresolvable
          .throwException(message: 'Advance accounts cannot be resolved.');
    }
    return AdvanceInstruction(
      bookingRates: transaction.bookingRates,
      bookId: transaction.bookId,
      amount: transaction.primaryAmount,
      advanceAmount: advanceAmount,
      receivableAccountId: receivableAccountId,
      categoryAllocations: categories,
      selfBorneAllocations: selfBorne,
      settlementAllocations: settlements,
      occurredAt: transaction.occurredAt,
      postedAt: transaction.postedAt,
      counterpartyId: transaction.counterpartyId,
      note: transaction.note,
      isExcludedFromStats: transaction.isExcludedFromStats,
      isExcludedFromBudget: transaction.isExcludedFromBudget,
      sourceKind: transaction.sourceKind,
      ownership: transaction.ownership,
    );
  }

  TransferInstruction _resolveTransfer(Transaction transaction) {
    final outgoingAllocations = transaction.accountAllocationsOf(
      TransactionRole.settlementOut,
    );
    final incomingAllocations = transaction.accountAllocationsOf(
      TransactionRole.settlementIn,
    );
    if (outgoingAllocations.isEmpty || incomingAllocations.isEmpty) {
      return LedgerViolationReason.transferInstructionUnresolvable
          .throwException(message: 'Transfer accounts cannot be resolved.');
    }
    return TransferInstruction(
      bookingRates: transaction.bookingRates,
      incomingAmount: transaction.amountOf(TransactionRole.settlementIn),
      bookId: transaction.bookId,
      amount: transaction.primaryAmount,
      outgoingAllocations: outgoingAllocations,
      incomingAllocations: incomingAllocations,
      feeAmount: transaction.amountOf(TransactionRole.fee),
      discountAmount: transaction.amountOf(TransactionRole.discount),
      occurredAt: transaction.occurredAt,
      postedAt: transaction.postedAt,
      counterpartyId: transaction.counterpartyId,
      note: transaction.note,
      ownership: transaction.ownership,
      isExcludedFromStats: transaction.isExcludedFromStats,
      isExcludedFromBudget: transaction.isExcludedFromBudget,
      sourceKind: transaction.sourceKind,
    );
  }

  BorrowingInstruction _resolveBorrowing(Transaction transaction) {
    final liabilityAccountId = transaction.accountOf(TransactionRole.liability);
    final receiveAccountId = transaction.accountOf(
      TransactionRole.settlementIn,
    );
    if (receiveAccountId == null || liabilityAccountId == null) {
      return LedgerViolationReason.borrowingInstructionUnresolvable
          .throwException(message: 'Borrowing accounts cannot be resolved.');
    }
    return BorrowingInstruction(
      bookingRates: transaction.bookingRates,
      bookId: transaction.bookId,
      amount: transaction.primaryAmount,
      liabilityAccountId: liabilityAccountId,
      receiveAccountId: receiveAccountId,
      occurredAt: transaction.occurredAt,
      postedAt: transaction.postedAt,
      counterpartyId: transaction.counterpartyId,
      note: transaction.note,
      ownership: transaction.ownership,
      sourceKind: transaction.sourceKind,
    );
  }

  RepaymentInstruction _resolveRepayment(Transaction transaction) {
    final principal = transaction.amountOf(TransactionRole.liability);
    final liabilityAccountId = transaction.accountOf(TransactionRole.liability);
    final paidFromAccountId = transaction.accountOf(
      TransactionRole.settlementOut,
    );
    if (principal == null ||
        liabilityAccountId == null ||
        paidFromAccountId == null) {
      return LedgerViolationReason.repaymentInstructionUnresolvable
          .throwException(message: 'Repayment accounts cannot be resolved.');
    }
    return RepaymentInstruction(
      bookingRates: transaction.bookingRates,
      bookId: transaction.bookId,
      principal: principal,
      interest: transaction.amountOf(TransactionRole.interest),
      fee: transaction.amountOf(TransactionRole.fee),
      discount: transaction.amountOf(TransactionRole.discount),
      liabilityAccountId: liabilityAccountId,
      paidFromAccountId: paidFromAccountId,
      occurredAt: transaction.occurredAt,
      postedAt: transaction.postedAt,
      counterpartyId: transaction.counterpartyId,
      note: transaction.note,
      ownership: transaction.ownership,
      sourceKind: transaction.sourceKind,
    );
  }

  LendingInstruction _resolveLending(Transaction transaction) {
    final receivableAccountId = transaction.accountOf(
      TransactionRole.receivable,
    );
    final paidFromAccountId = transaction.accountOf(
      TransactionRole.settlementOut,
    );
    if (receivableAccountId == null || paidFromAccountId == null) {
      return LedgerViolationReason.lendingInstructionUnresolvable
          .throwException(message: 'Lending accounts cannot be resolved.');
    }
    return LendingInstruction(
      bookingRates: transaction.bookingRates,
      bookId: transaction.bookId,
      amount: transaction.primaryAmount,
      receivableAccountId: receivableAccountId,
      paidFromAccountId: paidFromAccountId,
      occurredAt: transaction.occurredAt,
      postedAt: transaction.postedAt,
      counterpartyId: transaction.counterpartyId,
      note: transaction.note,
      sourceKind: transaction.sourceKind,
    );
  }

  ReceivableCollectionInstruction _resolveCollection(Transaction transaction) {
    final principal = transaction.amountOf(TransactionRole.receivable);
    final receivableAccountId = transaction.accountOf(
      TransactionRole.receivable,
    );
    final receiveAccountId = transaction.accountOf(
      TransactionRole.settlementIn,
    );
    if (principal == null ||
        receivableAccountId == null ||
        receiveAccountId == null) {
      return LedgerViolationReason.receivableCollectionInstructionUnresolvable
          .throwException(
            message: 'Receivable collection accounts cannot be resolved.',
          );
    }
    return ReceivableCollectionInstruction(
      bookingRates: transaction.bookingRates,
      bookId: transaction.bookId,
      principal: principal,
      interest:
          transaction.amountOf(TransactionRole.interest) ??
          Money.zero(transaction.primaryAmount.currency),
      receivableAccountId: receivableAccountId,
      receiveAccountId: receiveAccountId,
      occurredAt: transaction.occurredAt,
      postedAt: transaction.postedAt,
      counterpartyId: transaction.counterpartyId,
      note: transaction.note,
      sourceKind: transaction.sourceKind,
    );
  }

  BadDebtInstruction _resolveBadDebt(Transaction transaction) {
    final receivableAccountId = transaction.accountOf(
      TransactionRole.receivable,
    );
    if (receivableAccountId == null) {
      return LedgerViolationReason.badDebtInstructionUnresolvable
          .throwException(message: 'Bad debt accounts cannot be resolved.');
    }
    return BadDebtInstruction(
      bookingRates: transaction.bookingRates,
      bookId: transaction.bookId,
      amount: transaction.primaryAmount,
      receivableAccountId: receivableAccountId,
      occurredAt: transaction.occurredAt,
      postedAt: transaction.postedAt,
      counterpartyId: transaction.counterpartyId,
      note: transaction.note,
      isExcludedFromStats: transaction.isExcludedFromStats,
      isExcludedFromBudget: transaction.isExcludedFromBudget,
      sourceKind: transaction.sourceKind,
    );
  }

  DebtReliefInstruction _resolveDebtRelief(Transaction transaction) {
    final liabilityAccountId = transaction.accountOf(TransactionRole.liability);
    if (liabilityAccountId == null) {
      return LedgerViolationReason.debtReliefInstructionUnresolvable
          .throwException(message: 'Debt relief accounts cannot be resolved.');
    }
    return DebtReliefInstruction(
      bookingRates: transaction.bookingRates,
      bookId: transaction.bookId,
      amount: transaction.primaryAmount,
      liabilityAccountId: liabilityAccountId,
      occurredAt: transaction.occurredAt,
      postedAt: transaction.postedAt,
      counterpartyId: transaction.counterpartyId,
      note: transaction.note,
      isExcludedFromStats: transaction.isExcludedFromStats,
      sourceKind: transaction.sourceKind,
    );
  }
}
