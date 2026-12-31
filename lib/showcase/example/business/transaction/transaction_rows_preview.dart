import 'package:flutter/material.dart';
import 'package:smartflow/feature/shared/widget/transaction/transaction_row.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';

import 'package:smartflow/showcase/framework/showcase_preview.dart';
import 'package:smartflow/showcase/example/business/transaction/transaction_fixtures.dart';

class TransactionRowsPreview extends StatefulWidget {
  const TransactionRowsPreview({super.key});

  @override
  State<TransactionRowsPreview> createState() => _TransactionRowsPreviewState();
}

class _TransactionRowsPreviewState extends State<TransactionRowsPreview> {
  final _selectedIds = {sampleTransactionRows.first.transactionId};

  void _select(String id, bool selected) => setState(() {
    if (selected) {
      _selectedIds.add(id);
    } else {
      _selectedIds.remove(id);
    }
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space12,
      children: [
        SfCard(
          variant: SfCardVariant.outlined,
          padding: EdgeInsets.zero,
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
          label: '长标题、业务摘要与大额支出',
          child: SfCard(
            padding: EdgeInsets.zero,
            child: TransactionRow(presentation: sampleLargeExpenseRow),
          ),
        ),
        ShowcaseState(
          label: '批量选择 · 已选 ${_selectedIds.length} 笔',
          child: SfCard(
            variant: SfCardVariant.outlined,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final row in sampleTransactionRows) ...[
                  if (row != sampleTransactionRows.first)
                    const Divider(height: AppSpacing.space2),
                  TransactionRow(
                    presentation: row.copyWith(
                      selectable: true,
                      selected: _selectedIds.contains(row.transactionId),
                    ),
                    enableQuickEdit: false,
                    onTap: () => _select(
                      row.transactionId,
                      !_selectedIds.contains(row.transactionId),
                    ),
                    onSelectionChanged: (selected) =>
                        _select(row.transactionId, selected),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
