import '../../../core/money/money.dart';
import '../../../core/money/booking_rates.dart';
import '../../../core/patch/patch.dart';
import 'account_amount_allocation.dart';
import 'ledger_enum.dart';
import 'ledger_violation_reason.dart';
import 'transaction_ownership.dart';

sealed class PostingInstruction {
  const PostingInstruction({this.bookId});

  final String? bookId;

  BusinessPurpose get businessPurpose;

  Set<String> get accountIds;
}

class ExpenseInstruction extends PostingInstruction {
  ExpenseInstruction({
    required this.bookingRates,
    super.bookId,
    required this.amount,
    required List<AccountAmountAllocation> categoryAllocations,
    required List<AccountAmountAllocation> settlementAllocations,
    required this.occurredAt,
    this.postedAt,
    this.counterpartyId,
    this.note,
    this.isExcludedFromStats = false,
    this.isExcludedFromBudget = false,
    this.sourceKind = SourceKind.manual,
    this.ownership,
  }) : categoryAllocations = List.unmodifiable(categoryAllocations),
       settlementAllocations = List.unmodifiable(settlementAllocations);

  final Money amount;
  final BookingRates bookingRates;
  final List<AccountAmountAllocation> categoryAllocations;
  final List<AccountAmountAllocation> settlementAllocations;
  final DateTime occurredAt;
  final DateTime? postedAt;
  final String? counterpartyId;
  final String? note;
  final bool isExcludedFromStats;
  final bool isExcludedFromBudget;
  final SourceKind sourceKind;
  final TransactionOwnership? ownership;

  @override
  BusinessPurpose get businessPurpose => BusinessPurpose.dailyExpense;

  @override
  Set<String> get accountIds => {
    for (final allocation in categoryAllocations) allocation.accountId,
    for (final allocation in settlementAllocations) allocation.accountId,
  };

  ExpenseInstruction copyWith({
    BookingRates? bookingRates,
    Money? amount,
    List<AccountAmountAllocation>? categoryAllocations,
    List<AccountAmountAllocation>? settlementAllocations,
    DateTime? occurredAt,
    DateTime? postedAt,
    String? counterpartyId,
    String? note,
    bool? isExcludedFromStats,
    bool? isExcludedFromBudget,
    SourceKind? sourceKind,
    TransactionOwnership? ownership,
  }) {
    final nextAmount = amount ?? this.amount;
    return ExpenseInstruction(
      bookingRates: bookingRates ?? this.bookingRates,
      bookId: bookId,
      amount: nextAmount,
      categoryAllocations: patchAllocations(
        current: this.categoryAllocations,
        total: nextAmount,
        explicit: categoryAllocations,
      ),
      settlementAllocations: patchAllocations(
        current: this.settlementAllocations,
        total: nextAmount,
        explicit: settlementAllocations,
      ),
      occurredAt: occurredAt ?? this.occurredAt,
      postedAt: postedAt ?? this.postedAt,
      counterpartyId: counterpartyId ?? this.counterpartyId,
      note: note ?? this.note,
      isExcludedFromStats: isExcludedFromStats ?? this.isExcludedFromStats,
      isExcludedFromBudget: isExcludedFromBudget ?? this.isExcludedFromBudget,
      sourceKind: sourceKind ?? this.sourceKind,
      ownership: ownership ?? this.ownership,
    );
  }
}

class IncomeInstruction extends PostingInstruction {
  IncomeInstruction({
    required this.bookingRates,
    super.bookId,
    required this.amount,
    required List<AccountAmountAllocation> categoryAllocations,
    required List<AccountAmountAllocation> settlementAllocations,
    required this.occurredAt,
    this.postedAt,
    this.counterpartyId,
    this.note,
    this.isExcludedFromStats = false,
    this.isExcludedFromBudget = false,
    this.sourceKind = SourceKind.manual,
    this.ownership,
  }) : categoryAllocations = List.unmodifiable(categoryAllocations),
       settlementAllocations = List.unmodifiable(settlementAllocations);

  final Money amount;
  final BookingRates bookingRates;
  final List<AccountAmountAllocation> categoryAllocations;
  final List<AccountAmountAllocation> settlementAllocations;
  final DateTime occurredAt;
  final DateTime? postedAt;
  final String? counterpartyId;
  final String? note;
  final bool isExcludedFromStats;
  final bool isExcludedFromBudget;
  final SourceKind sourceKind;
  final TransactionOwnership? ownership;

  @override
  BusinessPurpose get businessPurpose => BusinessPurpose.dailyIncome;

  @override
  Set<String> get accountIds => {
    for (final allocation in categoryAllocations) allocation.accountId,
    for (final allocation in settlementAllocations) allocation.accountId,
  };

  IncomeInstruction copyWith({
    BookingRates? bookingRates,
    Money? amount,
    List<AccountAmountAllocation>? categoryAllocations,
    List<AccountAmountAllocation>? settlementAllocations,
    DateTime? occurredAt,
    DateTime? postedAt,
    String? counterpartyId,
    String? note,
    bool? isExcludedFromStats,
    bool? isExcludedFromBudget,
    SourceKind? sourceKind,
    TransactionOwnership? ownership,
  }) {
    final nextAmount = amount ?? this.amount;
    return IncomeInstruction(
      bookingRates: bookingRates ?? this.bookingRates,
      bookId: bookId,
      amount: nextAmount,
      categoryAllocations: patchAllocations(
        current: this.categoryAllocations,
        total: nextAmount,
        explicit: categoryAllocations,
      ),
      settlementAllocations: patchAllocations(
        current: this.settlementAllocations,
        total: nextAmount,
        explicit: settlementAllocations,
      ),
      occurredAt: occurredAt ?? this.occurredAt,
      postedAt: postedAt ?? this.postedAt,
      counterpartyId: counterpartyId ?? this.counterpartyId,
      note: note ?? this.note,
      isExcludedFromStats: isExcludedFromStats ?? this.isExcludedFromStats,
      isExcludedFromBudget: isExcludedFromBudget ?? this.isExcludedFromBudget,
      sourceKind: sourceKind ?? this.sourceKind,
      ownership: ownership ?? this.ownership,
    );
  }
}

