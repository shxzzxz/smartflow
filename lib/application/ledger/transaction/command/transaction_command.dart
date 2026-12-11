import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/core/patch/patch.dart';
import 'package:smartflow/domain/ledger/valobj/ledger_enum.dart';
import 'package:smartflow/domain/ledger/valobj/account_amount_allocation.dart';
import 'package:smartflow/domain/ledger/valobj/transaction_ownership.dart';

class CreateExpenseCommand {
  CreateExpenseCommand({
    required this.bookingRates,
    this.bookId,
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
    this.tagIds = const {},
    this.ownership,
  }) : categoryAllocations = List.unmodifiable(categoryAllocations),
       settlementAllocations = List.unmodifiable(settlementAllocations);

  final String? bookId;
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

  /// 交易携带的标签 ID；标签挂在顶层交易上，随入账一并写入。
  final Set<String> tagIds;
}

class CreateIncomeCommand {
  CreateIncomeCommand({
    required this.bookingRates,
    this.bookId,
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
    this.tagIds = const {},
    this.ownership,
  }) : categoryAllocations = List.unmodifiable(categoryAllocations),
       settlementAllocations = List.unmodifiable(settlementAllocations);

  final String? bookId;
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
  final Set<String> tagIds;
  final TransactionOwnership? ownership;
}

class CreateTransferCommand {
  final Money? incomingAmount;
  final BookingRates bookingRates;
  CreateTransferCommand({
    this.incomingAmount,
    required this.bookingRates,
    this.bookId,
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
    this.tagIds = const {},
  }) : outgoingAllocations = List.unmodifiable(outgoingAllocations),
       incomingAllocations = List.unmodifiable(incomingAllocations);

  factory CreateTransferCommand.simple({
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
    Set<String> tagIds = const {},
  }) {
    return CreateTransferCommand(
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
      tagIds: tagIds,
    );
  }

  final String? bookId;
  final Money amount;
  final List<AccountAmountAllocation> outgoingAllocations;
  final List<AccountAmountAllocation> incomingAllocations;
  final DateTime occurredAt;
  final DateTime? postedAt;
  final Money? feeAmount;
  final Money? discountAmount;
  final String? counterpartyId;
  final String? note;
  final TransactionOwnership? ownership;
  final bool isExcludedFromStats;
  final bool isExcludedFromBudget;
  final SourceKind sourceKind;
  final Set<String> tagIds;
}

