import 'dart:convert';
import '../../core/money/booking_rates.dart';
import '../../core/money/currency.dart';
import '../../core/money/money.dart';
import '../../domain/investment/valobj/investment_settlement.dart';

Map<String, Object> encodeInvestmentRates(BookingRates rates) => {
  'base': rates.baseCurrency.code,
  'rates': {
    for (final e in rates.rates.entries) e.key.code: e.value.toString(),
  },
};

BookingRates decodeInvestmentRates(Map<String, dynamic> json) =>
    BookingRates(Currency.parse(json['base'] as String), {
      for (final e in (json['rates'] as Map<String, dynamic>).entries)
        Currency.parse(e.key): BookingRates.decodeRate(e.value as String),
    });

String? encodeInvestmentSettlement(InvestmentSettlement? s) => s == null
    ? null
    : jsonEncode({
        'accountId': s.accountId,
        'externalCurrency': s.externalAmount.currency.code,
        'externalMinor': s.externalAmount.minorUnits,
        'platformCurrency': s.platformAmount.currency.code,
        'platformMinor': s.platformAmount.minorUnits,
        'rates': encodeInvestmentRates(s.rates),
      });

InvestmentSettlement? decodeInvestmentSettlement(String? text) {
  if (text == null) return null;
  final json = jsonDecode(text) as Map<String, dynamic>;
  return InvestmentSettlement(
    accountId: json['accountId'] as String,
    externalAmount: Money(
      minorUnits: json['externalMinor'] as int,
      currency: Currency.parse(json['externalCurrency'] as String),
    ),
    platformAmount: Money(
      minorUnits: json['platformMinor'] as int,
      currency: Currency.parse(json['platformCurrency'] as String),
    ),
    rates: decodeInvestmentRates(json['rates'] as Map<String, dynamic>),
  );
}