class AdvanceInstruction extends PostingInstruction {
  final BookingRates bookingRates;
  AdvanceInstruction({
    required this.bookingRates,
    super.bookId,
    required this.amount,
    Money? advanceAmount,
    required this.receivableAccountId,
    required List<AccountAmountAllocation> categoryAllocations,
    List<AccountAmountAllocation> selfBorneAllocations = const [],
    required List<AccountAmountAllocation> settlementAllocations,
    required this.occurredAt,
    this.postedAt,
    this.counterpartyId,
    this.note,
    this.isExcludedFromStats = false,
    this.isExcludedFromBudget = false,
    this.sourceKind = SourceKind.manual,
    this.ownership,
  }) : advanceAmount = advanceAmount ?? amount,
       categoryAllocations = List.unmodifiable(categoryAllocations),
       selfBorneAllocations = List.unmodifiable(selfBorneAllocations),
       settlementAllocations = List.unmodifiable(settlementAllocations);

  final Money amount;
  final Money advanceAmount;
  final String receivableAccountId;
  final List<AccountAmountAllocation> categoryAllocations;
  final List<AccountAmountAllocation> selfBorneAllocations;
  final List<AccountAmountAllocation> settlementAllocations;
  final DateTime occurredAt;
  final DateTime? postedAt;
  final String? counterpartyId;
  final String? note;
  final bool isExcludedFromStats;
  final bool isExcludedFromBudget;
  final SourceKind sourceKind;
  final TransactionOwnership? ownership;

  @override
  BusinessPurpose get businessPurpose => BusinessPurpose.advance;

  @override
  Set<String> get accountIds => {
    receivableAccountId,
    for (final allocation in categoryAllocations) allocation.accountId,
    for (final allocation in selfBorneAllocations) allocation.accountId,
    for (final allocation in settlementAllocations) allocation.accountId,
  };

  AdvanceInstruction copyWith({
    BookingRates? bookingRates,
    Money? amount,
    Money? advanceAmount,
    String? receivableAccountId,
    List<AccountAmountAllocation>? categoryAllocations,
    List<AccountAmountAllocation>? selfBorneAllocations,
    List<AccountAmountAllocation>? settlementAllocations,
    DateTime? occurredAt,
    DateTime? postedAt,
    String? counterpartyId,
    String? note,
    bool? isExcludedFromStats,
    bool? isExcludedFromBudget,
    SourceKind? sourceKind,
    TransactionOwnership? ownership,
  }) {
    final nextAmount = amount ?? this.amount;
    final nextAdvanceAmount = advanceAmount ?? this.advanceAmount;
    final selfBorneAmount = nextAmount - nextAdvanceAmount;
    return AdvanceInstruction(
      bookingRates: bookingRates ?? this.bookingRates,
      bookId: bookId,
      amount: nextAmount,
      advanceAmount: nextAdvanceAmount,
      receivableAccountId: receivableAccountId ?? this.receivableAccountId,
      categoryAllocations: patchAllocations(
        current: this.categoryAllocations,
        total: nextAmount,
        explicit: categoryAllocations,
      ),
      selfBorneAllocations: patchAllocations(
        current: this.selfBorneAllocations,
        total: selfBorneAmount,
        explicit: selfBorneAllocations,
      ),
      settlementAllocations: patchAllocations(
        current: this.settlementAllocations,
        total: nextAmount,
        explicit: settlementAllocations,
      ),
      occurredAt: occurredAt ?? this.occurredAt,
      postedAt: postedAt ?? this.postedAt,
      counterpartyId: counterpartyId ?? this.counterpartyId,
      note: note ?? this.note,
      isExcludedFromStats: isExcludedFromStats ?? this.isExcludedFromStats,
      isExcludedFromBudget: isExcludedFromBudget ?? this.isExcludedFromBudget,
      sourceKind: sourceKind ?? this.sourceKind,
      ownership: ownership ?? this.ownership,
    );
  }
}

class RefundInstruction {
  final BookingRates bookingRates;
  RefundInstruction({
    required this.bookingRates,
    this.bookId,
    required this.parentTransactionId,
    required this.amount,
    required List<AccountAmountAllocation> categoryAllocations,
    List<AccountAmountAllocation> selfBorneAllocations = const [],
    required List<AccountAmountAllocation> settlementAllocations,
    required this.occurredAt,
    this.postedAt,
    this.counterpartyId,
    this.note,
  }) : categoryAllocations = List.unmodifiable(categoryAllocations),
       selfBorneAllocations = List.unmodifiable(selfBorneAllocations),
       settlementAllocations = List.unmodifiable(settlementAllocations);

  final String? bookId;
  final String parentTransactionId;
  final Money amount;
  final List<AccountAmountAllocation> categoryAllocations;
  final List<AccountAmountAllocation> selfBorneAllocations;
  final List<AccountAmountAllocation> settlementAllocations;
  final DateTime occurredAt;
  final DateTime? postedAt;
  final String? counterpartyId;
  final String? note;
}

class AdvanceSettlementInstruction {
  final BookingRates bookingRates;
  AdvanceSettlementInstruction({
    required this.bookingRates,
    this.bookId,
    required this.advanceTransactionId,
    required this.actualReceivedAmount,
    required this.receivableAccountId,
    required List<AccountAmountAllocation> settlementAllocations,
    required List<AccountAmountAllocation> gapExpenseAllocations,
    this.shortfallKind = AdvanceShortfallKind.selfBorne,
    required this.occurredAt,
    this.postedAt,
    this.counterpartyId,
    this.note,
  }) : ownership = null,
       isExcludedFromStats = false,
       isExcludedFromBudget = false,
       settlementAllocations = List.unmodifiable(settlementAllocations),
       gapExpenseAllocations = List.unmodifiable(gapExpenseAllocations);

  final String? bookId;
  final String advanceTransactionId;
  final Money actualReceivedAmount;
  final String receivableAccountId;
  final List<AccountAmountAllocation> settlementAllocations;
  final List<AccountAmountAllocation> gapExpenseAllocations;
  final AdvanceShortfallKind shortfallKind;
  final DateTime occurredAt;
  final DateTime? postedAt;
  final String? counterpartyId;
  final String? note;
  final TransactionOwnership? ownership;
  final bool isExcludedFromStats;
  final bool isExcludedFromBudget;
}

