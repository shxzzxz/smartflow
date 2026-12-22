import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/form.dart';

const moneyInputMaxDigits = 12;

TextInputFormatter moneyInputFormatterFor(Currency currency) =>
    TextInputFormatter.withFunction(
      (oldValue, newValue) => _isAcceptedMoneyInputText(newValue.text, currency)
          ? newValue
          : oldValue,
    );

String appendMoneyInputText(
  String current,
  String input, {
  required Currency currency,
}) {
  if (input == '.') {
    if (current.contains('.')) return current;
    final next = current.isEmpty ? '0.' : '$current.';
    return _isAcceptedMoneyInputText(next, currency) ? next : current;
  }

  if (input.length != 1 || !RegExp(r'^\d$').hasMatch(input)) {
    return current;
  }

  final next = current == '0' ? input : '$current$input';
  return _isAcceptedMoneyInputText(next, currency) ? next : current;
}

String deleteLastMoneyInputText(String current) {
  if (current.isEmpty) return current;
  return current.substring(0, current.length - 1);
}

String? validatePositiveMoneyText(
  String? value, {
  required Currency currency,
  String invalidMessage = '请输入有效金额',
  String nonPositiveMessage = '金额必须大于 0',
}) {
  if (!_isValidMoneyValueText(value?.trim() ?? '', currency)) {
    return invalidMessage;
  }
  final money = Money.tryParse(value, currency: currency);
  if (money == null) return invalidMessage;
  return money.minorUnits > 0 ? null : nonPositiveMessage;
}

String? validateNonNegativeMoneyText(
  String? value, {
  required Currency currency,
  String invalidMessage = '请输入有效金额',
  String negativeMessage = '金额不能小于 0',
}) {
  if (!_isValidMoneyValueText(value?.trim() ?? '', currency)) {
    return invalidMessage;
  }
  final money = Money.tryParse(value, currency: currency);
  if (money == null) return invalidMessage;
  return money.minorUnits >= 0 ? null : negativeMessage;
}

String? validateOptionalNonNegativeMoneyText(
  String? value, {
  required Currency currency,
  String invalidMessage = '请输入有效金额',
  String negativeMessage = '金额不能小于 0',
}) {
  final trimmed = value?.trim() ?? '';
  if (trimmed.isEmpty) return null;
  return validateNonNegativeMoneyText(
    trimmed,
    currency: currency,
    invalidMessage: invalidMessage,
    negativeMessage: negativeMessage,
  );
}

int? parseMoneyMinorUnitsOrNull(String? value, {required Currency currency}) {
  return Money.tryParse(value, currency: currency)?.minorUnits;
}

bool _isAcceptedMoneyInputText(String text, Currency currency) {
  if (!_isValidMoneyValueText(text, currency)) return false;
  final digitCount = text.replaceAll(RegExp(r'[-.]'), '').length;
  return !(text.endsWith('.') && digitCount >= moneyInputMaxDigits);
}

bool _isValidMoneyValueText(String text, Currency currency) {
  final pattern = currency.digits == 0
      ? r'^-?\d*$'
      : r'^-?\d*(?:\.\d{0,'
            '${currency.digits}'
            r'})?$';
  if (!RegExp(pattern).hasMatch(text)) return false;
  return text.replaceAll(RegExp(r'[-.]'), '').length <= moneyInputMaxDigits;
}

class MoneyPlainFormRow extends StatelessWidget {
  const MoneyPlainFormRow({
    required this.label,
    required this.controller,
    required this.currency,
    super.key,
    this.hintText,
    this.supportingText,
    this.requiredIndicator = false,
    this.validator,
    this.onChanged,
    this.textAlign = TextAlign.left,
    this.minHeight = AppFormTokens.rowMinHeight,
  });

  final String label;
  final Currency currency;
  final TextEditingController controller;
  final String? hintText;
  final String? supportingText;
  final bool requiredIndicator;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final TextAlign textAlign;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    return SfTextField(
      label: label,
      controller: controller,
      hintText: hintText,
      supportingText: supportingText,
      requiredIndicator: requiredIndicator,
      keyboardType: TextInputType.numberWithOptions(
        decimal: currency.digits != 0,
        signed: true,
      ),
      inputFormatters: [moneyInputFormatterFor(currency)],
      validator: validator,
      onChanged: onChanged,
      contentAlignment: textAlign,
      minHeight: minHeight,
    );
  }
}
