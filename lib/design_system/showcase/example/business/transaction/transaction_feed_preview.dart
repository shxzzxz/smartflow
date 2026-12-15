import 'package:smartflow/core/money/currency.dart';
import 'package:flutter/material.dart';
import 'package:smartflow/feature/shared/presentation/transaction_list_presentation.dart';
import 'package:smartflow/widget/business/transaction/transaction_feed.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';
import 'package:smartflow/design_system/showcase/example/business/transaction/transaction_fixtures.dart';
import 'empty_transaction_preview.dart';

class TransactionFeedPreview extends StatelessWidget {
  const TransactionFeedPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 360,
          child: TransactionFeedScrollView(
            groups: [
              TransactionDayGroup(
                date: DateTime(2026, 5, 20),
                rows: sampleTransactionRows,
                incomeMinor: 800000,
                expenseMinor: 6800,
                currency: Currency.cny,
              ),
            ],
            hasMore: true,
            onLoadMore: () => showcaseMessage(context, '已请求加载更多'),
          ),
        ),
        const EmptyTransactionPreview(),
      ],
    );
  }
}