class TransferInstruction extends PostingInstruction {
  final BookingRates bookingRates;
  final Money incomingAmount;
  Money get exchangeDifference =>
      bookingRates.book(incomingAmount).baseAmount -
      bookingRates.book(amount).baseAmount;
  TransferInstruction({
    required this.bookingRates,
    Money? incomingAmount,
    super.bookId,
    required this.amount,
    required List<AccountAmountAllocation> outgoingAllocations,
    required List<AccountAmountAllocation> incomingAllocations,
    required this.occurredAt,
    this.postedAt,
    this.feeAmount,
    this.discountAmount,
    this.counterpartyId,
    this.note,
    this.ownership,
    this.isExcludedFromStats = false,
    this.isExcludedFromBudget = false,
    this.sourceKind = SourceKind.manual,
  }) : incomingAmount = incomingAmount ?? amount,
       outgoingAllocations = List.unmodifiable(outgoingAllocations),
       incomingAllocations = List.unmodifiable(incomingAllocations);

  factory TransferInstruction.simple({
    required BookingRates bookingRates,
    String? bookId,
    required Money amount,
    required String fromAccountId,
    required String toAccountId,
    required DateTime occurredAt,
    DateTime? postedAt,
    Money? feeAmount,
    Money? discountAmount,
    String? counterpartyId,
    String? note,
    TransactionOwnership? ownership,
    bool isExcludedFromStats = false,
    bool isExcludedFromBudget = false,
    SourceKind sourceKind = SourceKind.manual,
  }) {
    return TransferInstruction(
      bookingRates: bookingRates,
      bookId: bookId,
      amount: amount,
      outgoingAllocations: singleAllocation(
        accountId: fromAccountId,
        amount: amount,
      ),
      incomingAllocations: singleAllocation(
        accountId: toAccountId,
        amount: amount,
      ),
      occurredAt: occurredAt,
      postedAt: postedAt,
      feeAmount: feeAmount,
      discountAmount: discountAmount,
      counterpartyId: counterpartyId,
      note: note,
      ownership: ownership,
      isExcludedFromStats: isExcludedFromStats,
      isExcludedFromBudget: isExcludedFromBudget,
      sourceKind: sourceKind,
    );
  }

  final Money amount;
  final List<AccountAmountAllocation> outgoingAllocations;
  final List<AccountAmountAllocation> incomingAllocations;
  final Money? feeAmount;
  final Money? discountAmount;
  final DateTime occurredAt;
  final DateTime? postedAt;
  final String? counterpartyId;
  final String? note;
  final TransactionOwnership? ownership;
  final bool isExcludedFromStats;
  final bool isExcludedFromBudget;
  final SourceKind sourceKind;

  @override
  BusinessPurpose get businessPurpose => BusinessPurpose.transfer;

  @override
  Set<String> get accountIds => {
    for (final allocation in outgoingAllocations) allocation.accountId,
    for (final allocation in incomingAllocations) allocation.accountId,
  };

  TransferInstruction copyWith({
    Money? amount,
    List<AccountAmountAllocation>? outgoingAllocations,
    List<AccountAmountAllocation>? incomingAllocations,
    Money? feeAmount,
    DateTime? occurredAt,
    DateTime? postedAt,
    String? counterpartyId,
    String? note,
    TransactionOwnership? ownership,
    bool? isExcludedFromStats,
    bool? isExcludedFromBudget,
    SourceKind? sourceKind,
  }) {
    return TransferInstruction(
      bookingRates: bookingRates,
      incomingAmount: incomingAmount.currency == this.amount.currency
          ? amount ?? incomingAmount
          : incomingAmount,
      bookId: bookId,
      amount: amount ?? this.amount,
      outgoingAllocations: outgoingAllocations ?? this.outgoingAllocations,
      incomingAllocations: incomingAllocations ?? this.incomingAllocations,
      feeAmount: feeAmount ?? this.feeAmount,
      discountAmount: discountAmount,
      occurredAt: occurredAt ?? this.occurredAt,
      postedAt: postedAt ?? this.postedAt,
      counterpartyId: counterpartyId ?? this.counterpartyId,
      note: note ?? this.note,
      ownership: ownership ?? this.ownership,
      isExcludedFromStats: isExcludedFromStats ?? this.isExcludedFromStats,
      isExcludedFromBudget: isExcludedFromBudget ?? this.isExcludedFromBudget,
      sourceKind: sourceKind ?? this.sourceKind,
    );
  }
}

class AdvanceCollectionInstruction {
  final BookingRates bookingRates;
  AdvanceCollectionInstruction({
    required this.bookingRates,
    this.bookId,
    required this.advanceTransactionId,
    required this.amount,
    required this.receivableAccountId,
    required List<AccountAmountAllocation> settlementAllocations,
    required this.occurredAt,
    this.postedAt,
    this.counterpartyId,
    this.note,
  }) : ownership = null,
       isExcludedFromStats = false,
       isExcludedFromBudget = false,
       settlementAllocations = List.unmodifiable(settlementAllocations);

  final String? bookId;
  final String advanceTransactionId;
  final Money amount;
  final String receivableAccountId;
  final List<AccountAmountAllocation> settlementAllocations;
  final DateTime occurredAt;
  final DateTime? postedAt;
  final String? counterpartyId;
  final String? note;
  final TransactionOwnership? ownership;
  final bool isExcludedFromStats;
  final bool isExcludedFromBudget;
}

class RepaymentInstruction extends PostingInstruction {
  final BookingRates bookingRates;
  const RepaymentInstruction({
    required this.bookingRates,
    super.bookId,
    required this.principal,
    required this.liabilityAccountId,
    required this.paidFromAccountId,
    required this.occurredAt,
    this.postedAt,
    this.interest,
    this.fee,
    this.discount,
    this.counterpartyId,
    this.note,
    this.ownership,
    this.sourceKind = SourceKind.manual,
  });

