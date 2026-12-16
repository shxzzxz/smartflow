import 'package:smartflow/core/money/currency.dart';
import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/feature/shared/presentation/bill_item_row_presentation.dart';
import 'package:smartflow/feature/shared/widget/finance/bill_item_row.dart';
import 'package:smartflow/feature/shared/presentation/finance_summary_row_presentation.dart';
import 'package:smartflow/feature/shared/widget/finance/bill_summary_list.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_badge.dart';
import 'package:smartflow/design_system/widget/display/app_supporting_items.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';

import 'package:smartflow/showcase/framework/showcase_preview.dart';

class BillRowsPreview extends StatelessWidget {
  const BillRowsPreview({super.key});

  @override
  Widget build(BuildContext context) {
    const summary = FinanceSummaryRowPresentation(
      id: 'bill',
      title: '2026年07月',
      amount: Money(minorUnits: 320000, currency: Currency.cny),
      supportingTexts: [AppSupportingItem('2 条明细')],
      status: AppStatusBadgePresentation(
        label: '已出账',
        tone: AppStatusTone.warning,
      ),
    );
    const item = BillItemRowPresentation(
      id: 'item',
      leadingIcon: RemixIcons.shopping_bag_3_line,
      title: '消费',
      supportingTexts: [AppSupportingItem('还款 2026-07-25')],
      amount: Money(minorUnits: 120000, currency: Currency.cny),
      status: AppStatusBadgePresentation(
        label: '待还',
        tone: AppStatusTone.warning,
      ),
    );
    return Column(
      spacing: AppSpacing.space12,
      children: [
        BillSummaryList(
          items: const [summary],
          emptyMessage: '暂无账单',
          onTap: (_) => showcaseMessage(context, '打开账单详情'),
        ),
        AppSurface(
          child: BillItemRow(
            presentation: item,
            onTap: () => showcaseMessage(context, '打开账单明细'),
          ),
        ),
        BillSummaryList(items: const [], emptyMessage: '暂无账单', onTap: (_) {}),
      ],
    );
  }
}
