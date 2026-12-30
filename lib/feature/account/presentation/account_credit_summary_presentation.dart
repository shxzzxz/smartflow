import 'package:smartflow/application/credit/credit_query_api.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/shared/account_profile/account_profile_kind.dart';
import 'package:smartflow/feature/shared/presentation/finance_summary_row_presentation.dart';

import '../../credit/presentation/bill_status_presentation.dart';

FinanceSummaryRowPresentation billAccountCreditSummary(
  BillSummaryReadModel bill,
) {
  final status = _billStatus(bill);
  return FinanceSummaryRowPresentation(
    id: bill.id,
    title: _billTitle(bill.period),
    amount: bill.pendingAmount,
    amountLabel: null,
    supportingTexts: [
      // Kept for legacy read models; persisted bill summaries no longer
      // populate a bill-level repayment date.
      if (bill.windowRepaymentDate != null)
        SfLabelData(label: _billRepaymentLabel(bill.windowRepaymentDate!)),
      SfLabelData(label: '${bill.itemCount} 条明细'),
      if (bill.overdueItemCount > 0)
        SfLabelData(
          label: '${bill.overdueItemCount} 条逾期',
          tone: SfStatusTone.danger,
        ),
    ],
    status: status,
  );
}

String _billRepaymentLabel(DateTime repaymentDate) {
  return '还款 ${repaymentDate.month.toString().padLeft(2, '0')}-'
      '${repaymentDate.day.toString().padLeft(2, '0')}';
}

FinanceSummaryRowPresentation installmentAccountCreditSummary(
  InstallmentDTO contract, {
  required AccountProfileKind accountKind,
}) {
  return FinanceSummaryRowPresentation(
    id: contract.id,
    title: contract.name,
    amount: contract.principal,
    supportingTexts: [
      SfLabelData(
        label: _installmentSourceLabel(
          contract.installmentType,
          accountKind: accountKind,
        ),
      ),
      SfLabelData(label: '${contract.repaymentProgress.totalPeriodCount} 期'),
      SfLabelData(
        label: contract.stageTerms.stages.length > 1
            ? '${contract.stageTerms.stages.length} 个阶段'
            : _repaymentMethodLabel(
                contract.stageTerms.repayments.single.method,
              ),
      ),
    ],
    status: switch (contract.status) {
      InstallmentContractStatus.active => const SfLabelData(
        label: '进行中',
        tone: SfStatusTone.primary,
      ),
      InstallmentContractStatus.settled => const SfLabelData(
        label: '已结清',
        tone: SfStatusTone.success,
      ),
    },
  );
}

SfLabelData _billStatus(BillSummaryReadModel bill) {
  if (bill.overdueItemCount > 0) {
    return const SfLabelData(label: '已逾期', tone: SfStatusTone.danger);
  }
  return billStatusBadgePresentation(bill.status);
}

String _billTitle(BillPeriod period) {
  return '${period.year}年${period.month.toString().padLeft(2, '0')}月';
}

String _installmentSourceLabel(
  InstallmentType installmentType, {
  required AccountProfileKind accountKind,
}) {
  return switch (installmentType) {
    InstallmentType.billConversion => '账单分期',
    InstallmentType.purchase => '消费分期',
    InstallmentType.disbursement => switch (accountKind) {
      AccountProfileKind.credit => '现金分期',
      AccountProfileKind.loan => '贷款分期',
      _ => '放款分期',
    },
  };
}

String _repaymentMethodLabel(InstallmentRepaymentMethod method) {
  return switch (method) {
    InstallmentRepaymentMethod.equalInstallment => '等额本息',
    InstallmentRepaymentMethod.equalPrincipal => '等额本金',
    InstallmentRepaymentMethod.interestFirst => '先息后本',
    InstallmentRepaymentMethod.flatFee => '一次性手续费',
    InstallmentRepaymentMethod.custom => '自定义',
  };
}