  final Money principal;
  final Money? interest;
  final Money? fee;
  final Money? discount;
  final String liabilityAccountId;
  final String paidFromAccountId;
  final DateTime occurredAt;
  final DateTime? postedAt;
  final String? counterpartyId;
  final String? note;
  final TransactionOwnership? ownership;
  final SourceKind sourceKind;

  @override
  BusinessPurpose get businessPurpose => BusinessPurpose.debtRepayment;

  @override
  Set<String> get accountIds => {liabilityAccountId, paidFromAccountId};

  RepaymentInstruction copyWith({
    Money? principal,
    Money? interest,
    Money? fee,
    Money? discount,
    String? liabilityAccountId,
    String? paidFromAccountId,
    DateTime? occurredAt,
    DateTime? postedAt,
    String? counterpartyId,
    String? note,
    TransactionOwnership? ownership,
    SourceKind? sourceKind,
  }) {
    return RepaymentInstruction(
      bookingRates: bookingRates,
      bookId: bookId,
      principal: principal ?? this.principal,
      interest: interest ?? this.interest,
      fee: fee ?? this.fee,
      discount: discount ?? this.discount,
      liabilityAccountId: liabilityAccountId ?? this.liabilityAccountId,
      paidFromAccountId: paidFromAccountId ?? this.paidFromAccountId,
      occurredAt: occurredAt ?? this.occurredAt,
      postedAt: postedAt ?? this.postedAt,
      counterpartyId: counterpartyId ?? this.counterpartyId,
      note: note ?? this.note,
      ownership: ownership ?? this.ownership,
      sourceKind: sourceKind ?? this.sourceKind,
    );
  }
}

class BorrowingInstruction extends PostingInstruction {
  final BookingRates bookingRates;
  const BorrowingInstruction({
    required this.bookingRates,
    super.bookId,
    required this.amount,
    required this.liabilityAccountId,
    required this.receiveAccountId,
    required this.occurredAt,
    this.postedAt,
    this.counterpartyId,
    this.note,
    this.ownership,
    this.sourceKind = SourceKind.manual,
  });

  final Money amount;
  final String liabilityAccountId;
  final String receiveAccountId;
  final DateTime occurredAt;
  final DateTime? postedAt;
  final String? counterpartyId;
  final String? note;
  final TransactionOwnership? ownership;
  final SourceKind sourceKind;

  @override
  BusinessPurpose get businessPurpose => BusinessPurpose.borrowing;

  @override
  Set<String> get accountIds => {liabilityAccountId, receiveAccountId};

  BorrowingInstruction copyWith({
    BookingRates? bookingRates,
    Money? amount,
    String? liabilityAccountId,
    String? receiveAccountId,
    DateTime? occurredAt,
    DateTime? postedAt,
    String? counterpartyId,
    String? note,
    TransactionOwnership? ownership,
    SourceKind? sourceKind,
  }) {
    return BorrowingInstruction(
      bookingRates: bookingRates ?? this.bookingRates,
      bookId: bookId,
      amount: amount ?? this.amount,
      liabilityAccountId: liabilityAccountId ?? this.liabilityAccountId,
      receiveAccountId: receiveAccountId ?? this.receiveAccountId,
      occurredAt: occurredAt ?? this.occurredAt,
      postedAt: postedAt ?? this.postedAt,
      counterpartyId: counterpartyId ?? this.counterpartyId,
      note: note ?? this.note,
      ownership: ownership ?? this.ownership,
      sourceKind: sourceKind ?? this.sourceKind,
    );
  }
}

class LendingInstruction extends PostingInstruction {
  final BookingRates bookingRates;
  const LendingInstruction({
    required this.bookingRates,
    super.bookId,
    required this.amount,
    required this.receivableAccountId,
    required this.paidFromAccountId,
    required this.occurredAt,
    this.postedAt,
    this.counterpartyId,
    this.note,
    this.sourceKind = SourceKind.manual,
  });

  final Money amount;
  final String receivableAccountId;
  final String paidFromAccountId;
  final DateTime occurredAt;
  final DateTime? postedAt;
  final String? counterpartyId;
  final String? note;
  final SourceKind sourceKind;

  @override
  BusinessPurpose get businessPurpose => BusinessPurpose.lending;

  @override
  Set<String> get accountIds => {receivableAccountId, paidFromAccountId};
}

class ReceivableCollectionInstruction extends PostingInstruction {
  final BookingRates bookingRates;
  const ReceivableCollectionInstruction({
    required this.bookingRates,
    super.bookId,
    required this.principal,
    required this.receivableAccountId,
    required this.receiveAccountId,
    required this.occurredAt,
    Money? interest,
    this.postedAt,
    this.counterpartyId,
    this.note,
    this.sourceKind = SourceKind.manual,
  }) : _interest = interest;

  final Money principal;
  final Money? _interest;
  Money get interest => _interest ?? Money.zero(principal.currency);
  final String receivableAccountId;
  final String receiveAccountId;
  final DateTime occurredAt;
  final DateTime? postedAt;
  final String? counterpartyId;
  final String? note;
  final SourceKind sourceKind;

  @override
  BusinessPurpose get businessPurpose => BusinessPurpose.receivableCollection;

  @override
  Set<String> get accountIds => {receivableAccountId, receiveAccountId};
}

class BadDebtInstruction extends PostingInstruction {
  final BookingRates bookingRates;
  const BadDebtInstruction({
    required this.bookingRates,
    super.bookId,
    required this.amount,
    required this.receivableAccountId,
    required this.occurredAt,
    this.postedAt,
    this.counterpartyId,
    this.note,
    this.isExcludedFromStats = false,
    this.isExcludedFromBudget = false,
    this.sourceKind = SourceKind.manual,
  });

  final Money amount;
  final String receivableAccountId;
  final DateTime occurredAt;
  final DateTime? postedAt;
  final String? counterpartyId;
  final String? note;
  final bool isExcludedFromStats;
  final bool isExcludedFromBudget;
  final SourceKind sourceKind;

  @override
  BusinessPurpose get businessPurpose => BusinessPurpose.badDebt;

