import 'package:smartflow/core/money/currency.dart';
import 'package:flutter/material.dart';
import 'package:smartflow/feature/shared/presentation/transaction_list_presentation.dart';
import 'package:smartflow/widget/business/transaction/transaction_day_card.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';
import 'package:smartflow/design_system/showcase/example/business/transaction/transaction_fixtures.dart';

class TransactionDayCardPreview extends StatelessWidget {
  const TransactionDayCardPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return PreviewBackdrop(
      child: TransactionDayCard(
        group: TransactionDayGroup(
          date: DateTime(2026, 5, 20),
          rows: sampleTransactionRows,
          incomeMinor: 800000,
          expenseMinor: 6800,
          currency: Currency.cny,
        ),
        onRowTap: (_) => showcaseMessage(context, '打开交易详情'),
        onRowQuickEdit: (_) => showcaseMessage(context, '打开快捷编辑'),
      ),
    );
  }
}
