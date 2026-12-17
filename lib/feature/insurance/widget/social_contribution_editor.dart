import 'package:smartflow/core/money/currency.dart';
import 'package:flutter/material.dart';

import '../../../application/insurance/insurance_query_api.dart';
import '../../../core/money/money.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/widget/form/app_plain_form_field.dart';
import 'package:smartflow/design_system/widget/form/app_plain_text_area_form_row.dart';
import 'package:smartflow/design_system/widget/menu/app_select.dart';
import 'package:smartflow/feature/shared/widget/finance/money_input.dart';
import '../presentation/insurance_presentation.dart';

class SocialContributionEditorDialog extends StatefulWidget {
  const SocialContributionEditorDialog({
    required this.baseCurrency,
    super.key,
    this.existing,
  });

  final Currency baseCurrency;
  final SocialContributionRecord? existing;

  @override
  State<SocialContributionEditorDialog> createState() =>
      _SocialContributionEditorDialogState();
}

class _SocialContributionEditorDialogState
    extends State<SocialContributionEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _year = TextEditingController(
    text: (widget.existing?.year ?? DateTime.now().year).toString(),
  );
  late final _base = TextEditingController(
    text: insuranceMoneyInputText(widget.existing?.contributionBase),
  );
  late final _amount = TextEditingController(
    text: insuranceMoneyInputText(widget.existing?.contributionAmount),
  );
  late final _note = TextEditingController(text: widget.existing?.note ?? '');
  late var _month = widget.existing?.month ?? 0;
  Currency get _baseUnit =>
      widget.existing?.contributionBase?.currency ?? widget.baseCurrency;
  Currency get _amountUnit =>
      widget.existing?.contributionAmount?.currency ?? widget.baseCurrency;

  @override
  void dispose() {
    _year.dispose();
    _base.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? '添加缴费记录' : '编辑缴费记录'),
      scrollable: true,
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppPlainIntegerFormRow(
              key: const ValueKey('contribution-year-input'),
              label: '缴费年份',
              hintText: '例如：2026',
              controller: _year,
              requiredIndicator: true,
              validator: (value) {
                final year = int.tryParse(value?.trim() ?? '');
                return year == null || year < 1900 || year > 2100
                    ? '请输入 1900 至 2100 年之间的年份'
                    : null;
              },
            ),
            AppPlainSelectMenuFormRow<int>(
              key: const ValueKey('contribution-month-input'),
              label: '缴费月份',
              value: _month,
              options: [
                const AppSelectOption(value: 0, label: '不填写'),
                for (var month = 1; month <= 12; month++)
                  AppSelectOption(value: month, label: '$month月'),
              ],
              onChanged: (value) => setState(() => _month = value),
            ),
            MoneyPlainFormRow(
              key: const ValueKey('contribution-base-input'),
              label: '缴费基数',
              controller: _base,
              hintText: '可选',
              validator: (value) => validateOptionalNonNegativeMoneyText(
                value,
                currency: _baseUnit,
              ),
              currency: _baseUnit,
            ),
            MoneyPlainFormRow(
              key: const ValueKey('contribution-amount-input'),
              label: '缴费金额',
              controller: _amount,
              hintText: '请输入缴费金额',
              requiredIndicator: true,
              validator: (value) =>
                  validateNonNegativeMoneyText(value, currency: _amountUnit),
              currency: _amountUnit,
            ),
            AppPlainTextAreaFormRow(
              key: const ValueKey('contribution-note-input'),
              label: '缴费说明',
              controller: _note,
              hintText: '可选',
              layout: AppPlainFormRowLayout.vertical,
            ),
          ],
        ),
      ),
      actions: [
        SfButton(
          onPressed: () => Navigator.of(context).pop(),
          label: '取消',
          style: const SfButtonStyle.borderless(),
        ),
        SfButton(onPressed: _save, label: '确定'),
      ],
    );
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final note = _note.text.trim();
    Navigator.of(context).pop(
      SocialContributionDraft(
        year: int.parse(_year.text.trim()),
        month: _month == 0 ? null : _month,
        contributionBase: Money.tryParse(
          _base.text.trim(),
          currency: _baseUnit,
        ),
        contributionAmount: Money.tryParse(
          _amount.text.trim(),
          currency: _amountUnit,
        )!,
        note: note.isEmpty ? null : note,
      ),
    );
  }
}

class SocialContributionDraft {
  const SocialContributionDraft({
    required this.year,
    this.month,
    this.contributionBase,
    required this.contributionAmount,
    this.note,
  });

  final int year;
  final int? month;
  final Money? contributionBase;
  final Money contributionAmount;
  final String? note;
}
