import 'package:remixicon/remixicon.dart';

import '../../../application/credit/credit_query_api.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/feature/shared/presentation/bill_item_row_presentation.dart';
import 'package:smartflow/feature/shared/presentation/finance_summary_row_presentation.dart';

import '../../credit/presentation/bill_item_presentation.dart';
import '../../credit/presentation/bill_status_presentation.dart';
import '../../shared/presentation/account_lookup.dart';
import '../../shared/presentation/transaction_list_presentation.dart';

sealed class CalendarBillRowPresentation {
  const CalendarBillRowPresentation();
}

final class CalendarBillDueRowPresentation extends CalendarBillRowPresentation {
  const CalendarBillDueRowPresentation({
    required this.billId,
    required this.presentation,
  });

  final String billId;
  final BillItemRowPresentation presentation;
}

final class CalendarBillSummaryRowPresentation
    extends CalendarBillRowPresentation {
  const CalendarBillSummaryRowPresentation({required this.summary});

  final FinanceSummaryRowPresentation summary;
}

List<CalendarBillRowPresentation> buildCalendarDayBillRows({
  required DateTime date,
  required List<CreditDueCalendarItemReadModel> items,
  required AccountLookup accountLookup,
}) {
  return [
    for (final item in items)
      if (isSameDate(item.dueDate, date))
        CalendarBillDueRowPresentation(
          billId: item.billId,
          presentation: BillItemRowPresentation(
            id: item.billItemId,
            leadingIcon: RemixIcons.bill_line,
            title: accountLookup.find(item.accountId)?.name ?? '未知账户',
            supportingTexts: [
              SfLabelData(
                label: switch (item.itemType) {
                  BillItemType.consumption => '消费明细',
                  BillItemType.installment => '分期明细',
                },
              ),
            ],
            amount: item.pendingTotal,
            status: billItemStatusPresentation(
              status: item.status,
              isOverdue: item.isOverdue,
            ),
            showChevron: true,
          ),
        ),
  ];
}

List<CalendarBillRowPresentation> buildCalendarMonthBillRows({
  required List<MonthlyBillSummaryReadModel> bills,
  required AccountLookup accountLookup,
}) {
  return [
    for (final bill in bills)
      CalendarBillSummaryRowPresentation(
        summary: FinanceSummaryRowPresentation(
          id: bill.billId,
          title: accountLookup.find(bill.accountId)?.name ?? '未知账户',
          supportingTexts: [SfLabelData(label: '${bill.itemCount} 条明细')],
          amount: bill.status == BillStatus.settled
              ? bill.expectedPrincipal +
                    bill.expectedInterest +
                    bill.expectedFee
              : bill.pendingTotal,
          status: billStatusBadgePresentation(bill.status),
          showChevron: true,
        ),
      ),
  ];
}
