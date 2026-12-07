import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/core/patch/patch.dart';
import 'package:smartflow/domain/ledger/valobj/account_amount_allocation.dart';
import 'package:smartflow/domain/ledger/valobj/ledger_enum.dart';
import 'package:smartflow/domain/ledger/valobj/transaction_ownership.dart';
import '../valobj/amortization_enums.dart';

abstract interface class AmortizationLedgerPort {
  Future<({String? bookId, BookingRates rates})> postingContext(
    String transactionId,
  );

  Future<void> validatePlanAccounts({
    required AmortizationKind kind,
    required String deferralAccountId,
    required Iterable<String> categoryAccountIds,
  });

  Future<void> validateRefundAccounts({
    required AmortizationKind kind,
    required Iterable<String> categoryAccountIds,
    required Iterable<String> settlementAccountIds,
  });

  Future<String> postTransfer({
    String? bookId,
    required BookingRates bookingRates,
    required Money amount,
    required List<AccountAmountAllocation> outgoingAllocations,
    required List<AccountAmountAllocation> incomingAllocations,
    required DateTime occurredAt,
    DateTime? postedAt,
    Money? feeAmount,
    String? counterpartyId,
    String? note,
    required TransactionOwnership ownership,
    required bool isExcludedFromStats,
    required bool isExcludedFromBudget,
    SourceKind sourceKind = SourceKind.manual,
    Set<String> tagIds = const {},
  });

  Future<String> postExpense({
    String? bookId,
    required BookingRates bookingRates,
    required Money amount,
    required List<AccountAmountAllocation> categoryAllocations,
    required List<AccountAmountAllocation> settlementAllocations,
    required DateTime occurredAt,
    String? counterpartyId,
    String? note,
    required TransactionOwnership ownership,
    required bool isExcludedFromStats,
    required bool isExcludedFromBudget,
    SourceKind sourceKind = SourceKind.auto,
    Set<String> tagIds = const {},
  });

  Future<String> postIncome({
    String? bookId,
    required BookingRates bookingRates,
    required Money amount,
    required List<AccountAmountAllocation> categoryAllocations,
    required List<AccountAmountAllocation> settlementAllocations,
    required DateTime occurredAt,
    String? counterpartyId,
    String? note,
    required TransactionOwnership ownership,
    required bool isExcludedFromStats,
    required bool isExcludedFromBudget,
    SourceKind sourceKind = SourceKind.auto,
    Set<String> tagIds = const {},
  });

  Future<void> rewriteTransfer({
    BookingRates? bookingRates,
    required String transactionId,
    required Money amount,
    required List<AccountAmountAllocation> outgoingAllocations,
    required List<AccountAmountAllocation> incomingAllocations,
    DateTime? occurredAt,
    Money? feeAmount,
    Patch<String?>? note,
    Patch<String?>? counterpartyId,
    Set<String>? tagIds,
    bool? isExcludedFromStats,
    bool? isExcludedFromBudget,
  });

  Future<void> rewriteExpense({
    required String transactionId,
    required Money amount,
    required List<AccountAmountAllocation> categoryAllocations,
    required List<AccountAmountAllocation> settlementAllocations,
  });

  Future<void> rewriteIncome({
    required String transactionId,
    required Money amount,
    required List<AccountAmountAllocation> categoryAllocations,
    required List<AccountAmountAllocation> settlementAllocations,
  });

  Future<void> deleteTransaction(String transactionId);
}