  @override
  Set<String> get accountIds => {receivableAccountId};
}

class DebtReliefInstruction extends PostingInstruction {
  final BookingRates bookingRates;
  const DebtReliefInstruction({
    required this.bookingRates,
    super.bookId,
    required this.amount,
    required this.liabilityAccountId,
    required this.occurredAt,
    this.postedAt,
    this.counterpartyId,
    this.note,
    this.isExcludedFromStats = false,
    this.sourceKind = SourceKind.manual,
  });

  final Money amount;
  final String liabilityAccountId;
  final DateTime occurredAt;
  final DateTime? postedAt;
  final String? counterpartyId;
  final String? note;
  final bool isExcludedFromStats;
  final SourceKind sourceKind;

  @override
  BusinessPurpose get businessPurpose => BusinessPurpose.debtRelief;

  @override
  Set<String> get accountIds => {liabilityAccountId};
}

class OpeningBalanceInstruction {
  final BookingRates bookingRates;
  const OpeningBalanceInstruction({
    required this.bookingRates,
    this.bookId,
    required this.accountId,
    required this.amount,
    required this.occurredAt,
    this.postedAt,
    this.counterpartyId,
    this.note,
    this.sourceKind = SourceKind.manual,
  });

  final String? bookId;
  final String accountId;
  final Money amount;
  final DateTime occurredAt;
  final DateTime? postedAt;
  final String? counterpartyId;
  final String? note;
  final SourceKind sourceKind;
}

class BalanceAdjustmentInstruction {
  final BookingRates bookingRates;
  const BalanceAdjustmentInstruction({
    required this.bookingRates,
    this.bookId,
    required this.accountId,
    required this.targetBalance,
    required this.occurredAt,
    this.counterpartyId,
    this.note,
    this.ownership,
  });

  final String? bookId;
  final String accountId;
  final Money targetBalance;
  final DateTime occurredAt;
  final String? counterpartyId;
  final String? note;
  final TransactionOwnership? ownership;
}

class BalanceAdjustmentByInstruction {
  const BalanceAdjustmentByInstruction({
    required this.bookingRates,
    this.bookId,
    required this.accountId,
    required this.delta,
    required this.occurredAt,
    this.counterpartyId,
    this.note,
    this.ownership,
  });

  final BookingRates bookingRates;
  final String? bookId;
  final String accountId;
  final Money delta;
  final DateTime occurredAt;
  final String? counterpartyId;
  final String? note;
  final TransactionOwnership? ownership;
}

class EditParentTransactionInstruction {
  const EditParentTransactionInstruction({
    required this.transactionId,
    required this.editPatch,
    this.refundSelfBorneAllocations = const {},
    this.occurredAt,
    this.counterpartyId,
    this.note,
    this.isExcludedFromStats,
    this.isExcludedFromBudget,
  });

  final String transactionId;
  final PostingEditPatch editPatch;
  final Map<String, List<AccountAmountAllocation>> refundSelfBorneAllocations;
  final DateTime? occurredAt;
  final Patch<String?>? counterpartyId;
  final Patch<String?>? note;
  final bool? isExcludedFromStats;
  final bool? isExcludedFromBudget;
}

class EditRefundTransactionInstruction {
  const EditRefundTransactionInstruction({
    required this.transactionId,
    required this.editPatch,
    this.occurredAt,
    this.counterpartyId,
    this.note,
  });

  final String transactionId;
  final RefundEditPatch editPatch;
  final DateTime? occurredAt;
  final Patch<String?>? counterpartyId;
  final Patch<String?>? note;
}

class EditAdvanceCollectionTransactionInstruction {
  final BookingRates? bookingRates;
  const EditAdvanceCollectionTransactionInstruction({
    this.bookingRates,
    required this.transactionId,
    this.amount,
    this.receivableAccountId,
    this.ownership,
    this.settlementAllocations,
    this.occurredAt,
    this.counterpartyId,
    this.note,
  });

  final String transactionId;
  final Money? amount;
  final String? receivableAccountId;
  final TransactionOwnership? ownership;
  final List<AccountAmountAllocation>? settlementAllocations;
  final DateTime? occurredAt;
  final Patch<String?>? counterpartyId;
  final Patch<String?>? note;
}

class EditAdvanceSettlementTransactionInstruction {
  final BookingRates? bookingRates;
  const EditAdvanceSettlementTransactionInstruction({
    this.bookingRates,
    required this.transactionId,
    this.actualReceivedAmount,
    this.receivableAccountId,
    this.ownership,
    this.settlementAllocations,
    this.gapExpenseAllocations,
    this.shortfallKind,
    this.occurredAt,
    this.counterpartyId,
    this.note,
  });

  final String transactionId;
  final Money? actualReceivedAmount;
  final String? receivableAccountId;
  final TransactionOwnership? ownership;
  final List<AccountAmountAllocation>? settlementAllocations;
  final List<AccountAmountAllocation>? gapExpenseAllocations;
  final AdvanceShortfallKind? shortfallKind;
  final DateTime? occurredAt;
  final Patch<String?>? counterpartyId;
  final Patch<String?>? note;
}

class CancelTransactionInstruction {
  const CancelTransactionInstruction({required this.transactionId});

  final String transactionId;
}

class UpdateTransactionBasicInfoInstruction {
  const UpdateTransactionBasicInfoInstruction({
    required this.transactionId,
    this.occurredAt,
    this.postedAt,
    this.counterpartyId,
    this.note,
  });

  final String transactionId;
  final DateTime? occurredAt;
  final DateTime? postedAt;
  final Patch<String?>? counterpartyId;
  final Patch<String?>? note;
}

class UpdateTransactionReportingFlagInstruction {
  const UpdateTransactionReportingFlagInstruction({
    required this.transactionId,
    this.isExcludedFromStats,
    this.isExcludedFromBudget,
  });

  final String transactionId;
  final bool? isExcludedFromStats;
  final bool? isExcludedFromBudget;
}

class UpdateTransactionOwnershipInstruction {
  const UpdateTransactionOwnershipInstruction({
    required this.transactionId,
    required this.ownership,
  });

