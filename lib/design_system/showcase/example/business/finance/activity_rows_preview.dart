import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';
import 'package:smartflow/widget/business/finance/finance_activity_row.dart';

import 'package:smartflow/design_system/widget/layout/app_list_divider.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';

class ActivityRowsPreview extends StatelessWidget {
  const ActivityRowsPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return PreviewBackdrop(
      child: AppSurface(
        variant: AppSurfaceVariant.outlined,
        child: Column(
          children: [
            FinanceActivityRow(
              label: '退款',
              occurredAt: DateTime(2026, 11, 18),
              amountLabel: '300',
              icon: RemixIcons.refund_2_line,
              onTap: () => showcaseMessage(context, '打开退款详情'),
            ),
            const AppListDivider(),
            for (final period in ['2026年', '2026年11月'])
              FinanceActivityRow.period(
                label: '缴费',
                periodLabel: period,
                amountLabel: '1200',
                supportingText: '缴费基数 8000',
                icon: RemixIcons.bank_card_line,
                onTap: () => showcaseMessage(context, '编辑 $period 缴费记录'),
              ),
          ],
        ),
      ),
    );
  }
}
