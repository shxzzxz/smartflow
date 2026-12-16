import 'package:remixicon/remixicon.dart';

import '../../../application/credit/credit_query_api.dart';
import '../../../core/time/date_label.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_badge.dart';
import 'package:smartflow/design_system/widget/display/app_supporting_items.dart';
import 'package:smartflow/feature/shared/presentation/bill_item_row_presentation.dart';

String billItemLabel(BillItemReadModel item) {
  if (item.itemType == BillItemType.consumption) return '消费';
  return switch (item.installmentType) {
    null => '分期',
    InstallmentType.billConversion => '账单分期',
    InstallmentType.purchase => '消费分期',
    InstallmentType.disbursement =>
      item.accountKind == CreditLiabilityAccountKind.credit ? '现金分期' : '贷款分期',
  };
}

String billItemTitle(BillItemReadModel item) {
  if (item.itemType == BillItemType.consumption) {
    return billItemCompactName(item);
  }
  final contractName = _contractName(item);
  final periodNo = item.periodNo;
  if (contractName != null && periodNo != null) {
    return '$contractName 第$periodNo期';
  }
  if (contractName != null) return contractName;
  if (periodNo != null) return '${billItemLabel(item)} 第$periodNo期';
  return billItemLabel(item);
}

String billItemCompactName(BillItemReadModel item) {
  if (item.itemType == BillItemType.consumption) return '本期消费';
  return _contractName(item) ?? billItemLabel(item);
}

String? _contractName(BillItemReadModel item) {
  final name = item.contractName?.trim();
  return name == null || name.isEmpty ? null : name;
}

String? billItemDestination(BillItemReadModel item) {
  if (item.itemType != BillItemType.installment) return null;
  final contractId = item.contractId;
  return contractId == null ? null : '/installments/$contractId';
}

AppStatusBadgePresentation billItemStatusPresentation({
  required BillItemStatus status,
  required bool isOverdue,
}) {
  if (isOverdue) {
    return const AppStatusBadgePresentation(
      label: '已逾期',
      tone: AppStatusTone.danger,
    );
  }
  return switch (status) {
    BillItemStatus.pending => const AppStatusBadgePresentation(
      label: '待还',
      tone: AppStatusTone.warning,
    ),
    BillItemStatus.partiallyPaid => const AppStatusBadgePresentation(
      label: '部分已还',
      tone: AppStatusTone.warning,
    ),
    BillItemStatus.paid => const AppStatusBadgePresentation(
      label: '已核销',
      tone: AppStatusTone.success,
    ),
    BillItemStatus.overpaid => const AppStatusBadgePresentation(
      label: '溢缴',
      tone: AppStatusTone.primary,
    ),
    BillItemStatus.skipped => const AppStatusBadgePresentation(
      label: '已跳过',
      tone: AppStatusTone.neutral,
    ),
  };
}

BillItemRowPresentation billItemRowPresentation(BillItemReadModel item) {
  return BillItemRowPresentation(
    id: item.id,
    leadingIcon: item.itemType == BillItemType.consumption
        ? RemixIcons.shopping_bag_3_line
        : RemixIcons.calendar_schedule_line,
    title: billItemTitle(item),
    supportingTexts: [
      if (item.itemType == BillItemType.installment)
        AppSupportingItem(billItemLabel(item)),
      AppSupportingItem('还款 ${formatDateLabel(item.repaymentDate)}'),
      if (item.itemType == BillItemType.consumption &&
          item.startInclusive != null &&
          item.endInclusive != null)
        AppSupportingItem(
          '统计 ${_formatMonthDay(item.startInclusive!)} - '
          '${_formatMonthDay(item.endInclusive!)}',
        ),
    ],
    amount: item.remainingTotal,
    status: billItemStatusPresentation(
      status: item.status,
      isOverdue: item.isOverdue,
    ),
  );
}

String _formatMonthDay(DateTime date) {
  return '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