  final String transactionId;
  final TransactionOwnership ownership;
}

sealed class PostingEditPatch {
  const PostingEditPatch();

  BusinessPurpose get targetPurpose;

  PostingInstruction applyTo(PostingInstruction current);
}

class CategoryReplacementEditPatch extends PostingEditPatch {
  const CategoryReplacementEditPatch({
    required this.businessPurpose,
    required this.sourceCategoryId,
    required this.targetCategoryId,
  });

  final BusinessPurpose businessPurpose;
  final String sourceCategoryId;
  final String targetCategoryId;

  @override
  BusinessPurpose get targetPurpose => businessPurpose;

  @override
  PostingInstruction applyTo(PostingInstruction current) {
    if (current is AdvanceInstruction) {
      return current.copyWith(
        categoryAllocations: replaceAllocationAccount(
          allocations: current.categoryAllocations,
          sourceAccountId: sourceCategoryId,
          targetAccountId: targetCategoryId,
        ),
        selfBorneAllocations: replaceAllocationAccount(
          allocations: current.selfBorneAllocations,
          sourceAccountId: sourceCategoryId,
          targetAccountId: targetCategoryId,
        ),
      );
    }
    final allocations = switch (current) {
      ExpenseInstruction instruction => instruction.categoryAllocations,
      IncomeInstruction instruction => instruction.categoryAllocations,
      _ => null,
    };
    if (allocations != null) {
      final replaced = replaceAllocationAccount(
        allocations: allocations,
        sourceAccountId: sourceCategoryId,
        targetAccountId: targetCategoryId,
      );
      return switch (current) {
        ExpenseInstruction instruction => instruction.copyWith(
          categoryAllocations: replaced,
        ),
        IncomeInstruction instruction => instruction.copyWith(
          categoryAllocations: replaced,
        ),
        _ => throw StateError('Unreachable category replacement source.'),
      };
    }
    return LedgerViolationReason.unsupportedEditSource.throwException(
      message: 'This transaction does not reference the source category.',
    );
  }
}

class ExpenseEditPatch extends PostingEditPatch {
  final BookingRates? bookingRates;
  const ExpenseEditPatch({
    this.bookingRates,
    this.amount,
    this.categoryAllocations,
    this.settlementAllocations,
  });

  final Money? amount;
  final List<AccountAmountAllocation>? categoryAllocations;
  final List<AccountAmountAllocation>? settlementAllocations;

  @override
  BusinessPurpose get targetPurpose => BusinessPurpose.dailyExpense;

  @override
  ExpenseInstruction applyTo(PostingInstruction current) {
    if (current is ExpenseInstruction) {
      return current.copyWith(
        bookingRates: bookingRates,
        amount: amount,
        categoryAllocations: categoryAllocations,
        settlementAllocations: settlementAllocations,
      );
    }
    if (current is AdvanceInstruction) {
      final nextAmount = amount ?? current.amount;
      return ExpenseInstruction(
        bookingRates: bookingRates ?? current.bookingRates,
        amount: nextAmount,
        categoryAllocations: patchAllocations(
          current: current.categoryAllocations,
          total: nextAmount,
          explicit: categoryAllocations,
        ),
        settlementAllocations: patchAllocations(
          current: current.settlementAllocations,
          total: nextAmount,
          explicit: settlementAllocations,
        ),
        occurredAt: current.occurredAt,
        postedAt: current.postedAt,
        counterpartyId: current.counterpartyId,
        note: current.note,
        isExcludedFromStats: current.isExcludedFromStats,
        isExcludedFromBudget: current.isExcludedFromBudget,
        sourceKind: current.sourceKind,
        ownership: current.ownership,
      );
    }
    return LedgerViolationReason.unsupportedEditSource.throwException(
      message: 'This transaction cannot be edited as an expense.',
    );
  }
}

class IncomeEditPatch extends PostingEditPatch {
  final BookingRates? bookingRates;
  const IncomeEditPatch({
    this.bookingRates,
    this.amount,
    this.categoryAllocations,
    this.settlementAllocations,
  });

  final Money? amount;
  final List<AccountAmountAllocation>? categoryAllocations;
  final List<AccountAmountAllocation>? settlementAllocations;

  @override
  BusinessPurpose get targetPurpose => BusinessPurpose.dailyIncome;

  @override
  IncomeInstruction applyTo(PostingInstruction current) {
    if (current is IncomeInstruction) {
      return current.copyWith(
        bookingRates: bookingRates,
        amount: amount,
        categoryAllocations: categoryAllocations,
        settlementAllocations: settlementAllocations,
      );
    }
    return LedgerViolationReason.unsupportedEditSource.throwException(
      message: 'This transaction cannot be edited as an income.',
    );
  }
}

class TransferEditPatch extends PostingEditPatch {
  final Money? incomingAmount;
  final BookingRates? bookingRates;
  const TransferEditPatch({
    this.incomingAmount,
    this.bookingRates,
    this.amount,
    this.outgoingAllocations,
    this.incomingAllocations,
    this.feeAmount,
    this.discountAmount,
  });

  final Money? amount;
  final List<AccountAmountAllocation>? outgoingAllocations;
  final List<AccountAmountAllocation>? incomingAllocations;

  /// `null` 表示不修改；零金额表示无手续费。
  final Money? feeAmount;

  /// `null` 表示不修改；零金额表示无优惠。
  final Money? discountAmount;

  @override
  BusinessPurpose get targetPurpose => BusinessPurpose.transfer;

