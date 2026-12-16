import 'package:flutter/material.dart';
import 'package:smartflow/feature/shared/widget/transaction/empty_transaction_card.dart';

class EmptyTransactionPreview extends StatelessWidget {
  const EmptyTransactionPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyTransactionCard(message: '暂无交易');
  }
}