class CreateRefundCommand {
  final BookingRates bookingRates;
  CreateRefundCommand({
    required this.bookingRates,
    this.bookId,
    required this.amount,
    required this.parentTransactionId,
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
  final Money amount;
  final String parentTransactionId;
  final List<AccountAmountAllocation> categoryAllocations;
  final List<AccountAmountAllocation> selfBorneAllocations;
  final List<AccountAmountAllocation> settlementAllocations;
  final DateTime occurredAt;
  final DateTime? postedAt;
  final String? counterpartyId;
  final String? note;
}

class CreateAdvanceCommand {
  final BookingRates bookingRates;
  CreateAdvanceCommand({
    required this.bookingRates,
    this.bookId,
    required this.amount,
    Money? advanceAmount,
    required this.receivableAccountId,
    required List<AccountAmountAllocation> categoryAllocations,
    required List<AccountAmountAllocation> selfBorneAllocations,
    required List<AccountAmountAllocation> settlementAllocations,
    required this.occurredAt,
    this.ownership,
    this.postedAt,
    this.counterpartyId,
    this.note,
    this.isExcludedFromStats = false,
    this.isExcludedFromBudget = false,
    this.sourceKind = SourceKind.manual,
    this.tagIds = const {},
  }) : advanceAmount = advanceAmount ?? amount,
       categoryAllocations = List.unmodifiable(categoryAllocations),
       selfBorneAllocations = List.unmodifiable(selfBorneAllocations),
       settlementAllocations = List.unmodifiable(settlementAllocations);

  /// 实际付款总额，包含自承担支出和垫付应收。
  final String? bookId;
  final Money amount;

  /// 形成应收的垫付金额；自承担部分为 [amount] 与它的差额。
  final Money advanceAmount;
  final String receivableAccountId;
  final List<AccountAmountAllocation> categoryAllocations;
  final List<AccountAmountAllocation> selfBorneAllocations;
  final List<AccountAmountAllocation> settlementAllocations;
  final DateTime occurredAt;
  final DateTime? postedAt;
  final TransactionOwnership? ownership;
  final String? counterpartyId;
  final String? note;
  final bool isExcludedFromStats;
  final bool isExcludedFromBudget;
  final SourceKind sourceKind;
  final Set<String> tagIds;
}

class CreateAdvanceCollectionCommand {
  final BookingRates bookingRates;
  CreateAdvanceCollectionCommand({
    required this.bookingRates,
    this.bookId,
    required this.amount,
    required this.advanceTransactionId,
    required this.receivableAccountId,
    required List<AccountAmountAllocation> settlementAllocations,
    required this.occurredAt,
    this.ownership,
    this.postedAt,
    this.counterpartyId,
    this.note,
  }) : isExcludedFromStats = false,
       isExcludedFromBudget = false,
       settlementAllocations = List.unmodifiable(settlementAllocations);

  final String? bookId;
  final Money amount;
  final String advanceTransactionId;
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

class CreateAdvanceSettlementCommand {
  final BookingRates bookingRates;
  CreateAdvanceSettlementCommand({
    required this.bookingRates,
    this.bookId,
    required this.actualReceivedAmount,
    required this.advanceTransactionId,
    required this.receivableAccountId,
    required List<AccountAmountAllocation> settlementAllocations,
    required List<AccountAmountAllocation> gapExpenseAllocations,
    this.shortfallKind = AdvanceShortfallKind.selfBorne,
    required this.occurredAt,
    this.ownership,
    this.postedAt,
    this.counterpartyId,
    this.note,
  }) : isExcludedFromStats = false,
       isExcludedFromBudget = false,
       settlementAllocations = List.unmodifiable(settlementAllocations),
       gapExpenseAllocations = List.unmodifiable(gapExpenseAllocations);

  final String? bookId;
  final Money actualReceivedAmount;
  final String advanceTransactionId;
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

class CreateRepaymentCommand {
  final BookingRates bookingRates;
  const CreateRepaymentCommand({
    required this.bookingRates,
    this.bookId,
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
    this.tagIds = const {},
  });

  final String? bookId;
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

  /// 交易携带的标签 ID；随入账一并写入。
  final Set<String> tagIds;
}

class CreateBorrowingCommand {
  final BookingRates bookingRates;
  const CreateBorrowingCommand({
    required this.bookingRates,
    this.bookId,
    required this.amount,
    required this.liabilityAccountId,
    required this.receiveAccountId,
    required this.occurredAt,
    this.postedAt,
    this.counterpartyId,
    this.note,
    this.ownership,
    this.sourceKind = SourceKind.manual,
    this.tagIds = const {},
  });

  final String? bookId;
  final Money amount;
  final String liabilityAccountId;
  final String receiveAccountId;
  final DateTime occurredAt;
  final DateTime? postedAt;
  final String? counterpartyId;
  final String? note;
  final TransactionOwnership? ownership;
  final SourceKind sourceKind;
  final Set<String> tagIds;
}

class CreateLendingCommand {
  final BookingRates bookingRates;
  const CreateLendingCommand({
    required this.bookingRates,
    this.bookId,
    required this.amount,
    required this.receivableAccountId,
    required this.paidFromAccountId,
    required this.occurredAt,
    this.postedAt,
    this.counterpartyId,
    this.note,
    this.tagIds = const {},
  });
  final String? bookId;
  final Money amount;
  final String receivableAccountId;
  final String paidFromAccountId;
  final DateTime occurredAt;
  final DateTime? postedAt;
  final String? counterpartyId;
  final String? note;
  final Set<String> tagIds;
}

class CreateReceivableCollectionCommand {
  final BookingRates bookingRates;
  const CreateReceivableCollectionCommand({
    required this.bookingRates,
    this.bookId,
    required this.principal,
    required this.receivableAccountId,
    required this.receiveAccountId,
    required this.occurredAt,
    Money? interest,
    this.postedAt,
    this.counterpartyId,
    this.note,
    this.tagIds = const {},
  }) : _interest = interest;
  final String? bookId;
  final Money principal;
  final Money? _interest;
  Money get interest => _interest ?? Money.zero(principal.currency);
  final String receivableAccountId;
  final String receiveAccountId;
  final DateTime occurredAt;
  final DateTime? postedAt;
  final String? counterpartyId;
  final String? note;
  final Set<String> tagIds;
}

class CreateBadDebtCommand {
  final BookingRates bookingRates;
  const CreateBadDebtCommand({
    required this.bookingRates,
    this.bookId,
    required this.amount,
    required this.receivableAccountId,
    required this.occurredAt,
    required this.isExcludedFromStats,
    required this.isExcludedFromBudget,
    this.postedAt,
    this.counterpartyId,
    this.note,
    this.tagIds = const {},
  });
  final String? bookId;
  final Money amount;
  final String receivableAccountId;
  final DateTime occurredAt;
  final bool isExcludedFromStats;
  final bool isExcludedFromBudget;
  final DateTime? postedAt;
  final String? counterpartyId;
  final String? note;
  final Set<String> tagIds;
}

class CreateDebtReliefCommand {
  final BookingRates bookingRates;
  const CreateDebtReliefCommand({
    required this.bookingRates,
    this.bookId,
    required this.amount,
    required this.liabilityAccountId,
    required this.occurredAt,
    required this.isExcludedFromStats,
    this.postedAt,
    this.counterpartyId,
    this.note,
    this.tagIds = const {},
  });
  final String? bookId;
  final Money amount;
  final String liabilityAccountId;
  final DateTime occurredAt;
  final bool isExcludedFromStats;
  final DateTime? postedAt;
  final String? counterpartyId;
  final String? note;
  final Set<String> tagIds;
}

class CreateOpeningBalanceCommand {
  final BookingRates bookingRates;
  const CreateOpeningBalanceCommand({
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

class AdjustBalanceCommand {
  final BookingRates bookingRates;
  const AdjustBalanceCommand({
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

/// Adjusts the current balance by a signed amount inside the posting transaction.
class AdjustBalanceByCommand {
  const AdjustBalanceByCommand({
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

class EditExpenseCommand {
  final BookingRates? bookingRates;
  const EditExpenseCommand({
    this.bookingRates,
    required this.transactionId,
    this.amount,
    this.categoryAllocations,
    this.settlementAllocations,
    this.occurredAt,
    this.counterpartyId,
    this.note,
    this.isExcludedFromStats,
    this.isExcludedFromBudget,
    this.tagIds,
    this.refundSelfBorneAllocations = const {},
  });

  final String transactionId;
  final Money? amount;
  final List<AccountAmountAllocation>? categoryAllocations;
  final List<AccountAmountAllocation>? settlementAllocations;
  final DateTime? occurredAt;
  final Patch<String?>? counterpartyId;
  final Patch<String?>? note;
  final bool? isExcludedFromStats;
  final bool? isExcludedFromBudget;

  final Map<String, List<AccountAmountAllocation>> refundSelfBorneAllocations;

  /// `null` 表示不改标签；非空集合表示用该集合整体替换交易标签。
  final Set<String>? tagIds;
}

class EditIncomeCommand {
  final BookingRates? bookingRates;
  const EditIncomeCommand({
    this.bookingRates,
    required this.transactionId,
    this.amount,
    this.categoryAllocations,
    this.settlementAllocations,
    this.occurredAt,
    this.counterpartyId,
    this.note,
    this.isExcludedFromStats,
    this.tagIds,
  });

  final String transactionId;
  final Money? amount;
  final List<AccountAmountAllocation>? categoryAllocations;
  final List<AccountAmountAllocation>? settlementAllocations;
  final DateTime? occurredAt;
  final Patch<String?>? counterpartyId;
  final Patch<String?>? note;
  final bool? isExcludedFromStats;

  /// `null` 表示不改标签；非空集合表示用该集合整体替换交易标签。
  final Set<String>? tagIds;
}

class EditTransferCommand {
  final Money? incomingAmount;
  final BookingRates? bookingRates;
  const EditTransferCommand({
    this.incomingAmount,
    this.bookingRates,
    required this.transactionId,
    this.amount,
    this.outgoingAllocations,
    this.incomingAllocations,
    this.occurredAt,
    this.feeAmount,
    this.discountAmount,
    this.counterpartyId,
    this.note,
    this.isExcludedFromStats,
    this.isExcludedFromBudget,
    this.tagIds,
  });

  final String transactionId;
  final Money? amount;
  final List<AccountAmountAllocation>? outgoingAllocations;
  final List<AccountAmountAllocation>? incomingAllocations;
  final DateTime? occurredAt;

  /// `null` 表示不修改；`Money.zero()` 表示移除手续费。
  final Money? feeAmount;

  /// `null` 表示不修改；`Money.zero()` 表示移除优惠。
  final Money? discountAmount;
  final Patch<String?>? counterpartyId;
  final Patch<String?>? note;
  final bool? isExcludedFromStats;
  final bool? isExcludedFromBudget;

  /// `null` 表示不改标签；非空集合表示用该集合整体替换交易标签。
  final Set<String>? tagIds;
}

class EditAdvanceCommand {
  final BookingRates? bookingRates;
  const EditAdvanceCommand({
    this.bookingRates,
    required this.transactionId,
    this.amount,
    this.advanceAmount,
    this.receivableAccountId,
    this.ownership,
    this.categoryAllocations,
    this.selfBorneAllocations,
    this.settlementAllocations,
    this.refundSelfBorneAllocations = const {},
    this.occurredAt,
    this.counterpartyId,
    this.note,
    this.isExcludedFromStats,
    this.isExcludedFromBudget,
    this.tagIds,
  });

  final String transactionId;
  final Money? amount;
  final Money? advanceAmount;
  final String? receivableAccountId;
  final TransactionOwnership? ownership;
  final List<AccountAmountAllocation>? categoryAllocations;
  final List<AccountAmountAllocation>? selfBorneAllocations;
  final List<AccountAmountAllocation>? settlementAllocations;
  final Map<String, List<AccountAmountAllocation>> refundSelfBorneAllocations;
  final DateTime? occurredAt;
  final Patch<String?>? counterpartyId;
  final Patch<String?>? note;
  final bool? isExcludedFromStats;
  final bool? isExcludedFromBudget;

  /// `null` 表示不改标签；非空集合表示用该集合整体替换交易标签。
  final Set<String>? tagIds;
}

class ReplaceTransactionCategoryCommand {
  const ReplaceTransactionCategoryCommand({
    required this.transactionId,
    required this.businessPurpose,
    required this.sourceCategoryId,
    required this.targetCategoryId,
  });

  final String transactionId;
  final BusinessPurpose businessPurpose;
  final String sourceCategoryId;
  final String targetCategoryId;
}

class EditRefundCommand {
  const EditRefundCommand({
    this.bookingRates,
    required this.transactionId,
    this.amount,
    this.categoryAllocations,
    this.selfBorneAllocations,
    this.settlementAllocations,
    this.occurredAt,
    this.counterpartyId,
    this.note,
  });

  final BookingRates? bookingRates;
  final String transactionId;
  final Money? amount;
  final List<AccountAmountAllocation>? categoryAllocations;
  final List<AccountAmountAllocation>? selfBorneAllocations;
  final List<AccountAmountAllocation>? settlementAllocations;
  final DateTime? occurredAt;
  final Patch<String?>? counterpartyId;
  final Patch<String?>? note;
}

class EditAdvanceCollectionCommand {
  final BookingRates? bookingRates;
  const EditAdvanceCollectionCommand({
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

class EditAdvanceSettlementCommand {
  final BookingRates? bookingRates;
  const EditAdvanceSettlementCommand({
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

class EditBorrowingCommand {
  final BookingRates? bookingRates;
  const EditBorrowingCommand({
    this.bookingRates,
    required this.transactionId,
    this.amount,
    this.liabilityAccountId,
    this.receiveAccountId,
    this.occurredAt,
    this.counterpartyId,
    this.note,
    this.tagIds,
  });

  final String transactionId;
  final Money? amount;
  final String? liabilityAccountId;
  final String? receiveAccountId;
  final DateTime? occurredAt;
  final Patch<String?>? counterpartyId;
  final Patch<String?>? note;

  /// `null` 表示不改标签；非空集合表示用该集合整体替换交易标签。
  final Set<String>? tagIds;
}

class EditRepaymentCommand {
  const EditRepaymentCommand({
    this.bookingRates,
    required this.transactionId,
    this.principal,
    this.liabilityAccountId,
    this.paidFromAccountId,
    this.occurredAt,
    this.interest,
    this.fee,
    this.discount,
    this.counterpartyId,
    this.note,
    this.tagIds,
  });

  final BookingRates? bookingRates;
  final String transactionId;
  final Money? principal;
  final Patch<Money?>? interest;
  final Patch<Money?>? fee;
  final Patch<Money?>? discount;
  final String? liabilityAccountId;
  final String? paidFromAccountId;
  final DateTime? occurredAt;
  final Patch<String?>? counterpartyId;
  final Patch<String?>? note;

  /// `null` 表示不改标签；非空集合表示用该集合整体替换交易标签。
  final Set<String>? tagIds;
}

class DeleteTransactionCommand {
  const DeleteTransactionCommand({required this.transactionId});

  final String transactionId;
}

class EditLendingCommand {
  final BookingRates? bookingRates;
  const EditLendingCommand({
    this.bookingRates,
    required this.transactionId,
    this.amount,
    this.receivableAccountId,
    this.paidFromAccountId,
    this.occurredAt,
    this.counterpartyId,
    this.note,
    this.tagIds,
  });
  final String transactionId;
  final Money? amount;
  final String? receivableAccountId;
  final String? paidFromAccountId;
  final DateTime? occurredAt;
  final Patch<String?>? counterpartyId;
  final Patch<String?>? note;
  final Set<String>? tagIds;
}

class EditReceivableCollectionCommand {
  const EditReceivableCollectionCommand({
    this.bookingRates,
    required this.transactionId,
    this.principal,
    this.interest,
    this.receivableAccountId,
    this.receiveAccountId,
    this.occurredAt,
    this.counterpartyId,
    this.note,
    this.tagIds,
  });
  final BookingRates? bookingRates;
  final String transactionId;
  final Money? principal;
  final Money? interest;
  final String? receivableAccountId;
  final String? receiveAccountId;
  final DateTime? occurredAt;
  final Patch<String?>? counterpartyId;
  final Patch<String?>? note;
  final Set<String>? tagIds;
}

class EditBadDebtCommand {
  const EditBadDebtCommand({
    this.bookingRates,
    required this.transactionId,
    required this.isExcludedFromStats,
    required this.isExcludedFromBudget,
    this.amount,
    this.receivableAccountId,
    this.occurredAt,
    this.counterpartyId,
    this.note,
    this.tagIds,
  });
  final BookingRates? bookingRates;
  final String transactionId;
  final bool isExcludedFromStats;
  final bool isExcludedFromBudget;
  final Money? amount;
  final String? receivableAccountId;
  final DateTime? occurredAt;
  final Patch<String?>? counterpartyId;
  final Patch<String?>? note;
  final Set<String>? tagIds;
}

class EditDebtReliefCommand {
  const EditDebtReliefCommand({
    this.bookingRates,
    required this.transactionId,
    required this.isExcludedFromStats,
    this.amount,
    this.liabilityAccountId,
    this.occurredAt,
    this.counterpartyId,
    this.note,
    this.tagIds,
  });
  final BookingRates? bookingRates;
  final String transactionId;
  final bool isExcludedFromStats;
  final Money? amount;
  final String? liabilityAccountId;
  final DateTime? occurredAt;
  final Patch<String?>? counterpartyId;
  final Patch<String?>? note;
  final Set<String>? tagIds;
}

/// 按条件批量清理交易组。条件语义与 `TransactionCleanupQuery` 一致。
class CleanupTransactionsCommand {
  const CleanupTransactionsCommand({
    this.transactionIds,
    this.categoryIds,
    this.accountIds,
    this.occurredFrom,
    this.occurredUntil,
  });

  /// 显式指定待清理的顶层交易 ID；为空时继续使用条件清理。
  final Set<String>? transactionIds;
  final Set<String>? categoryIds;
  final Set<String>? accountIds;
  final DateTime? occurredFrom;
  final DateTime? occurredUntil;
}

class TransactionCleanupResult {
  const TransactionCleanupResult({
    required this.deletedGroupCount,
    required this.skippedGroupCount,
  });

  /// 已删除的交易组数量。
  final int deletedGroupCount;

  /// 因带业务归属而跳过的交易组数量。
  final int skippedGroupCount;
}

class UpdateTransactionBasicInfoCommand {
  const UpdateTransactionBasicInfoCommand({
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

class UpdateTransactionReportingFlagCommand {
  const UpdateTransactionReportingFlagCommand({
    required this.transactionId,
    this.isExcludedFromStats,
    this.isExcludedFromBudget,
  });

  final String transactionId;
  final bool? isExcludedFromStats;
  final bool? isExcludedFromBudget;
}

class UpdateTransactionTagsCommand {
  UpdateTransactionTagsCommand({
    required this.transactionId,
    required Set<String> tagIds,
  }) : tagIds = Set.unmodifiable(tagIds);

  final String transactionId;
  final Set<String> tagIds;
}

class UpdateTransactionOwnershipCommand {
  const UpdateTransactionOwnershipCommand({
    required this.transactionId,
    required this.ownership,
  });

  final String transactionId;
  final TransactionOwnership ownership;
}

/// transaction_service 的所有入账写入命令统一返回此结果。
class PostedTransactionResult {
  const PostedTransactionResult({required this.transactionId});

  final String transactionId;
}