  @override
  TransferInstruction applyTo(PostingInstruction current) {
    if (current is TransferInstruction) {
      final nextAmount = amount ?? current.amount;
      final nextOutgoing =
          outgoingAllocations ??
          (nextAmount != current.amount &&
                  current.outgoingAllocations.length == 1
              ? [
                  current.outgoingAllocations.single.copyWith(
                    amount: nextAmount,
                  ),
                ]
              : current.outgoingAllocations);
      final nextIncomingAmount =
          incomingAmount ??
          (current.incomingAmount.currency == current.amount.currency
              ? nextAmount
              : current.incomingAmount);
      final nextIncoming =
          incomingAllocations ??
          (nextIncomingAmount != current.incomingAmount &&
                  current.incomingAllocations.length == 1
              ? [
                  current.incomingAllocations.single.copyWith(
                    amount: nextIncomingAmount,
                  ),
                ]
              : current.incomingAllocations);
      return TransferInstruction(
        bookId: current.bookId,
        incomingAmount: nextIncomingAmount,
        bookingRates: bookingRates ?? current.bookingRates,
        amount: nextAmount,
        outgoingAllocations: nextOutgoing,
        incomingAllocations: nextIncoming,
        feeAmount: feeAmount ?? current.feeAmount,
        discountAmount: discountAmount ?? current.discountAmount,
        occurredAt: current.occurredAt,
        postedAt: current.postedAt,
        counterpartyId: current.counterpartyId,
        note: current.note,
        ownership: current.ownership,
        isExcludedFromStats: current.isExcludedFromStats,
        isExcludedFromBudget: current.isExcludedFromBudget,
        sourceKind: current.sourceKind,
      );
    }
    return LedgerViolationReason.unsupportedEditSource.throwException(
      message: 'This transaction cannot be edited as a transfer.',
    );
  }
}

class AdvanceEditPatch extends PostingEditPatch {
  final BookingRates? bookingRates;
  const AdvanceEditPatch({
    this.bookingRates,
    this.amount,
    this.advanceAmount,
    this.receivableAccountId,
    this.ownership,
    this.categoryAllocations,
    this.selfBorneAllocations,
    this.settlementAllocations,
  });

  final Money? amount;
  final Money? advanceAmount;
  final String? receivableAccountId;
  final TransactionOwnership? ownership;
  final List<AccountAmountAllocation>? categoryAllocations;
  final List<AccountAmountAllocation>? selfBorneAllocations;
  final List<AccountAmountAllocation>? settlementAllocations;

  @override
  BusinessPurpose get targetPurpose => BusinessPurpose.advance;

  @override
  AdvanceInstruction applyTo(PostingInstruction current) {
    if (current is AdvanceInstruction) {
      return current.copyWith(
        bookingRates: bookingRates,
        amount: amount,
        advanceAmount: advanceAmount,
        receivableAccountId: receivableAccountId,
        ownership: ownership,
        categoryAllocations: categoryAllocations,
        selfBorneAllocations: selfBorneAllocations,
        settlementAllocations: settlementAllocations,
      );
    }
    if (current is ExpenseInstruction) {
      final receivable = receivableAccountId;
      if (receivable == null) {
        return LedgerViolationReason.advanceReceivableRequired.throwException();
      }
      final nextAmount = amount ?? current.amount;
      final nextAdvanceAmount = advanceAmount ?? nextAmount;
      final selfBorneAmount = nextAmount - nextAdvanceAmount;
      return AdvanceInstruction(
        bookingRates: bookingRates ?? current.bookingRates,
        amount: nextAmount,
        advanceAmount: nextAdvanceAmount,
        receivableAccountId: receivable,
        categoryAllocations: patchAllocations(
          current: current.categoryAllocations,
          total: nextAmount,
          explicit: categoryAllocations,
        ),
        selfBorneAllocations: patchAllocations(
          current: const [],
          total: selfBorneAmount,
          explicit: selfBorneAllocations,
        ),
        settlementAllocations: patchAllocations(
          current: current.settlementAllocations,
          total: nextAmount,
          explicit: settlementAllocations,
        ),
        occurredAt: current.occurredAt,
        postedAt: current.postedAt,
        counterpartyId: current.counterpartyId,
        note: current.note,
        isExcludedFromStats: current.isExcludedFromStats,
        isExcludedFromBudget: current.isExcludedFromBudget,
        sourceKind: current.sourceKind,
        ownership: ownership ?? current.ownership,
      );
    }
    return LedgerViolationReason.unsupportedEditSource.throwException(
      message: 'This transaction cannot be edited as an advance.',
    );
  }
}

class BorrowingEditPatch extends PostingEditPatch {
  const BorrowingEditPatch({
    this.bookingRates,
    this.amount,
    this.liabilityAccountId,
    this.receiveAccountId,
  });

  final BookingRates? bookingRates;
  final Money? amount;
  final String? liabilityAccountId;
  final String? receiveAccountId;

  @override
  BusinessPurpose get targetPurpose => BusinessPurpose.borrowing;

  @override
  BorrowingInstruction applyTo(PostingInstruction current) {
    if (current is BorrowingInstruction) {
      return current.copyWith(
        bookingRates: bookingRates,
        amount: amount,
        liabilityAccountId: liabilityAccountId,
        receiveAccountId: receiveAccountId,
      );
    }
    return LedgerViolationReason.unsupportedEditSource.throwException(
      message: 'This transaction cannot be edited as borrowing.',
    );
  }
}

class RepaymentEditPatch extends PostingEditPatch {
  const RepaymentEditPatch({
    this.bookingRates,
    this.principal,
    this.interest,
    this.fee,
    this.discount,
    this.liabilityAccountId,
    this.paidFromAccountId,
  });

  final BookingRates? bookingRates;
  final Money? principal;
  final Patch<Money?>? interest;
  final Patch<Money?>? fee;
  final Patch<Money?>? discount;
  final String? liabilityAccountId;
  final String? paidFromAccountId;

  @override
  BusinessPurpose get targetPurpose => BusinessPurpose.debtRepayment;

  @override
  RepaymentInstruction applyTo(PostingInstruction current) {
    if (current is RepaymentInstruction) {
      return RepaymentInstruction(
        bookingRates: bookingRates ?? current.bookingRates,
        principal: principal ?? current.principal,
        interest: _applyPatch(interest, current.interest),
        fee: _applyPatch(fee, current.fee),
        discount: _applyPatch(discount, current.discount),
        liabilityAccountId: liabilityAccountId ?? current.liabilityAccountId,
        paidFromAccountId: paidFromAccountId ?? current.paidFromAccountId,
        occurredAt: current.occurredAt,
        postedAt: current.postedAt,
        counterpartyId: current.counterpartyId,
        note: current.note,
        ownership: current.ownership,
        sourceKind: current.sourceKind,
      );
    }
    return LedgerViolationReason.unsupportedEditSource.throwException(
      message: 'This transaction cannot be edited as repayment.',
    );
  }
}

