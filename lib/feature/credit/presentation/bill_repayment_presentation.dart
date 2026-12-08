import 'package:smartflow/feature/shared/view_model/input_currency.dart';
import '../../../application/credit/credit_query_api.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../core/time/date_label.dart';
import 'bill_repayment_allocation.dart';

Money? _parseOptionalBillRepaymentMoneyText(String value, Currency currency) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return Money.zero(currency);
  final money = Money.tryParse(trimmed, currency: currency);
  return money != null && money.minorUnits >= 0 ? money : null;
}

RepaymentAmountBreakdown? _billRepaymentAmountFromText({
  required String principalText,
  required String interestText,
  required String feeText,
  required String discountText,
  required Currency currency,
}) {
  final principal = _parseOptionalBillRepaymentMoneyText(
    principalText,
    currency,
  );
  final interest = _parseOptionalBillRepaymentMoneyText(interestText, currency);
  final fee = _parseOptionalBillRepaymentMoneyText(feeText, currency);
  final discount = _parseOptionalBillRepaymentMoneyText(discountText, currency);
  if (principal == null ||
      interest == null ||
      fee == null ||
      discount == null) {
    return null;
  }
  return RepaymentAmountBreakdown(
    principal: principal,
    interest: interest,
    fee: fee,
    discount: discount,
  );
}

BillRepaymentAllocationReview? billRepaymentManualAllocationReviewFromText({
  required List<BillRepaymentAllocationLine> lines,
  required Map<String, RepaymentAmountBreakdown> manualAllocations,
  required String principalText,
  required String interestText,
  required String feeText,
  required String discountText,
  Currency? currency,
}) {
  final unit =
      currency ??
      lines.firstOrNull?.expected.principal.currency ??
      defaultInputCurrency;
  final amount = _billRepaymentAmountFromText(
    principalText: principalText,
    interestText: interestText,
    feeText: feeText,
    discountText: discountText,
    currency: unit,
  );
  if (amount == null) return null;
  return billRepaymentManualAllocationReview(
    lines: lines,
    manualAllocations: manualAllocations,
    amount: amount,
  );
}

BillRepaymentAllocationReview billRepaymentManualAllocationReview({
  required List<BillRepaymentAllocationLine> lines,
  required Map<String, RepaymentAmountBreakdown> manualAllocations,
  required RepaymentAmountBreakdown amount,
}) {
  final allocations = <BillRepaymentAllocationDraft>[];
  for (final line in lines) {
    final manual =
        manualAllocations[line.billItemId] ??
        RepaymentAmountBreakdown.zeroFor(line.expected.principal.currency);
    if (!_hasPositiveAmount(manual)) continue;
    allocations.add(
      BillRepaymentAllocationDraft(
        billItemId: line.billItemId,
        allocated: manual,
      ),
    );
  }
  return BillRepaymentAllocator(
    lines: lines,
  ).reviewManual(amount: amount, allocations: allocations);
}

String billRepaymentDateText(BillRepaymentReadModel repayment) {
  return '还款日 ${formatDateLabel(repayment.displayTime)}';
}

String billRepaymentBreakdownText(BillRepaymentReadModel repayment) {
  final amount = repayment.allocated;
  return '本 ${amount.principal.format()} '
      '息 ${amount.interest.format()} '
      '费 ${amount.fee.format()}';
}

bool _hasPositiveAmount(RepaymentAmountBreakdown amount) {
  return amount.principal.minorUnits > 0 ||
      amount.interest.minorUnits > 0 ||
      amount.fee.minorUnits > 0 ||
      amount.discount.minorUnits > 0;
}
