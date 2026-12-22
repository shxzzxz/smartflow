import 'package:smartflow/core/money/currency.dart';
import 'package:flutter/material.dart';

import '../../../application/insurance/insurance_command_api.dart';
import '../../../core/money/money.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/feature/shared/widget/finance/money_input.dart';
import '../presentation/insurance_presentation.dart';

class InsurancePremiumPlanDraft {
  const InsurancePremiumPlanDraft(this.plan);

  final PremiumPlan? plan;
}

class InsurancePremiumPlanEditorDialog extends StatefulWidget {
  const InsurancePremiumPlanEditorDialog({
    required this.baseCurrency,
    super.key,
    this.existing,
  });

  final Currency baseCurrency;
  final PremiumPlan? existing;

  @override
  State<InsurancePremiumPlanEditorDialog> createState() =>
      _InsurancePremiumPlanEditorDialogState();
}

class _InsurancePremiumPlanEditorDialogState
    extends State<InsurancePremiumPlanEditorDialog> {
  Currency get _currency =>
      widget.existing?.amount?.currency ?? widget.baseCurrency;
  final _formKey = GlobalKey<FormState>();
  late var _frequency = widget.existing?.frequency ?? PremiumFrequency.other;
  late final _termCount = TextEditingController(
    text: widget.existing?.termCount?.toString() ?? '',
  );
  late final _amount = TextEditingController(
    text: insuranceMoneyInputText(widget.existing?.amount),
  );

  @override
  void dispose() {
    _termCount.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SfDialog(
      title: '缴费配置',
      neutralAction: widget.existing == null
          ? null
          : SfDialogAction(
              label: '清除配置',
              tone: SfActionTone.danger,
              onPressed: () => Navigator.of(
                context,
              ).pop(const InsurancePremiumPlanDraft(null)),
            ),
      secondaryAction: SfDialogAction(
        label: '取消',
        onPressed: () => Navigator.of(context).pop(),
      ),
      primaryAction: SfDialogAction(label: '保存', onPressed: _save),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SfFormItem(
              key: const ValueKey('commercial-premium-frequency-choice'),
              label: '缴费频率',
              requiredIndicator: true,
              minHeight: SfChipSize.small.minHeight(context, rows: 2),
              child: SfChipGroup<PremiumFrequency>.single(
                selected: _frequency,
                style: const SfChipStyle(size: SfChipSize.small),
                layout: SfChipLayout.wrap,
                options: [
                  for (final frequency in PremiumFrequency.values)
                    SfChipOption(value: frequency, label: frequency.label),
                ],
                onChanged: (value) => setState(() => _frequency = value),
              ),
            ),
            SfTextField.integer(
              key: const ValueKey('commercial-premium-term-count'),
              label: '缴费期数',
              controller: _termCount,
              hintText: '可选，例如：20',
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return null;
                final count = int.tryParse(text);
                return count == null || count <= 0 ? '请输入正整数' : null;
              },
            ),
            MoneyPlainFormRow(
              key: const ValueKey('commercial-premium-amount'),
              label: '期缴金额',
              controller: _amount,
              hintText: '可选',
              validator: (value) => validateOptionalNonNegativeMoneyText(
                value,
                currency: _currency,
              ),
              currency: _currency,
            ),
          ],
        ),
      ),
    );
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      InsurancePremiumPlanDraft(
        PremiumPlan(
          frequency: _frequency,
          termCount: int.tryParse(_termCount.text.trim()),
          amount: Money.tryParse(_amount.text.trim(), currency: _currency),
        ),
      ),
    );
  }
}
