import '../../../core/money/booking_rates.dart';
import '../../../core/money/money.dart';

/// Both principals are statement facts. Rates are never inferred again on edit.
class InvestmentSettlement {
  const InvestmentSettlement({
    required this.accountId,
    required this.externalAmount,
    required this.platformAmount,
    required this.rates,
  });
  final String accountId;
  final Money externalAmount;
  final Money platformAmount;
  final BookingRates rates;
}
