import '../../../../core/money/money.dart';
import '../../../../core/money/booking_rates.dart';
import '../../../../core/patch/patch.dart';
import '../../../../domain/ledger/valobj/account_amount_allocation.dart';
import '../../../../domain/orchestration/valobj/amortization_enums.dart';

class CreateAmortizationPlanCommand {
  CreateAmortizationPlanCommand({
    this.bookId,
    required this.bookingRates,
    required this.kind,
    required this.total,
    required List<AccountAmountAllocation> fundingAllocations,
    required this.deferralAccountId,
    required List<AccountAmountAllocation> recognitionAllocations,
    required this.firstRecognitionAt,
    required this.cadenceUnit,
    required this.cadenceInterval,
    required this.recognitionCount,
    required this.occurredAt,
    this.initialIsExcludedFromStats = false,
    this.initialIsExcludedFromBudget = false,
    this.feeAmount,
    this.initialCounterpartyId,
    this.initialNote,
    this.tagIds = const {},
  }) : fundingAllocations = List.unmodifiable(fundingAllocations),
       recognitionAllocations = List.unmodifiable(recognitionAllocations);

  final String? bookId;
  final AmortizationKind kind;
  final BookingRates bookingRates;
  final Money total;
  final List<AccountAmountAllocation> fundingAllocations;
  final String deferralAccountId;
  final List<AccountAmountAllocation> recognitionAllocations;
  final DateTime firstRecognitionAt;
  final AmortizationCadenceUnit cadenceUnit;
  final int cadenceInterval;
  final int recognitionCount;
  final DateTime occurredAt;
  final bool initialIsExcludedFromStats;
  final bool initialIsExcludedFromBudget;
  final Money? feeAmount;
  final String? initialCounterpartyId;
  final String? initialNote;
  final Set<String> tagIds;
}

class CreateAmortizationRefundCommand {
  CreateAmortizationRefundCommand({
    this.bookId,
    required this.bookingRates,
    required this.planId,
    required List<AccountAmountAllocation> categoryAllocations,
    required List<AccountAmountAllocation> settlementAllocations,
    required this.occurredAt,
    this.postedAt,
    this.note,
  }) : categoryAllocations = List.unmodifiable(categoryAllocations),
       settlementAllocations = List.unmodifiable(settlementAllocations);

  final String? bookId;
  final String planId;
  final List<AccountAmountAllocation> categoryAllocations;
  final List<AccountAmountAllocation> settlementAllocations;
  final DateTime occurredAt;
  final DateTime? postedAt;
  final BookingRates bookingRates;
  final String? note;
}

class EditAmortizationRefundCommand {
  EditAmortizationRefundCommand({
    required this.planId,
    required this.refundId,
    required List<AccountAmountAllocation> categoryAllocations,
    required List<AccountAmountAllocation> settlementAllocations,
    this.occurredAt,
    this.note,
    required this.now,
  }) : categoryAllocations = List.unmodifiable(categoryAllocations),
       settlementAllocations = List.unmodifiable(settlementAllocations);

  final String planId;
  final String refundId;
  final List<AccountAmountAllocation> categoryAllocations;
  final List<AccountAmountAllocation> settlementAllocations;
  final DateTime? occurredAt;
  final Patch<String?>? note;
  final DateTime now;
}

class DeleteAmortizationRefundCommand {
  const DeleteAmortizationRefundCommand({
    required this.planId,
    required this.refundId,
    required this.now,
  });

  final String planId;
  final String refundId;
  final DateTime now;
}

class UpdateAmortizationPlanCommand {
  final BookingRates bookingRates;
  UpdateAmortizationPlanCommand({
    required this.bookingRates,
    required this.planId,
    required this.total,
    required List<AccountAmountAllocation> fundingAllocations,
    required this.deferralAccountId,
    required List<AccountAmountAllocation> recognitionAllocations,
    required this.firstRecognitionAt,
    required this.cadenceUnit,
    required this.cadenceInterval,
    required this.recognitionCount,
    required this.occurredAt,
    required this.now,
    required this.note,
    this.counterpartyId,
    this.tagIds,
    this.initialIsExcludedFromStats = false,
    this.initialIsExcludedFromBudget = false,
    this.feeAmount,
  }) : fundingAllocations = List.unmodifiable(fundingAllocations),
       recognitionAllocations = List.unmodifiable(recognitionAllocations);

  final String planId;
  final Money total;
  final List<AccountAmountAllocation> fundingAllocations;
  final String deferralAccountId;
  final List<AccountAmountAllocation> recognitionAllocations;
  final DateTime firstRecognitionAt;
  final AmortizationCadenceUnit cadenceUnit;
  final int cadenceInterval;
  final int recognitionCount;
  final DateTime occurredAt;
  final DateTime now;
  final Patch<String?> note;
  final Patch<String?>? counterpartyId;
  final Set<String>? tagIds;
  final bool initialIsExcludedFromStats;
  final bool initialIsExcludedFromBudget;
  final Money? feeAmount;
}

class UpdateAmortizationConfigurationCommand {
  const UpdateAmortizationConfigurationCommand({
    required this.planId,
    required this.firstRecognitionAt,
    required this.cadenceUnit,
    required this.cadenceInterval,
    required this.recognitionCount,
    required this.now,
  });

  final String planId;
  final DateTime firstRecognitionAt;
  final AmortizationCadenceUnit cadenceUnit;
  final int cadenceInterval;
  final int recognitionCount;
  final DateTime now;
}

class TerminateAmortizationPlanCommand {
  TerminateAmortizationPlanCommand({
    this.bookId,
    this.returnBookingRates,
    required this.planId,
    required this.terminatedAt,
    required List<AccountAmountAllocation> categoryReturnAllocations,
    required List<AccountAmountAllocation> settlementAllocations,
  }) : categoryReturnAllocations = List.unmodifiable(categoryReturnAllocations),
       settlementAllocations = List.unmodifiable(settlementAllocations);

  final String? bookId;
  final String planId;
  final DateTime terminatedAt;

  /// Required only when the termination creates a positive return.
  final BookingRates? returnBookingRates;
  final List<AccountAmountAllocation> categoryReturnAllocations;
  final List<AccountAmountAllocation> settlementAllocations;
}

class EditAmortizationTerminationCommand {
  EditAmortizationTerminationCommand({
    this.bookId,
    this.returnBookingRates,
    required this.planId,
    required this.terminationId,
    required this.terminatedAt,
    required List<AccountAmountAllocation> categoryReturnAllocations,
    required List<AccountAmountAllocation> settlementAllocations,
  }) : categoryReturnAllocations = List.unmodifiable(categoryReturnAllocations),
       settlementAllocations = List.unmodifiable(settlementAllocations);

  final String? bookId;
  final String planId;
  final String terminationId;

  /// Required when adding a positive return; existing returns retain their rate.
  final BookingRates? returnBookingRates;
  final DateTime terminatedAt;
  final List<AccountAmountAllocation> categoryReturnAllocations;
  final List<AccountAmountAllocation> settlementAllocations;
}

class DeleteAmortizationTerminationCommand {
  const DeleteAmortizationTerminationCommand({
    required this.planId,
    required this.terminationId,
    required this.now,
  });

  final String planId;
  final String terminationId;
  final DateTime now;
}

class DeleteAmortizationPlanCommand {
  const DeleteAmortizationPlanCommand({required this.planId});

  final String planId;
}
