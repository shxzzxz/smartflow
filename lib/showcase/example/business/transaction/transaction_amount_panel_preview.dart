import 'package:smartflow/core/money/currency.dart';
import 'package:flutter/material.dart';
import 'package:smartflow/feature/shared/widget/finance/money_input.dart';
import 'package:smartflow/feature/shared/presentation/money_semantic.dart';
import 'package:smartflow/feature/shared/widget/transaction/transaction_amount_input.dart';

import 'package:smartflow/showcase/framework/showcase_preview.dart';

class TransactionAmountPanelPreview extends StatefulWidget {
  const TransactionAmountPanelPreview({super.key});
  @override
  State<TransactionAmountPanelPreview> createState() =>
      _TransactionAmountPanelPreviewState();
}

class _TransactionAmountPanelPreviewState
    extends State<TransactionAmountPanelPreview> {
  final _panelAmountController = TextEditingController(text: '88.00');
  final _panelNoteController = TextEditingController();

  @override
  void dispose() {
    _panelAmountController.dispose();
    _panelNoteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _transactionAmountPanelPreview();

  Widget _transactionAmountPanelPreview() {
    return ShowcaseState(
      label: '支出语义（金额由数字键盘驱动，备注可输入）',
      child: PreviewBackdrop(
        child: TransactionAmountInput(
          amountController: _panelAmountController,
          noteController: _panelNoteController,
          semantic: MoneySemantic.expense,
          amountValidator: (value) =>
              validatePositiveMoneyText(value, currency: Currency.cny),
          currency: Currency.cny,
        ),
      ),
    );
  }
}
