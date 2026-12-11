import '../../../../core/money/booking_rates.dart';
import '../../../../core/money/currency.dart';
import '../../../../core/money/money.dart';

class CreateInvestmentPlatformCommand {
  const CreateInvestmentPlatformCommand({
    required this.name,
    this.openingCash = const {},
    required this.rates,
  });
  final String name;
  final Map<Currency, Money> openingCash;
  final BookingRates rates;
}

class AddInvestmentAccountCommand {
  const AddInvestmentAccountCommand({
    required this.platformId,
    required this.currency,
    required this.openingCash,
    required this.rates,
  });
  final String platformId;
  final Currency currency;
  final Money openingCash;
  final BookingRates rates;
}
