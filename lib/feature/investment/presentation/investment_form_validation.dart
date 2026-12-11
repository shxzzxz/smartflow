import 'package:rational/rational.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/booking_rates.dart';
import '../../../core/money/money.dart';

String? validateInvestmentName(String? value, String label) =>
    value == null || value.trim().isEmpty ? '请输入$label。' : null;

String? validateInvestmentCode(String? value) =>
    value == null ||
        !RegExp(r'^[A-Z0-9.\-]+$').hasMatch(value.trim().toUpperCase())
    ? '请输入有效的产品代码。'
    : null;

String? validateInvestmentMoney(
  String? value,
  Currency currency, {
  bool required = false,
}) {
  if (value == null || value.trim().isEmpty) {
    return required ? '请输入金额。' : null;
  }
  final money = Money.tryParse(value, currency: currency);
  return money == null || money.minorUnits < 0
      ? '请输入有效的非负金额，最多保留${currency.digits}位小数。'
      : null;
}

String? validateInvestmentRate(String? value, {bool required = false}) {
  if (value == null || value.trim().isEmpty) {
    return required ? '请输入正入账汇率。' : null;
  }
  try {
    if (parseInvestmentRate(value).signum > 0) return null;
  } on FormatException {
    return '请输入有效的正入账汇率。';
  }
  return '请输入有效的正入账汇率。';
}

Rational parseInvestmentRate(String value) {
  final text = value.trim();
  return text.contains('/')
      ? BookingRates.decodeRate(text)
      : Rational.parse(text);
}
