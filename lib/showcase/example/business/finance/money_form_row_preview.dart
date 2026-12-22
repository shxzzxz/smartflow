import 'package:smartflow/core/money/currency.dart';
import 'package:flutter/material.dart';
import 'package:smartflow/feature/shared/widget/finance/money_input.dart';

import 'package:smartflow/design_system/design_system.dart';

class MoneyFormRowPreview extends StatefulWidget {
  const MoneyFormRowPreview({super.key});
  @override
  State<MoneyFormRowPreview> createState() => _MoneyFormRowPreviewState();
}

class _MoneyFormRowPreviewState extends State<MoneyFormRowPreview> {
  final _moneyController = TextEditingController(text: '128.00');
  final _moneyHintController = TextEditingController();

  @override
  void dispose() {
    _moneyController.dispose();
    _moneyHintController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _moneyFormRowPreview();

  Widget _moneyFormRowPreview() {
    return SfFormSection(
      variant: SfFormSectionVariant.plain,
      children: [
        MoneyPlainFormRow(
          label: '必填状态',
          controller: _moneyController,
          requiredIndicator: true,
          hintText: '0.00',
          currency: Currency.cny,
        ),
        MoneyPlainFormRow(
          label: '辅助说明',
          controller: _moneyHintController,
          hintText: '0.00',
          supportingText: '仅允许数字与两位小数',
          currency: Currency.cny,
        ),
      ],
    );
  }
}
