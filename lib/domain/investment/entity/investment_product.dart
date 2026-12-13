import '../../../core/money/currency.dart';
import '../valobj/investment_enum.dart';
import '../valobj/investment_error_code.dart';

class InvestmentProduct {
  const InvestmentProduct({
    required this.id,
    required this.code,
    required this.name,
    required this.currency,
    required this.kind,
    this.exchange,
  });
  final String id;
  final String code;
  final String name;
  final Currency currency;
  final InvestmentProductKind kind;
  final SecurityExchange? exchange;

  InvestmentProduct resolveExisting(InvestmentProduct? existing) {
    validate();
    if (existing != null &&
        (existing.currency != currency ||
            existing.kind != kind ||
            existing.code != code ||
            existing.exchange != exchange)) {
      invalidInvestment('产品代码、币种、类别或交易所与已有产品资料不一致。');
    }
    return existing ?? this;
  }

  void ensureRevisionOf(InvestmentProduct previous, InvestmentProduct? match) {
    validate();
    if (previous.id != id ||
        previous.currency != currency ||
        previous.kind != kind) {
      invalidInvestment('更正产品资料不能改变交易币种或类别。');
    }
    if (match != null && match.id != id) {
      invalidInvestment('该代码、币种、类别及交易所已有其他产品。');
    }
  }

  static String normalizeCode(String input, Currency currency) {
    final code = input.trim().toUpperCase();
    if (code.isEmpty || !RegExp(r'^[A-Z0-9.\-]+$').hasMatch(code)) {
      invalidInvestment('请输入有效的产品代码。');
    }
    return currency == Currency.hkd && RegExp(r'^\d+$').hasMatch(code)
        ? code.padLeft(5, '0')
        : code;
  }

  void validate() {
    if (name.trim().isEmpty || code != normalizeCode(code, currency)) {
      invalidInvestment('产品资料不完整或不合法。');
    }
  }
}
