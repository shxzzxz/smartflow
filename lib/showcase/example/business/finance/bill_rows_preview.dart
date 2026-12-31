import 'package:smartflow/core/money/currency.dart';
import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/feature/shared/presentation/bill_item_row_presentation.dart';
import 'package:smartflow/feature/shared/widget/finance/bill_item_row.dart';
import 'package:smartflow/feature/shared/presentation/finance_summary_row_presentation.dart';
import 'package:smartflow/feature/shared/widget/finance/bill_summary_list.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';

import 'package:smartflow/showcase/framework/showcase_preview.dart';

class BillRowsPreview extends StatelessWidget {
  const BillRowsPreview({super.key});

  @override
  Widget build(BuildContext context) {
    const summary = FinanceSummaryRowPresentation(
      id: 'bill',
      title: '2026年07月',
      amount: Money(minorUnits: 320000, currency: Currency.cny),
      supportingTexts: [SfLabelData(label: '2 条明细')],
      status: SfLabelData(label: '已出账', tone: SfStatusTone.warning),
    );
    const item = BillItemRowPresentation(
      id: 'item',
      leadingIcon: RemixIcons.shopping_bag_3_line,
      title: '消费',
      supportingTexts: [SfLabelData(label: '还款 2026-07-25')],
      amount: Money(minorUnits: 120000, currency: Currency.cny),
      status: SfLabelData(label: '待还', tone: SfStatusTone.warning),
    );
    return Column(
      spacing: AppSpacing.space12,
      children: [
        BillSummaryList(
          items: const [summary],
          emptyMessage: '暂无账单',
          onTap: (_) => showcaseMessage(context, '打开账单详情'),
        ),
        SfCard(
          padding: EdgeInsets.zero,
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