class LendingEditPatch extends PostingEditPatch {
  const LendingEditPatch({
    this.bookingRates,
    this.amount,
    this.receivableAccountId,
    this.paidFromAccountId,
  });
  final BookingRates? bookingRates;
  final Money? amount;
  final String? receivableAccountId;
  final String? paidFromAccountId;
  @override
  BusinessPurpose get targetPurpose => BusinessPurpose.lending;
  @override
  LendingInstruction applyTo(PostingInstruction current) {
    if (current is! LendingInstruction) {
      return LedgerViolationReason.unsupportedEditSource.throwException();
    }
    return LendingInstruction(
      bookingRates: bookingRates ?? current.bookingRates,
      amount: amount ?? current.amount,
      receivableAccountId: receivableAccountId ?? current.receivableAccountId,
      paidFromAccountId: paidFromAccountId ?? current.paidFromAccountId,
      occurredAt: current.occurredAt,
      postedAt: current.postedAt,
      counterpartyId: current.counterpartyId,
      note: current.note,
      sourceKind: current.sourceKind,
    );
  }
}

class ReceivableCollectionEditPatch extends PostingEditPatch {
  const ReceivableCollectionEditPatch({
    this.bookingRates,
    this.principal,
    this.interest,
    this.receivableAccountId,
    this.receiveAccountId,
  });
  final BookingRates? bookingRates;
  final Money? principal;
  final Money? interest;
  final String? receivableAccountId;
  final String? receiveAccountId;
  @override
  BusinessPurpose get targetPurpose => BusinessPurpose.receivableCollection;
  @override
  ReceivableCollectionInstruction applyTo(PostingInstruction current) {
    if (current is! ReceivableCollectionInstruction) {
      return LedgerViolationReason.unsupportedEditSource.throwException();
    }
    return ReceivableCollectionInstruction(
      bookingRates: bookingRates ?? current.bookingRates,
      principal: principal ?? current.principal,
      interest: interest ?? current.interest,
      receivableAccountId: receivableAccountId ?? current.receivableAccountId,
      receiveAccountId: receiveAccountId ?? current.receiveAccountId,
      occurredAt: current.occurredAt,
      postedAt: current.postedAt,
      counterpartyId: current.counterpartyId,
      note: current.note,
      sourceKind: current.sourceKind,
    );
  }
}

class BadDebtEditPatch extends PostingEditPatch {
  const BadDebtEditPatch({
    this.bookingRates,
    this.amount,
    this.receivableAccountId,
  });
  final BookingRates? bookingRates;
  final Money? amount;
  final String? receivableAccountId;
  @override
  BusinessPurpose get targetPurpose => BusinessPurpose.badDebt;
  @override
  BadDebtInstruction applyTo(PostingInstruction current) {
    if (current is! BadDebtInstruction) {
      return LedgerViolationReason.unsupportedEditSource.throwException();
    }
    return BadDebtInstruction(
      bookingRates: bookingRates ?? current.bookingRates,
      amount: amount ?? current.amount,
      receivableAccountId: receivableAccountId ?? current.receivableAccountId,
      occurredAt: current.occurredAt,
      postedAt: current.postedAt,
      counterpartyId: current.counterpartyId,
      note: current.note,
      isExcludedFromStats: current.isExcludedFromStats,
      isExcludedFromBudget: current.isExcludedFromBudget,
      sourceKind: current.sourceKind,
    );
  }
}

class DebtReliefEditPatch extends PostingEditPatch {
  const DebtReliefEditPatch({
    this.bookingRates,
    this.amount,
    this.liabilityAccountId,
  });
  final BookingRates? bookingRates;
  final Money? amount;
  final String? liabilityAccountId;
  @override
  BusinessPurpose get targetPurpose => BusinessPurpose.debtRelief;
  @override
  DebtReliefInstruction applyTo(PostingInstruction current) {
    if (current is! DebtReliefInstruction) {
      return LedgerViolationReason.unsupportedEditSource.throwException();
    }
    return DebtReliefInstruction(
      bookingRates: bookingRates ?? current.bookingRates,
      amount: amount ?? current.amount,
      liabilityAccountId: liabilityAccountId ?? current.liabilityAccountId,
      occurredAt: current.occurredAt,
      postedAt: current.postedAt,
      counterpartyId: current.counterpartyId,
      note: current.note,
      isExcludedFromStats: current.isExcludedFromStats,
      sourceKind: current.sourceKind,
    );
  }
}

class RefundEditPatch {
  const RefundEditPatch({
    this.bookingRates,
    this.amount,
    this.categoryAllocations,
    this.selfBorneAllocations,
    this.settlementAllocations,
  });

  final BookingRates? bookingRates;
  final Money? amount;
  final List<AccountAmountAllocation>? categoryAllocations;
  final List<AccountAmountAllocation>? selfBorneAllocations;
  final List<AccountAmountAllocation>? settlementAllocations;

  RefundInstruction applyTo(RefundInstruction current) {
    final nextAmount = amount ?? current.amount;
    return RefundInstruction(
      parentTransactionId: current.parentTransactionId,
      bookingRates: bookingRates ?? current.bookingRates,
      amount: nextAmount,
      categoryAllocations: patchAllocations(
        current: current.categoryAllocations,
        total: nextAmount,
        explicit: categoryAllocations,
      ),
      selfBorneAllocations:
          selfBorneAllocations ?? current.selfBorneAllocations,
      settlementAllocations: patchAllocations(
        current: current.settlementAllocations,
        total: nextAmount,
        explicit: settlementAllocations,
      ),
      occurredAt: current.occurredAt,
      postedAt: current.postedAt,
      counterpartyId: current.counterpartyId,
      note: current.note,
    );
  }
}

T _applyPatch<T>(Patch<T>? patch, T current) {
  return switch (patch) {
    null => current,
    PatchSet<T>(:final value) => value,
    PatchClear<T>() => null as T,
  };
}
