import 'package:flutter/material.dart';
import 'package:smartflow/widget/business/transaction/transaction_row.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';
import 'package:smartflow/design_system/showcase/example/business/transaction/transaction_fixtures.dart';

class TransactionRowsPreview extends StatelessWidget {
  const TransactionRowsPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space12,
      children: [
        AppSurface(
          variant: AppSurfaceVariant.outlined,
          child: Column(
            children: [
              for (
                var index = 0;
                index < sampleTransactionRows.length;
                index++
              ) ...[
                TransactionRow(
                  presentation: sampleTransactionRows[index],
                  enableQuickEdit: false,
                  onTap: () => showcaseMessage(context, '打开交易详情'),
                ),
                if (index < sampleTransactionRows.length - 1)
                  const Divider(height: AppSpacing.space2),
              ],
            ],
          ),
        ),
        ShowcaseState(
          label: '批量选择',
          child: AppSurface(
            variant: AppSurfaceVariant.outlined,
            child: Column(
              children: [
                for (
                  var index = 0;
                  index < sampleTransactionRows.length;
                  index++
                ) ...[
                  TransactionRow(
                    presentation: sampleTransactionRows[index].copyWith(
                      selectable: true,
                      selected: index == 0,
                    ),
                    enableQuickEdit: false,
                    onTap: () => showcaseMessage(context, '切换选中状态'),
                    onSelectionChanged: (_) =>
                        showcaseMessage(context, '切换选中状态'),
                  ),
                  if (index < sampleTransactionRows.length - 1)
                    const Divider(height: AppSpacing.space2),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
