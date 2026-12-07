import 'package:rational/rational.dart';

import '../../../application/shared/financial_data/cross_rate.dart';
import '../../../application/shared/financial_data/exchange_rate_app_service.dart';
import '../../../core/money/booking_rates.dart';
import '../../../core/money/currency.dart';

/// User confirmations and historical rates take precedence over live quotes.
class BookingRateDraft {
  const BookingRateDraft({
    this.confirmed = const {},
    this.quotes = const {},
    this.historical = const {},
  });

  final Map<Currency, Rational> confirmed;
  final Map<Currency, CrossRate> quotes;
  final Set<Currency> historical;

  BookingRateDraft withQuotes(
    Map<Currency, ExchangeQuote> observations,
    DateTime asOf, {
    required Currency baseCurrency,
  }) => BookingRateDraft(
    confirmed: confirmed,
    historical: historical,
    quotes: Map.unmodifiable({
      for (final currency in Currency.values)
        currency: ?referenceRate(
          original: currency,
          base: baseCurrency,
          asOf: asOf,
          quotes: observations,
        ),
    }),
  );

  BookingRateDraft confirm(Currency currency, Rational? rate) =>
      BookingRateDraft(
        confirmed: Map.unmodifiable({
          for (final entry in confirmed.entries)
            if (entry.key != currency) entry.key: entry.value,
          currency: ?rate,
        }),
        quotes: quotes,
        historical: Set.unmodifiable(historical.where((c) => c != currency)),
      );

  BookingRateDraft retain(Set<Currency> currencies) => BookingRateDraft(
    confirmed: Map.unmodifiable({
      for (final entry in confirmed.entries)
        if (currencies.contains(entry.key)) entry.key: entry.value,
    }),
    quotes: quotes,
    historical: Set.unmodifiable(historical.intersection(currencies)),
  );

  Currency? missing(
    Iterable<Currency> currencies, {
    required Currency baseCurrency,
  }) => currencies
      .where(
        (currency) =>
            currency != baseCurrency &&
            confirmed[currency] == null &&
            quotes[currency] == null,
      )
      .firstOrNull;

  BookingRates? resolve(
    Iterable<Currency> currencies, {
    required Currency baseCurrency,
  }) {
    final units = currencies.toSet()..remove(baseCurrency);
    if (missing(units, baseCurrency: baseCurrency) != null) return null;
    return BookingRates(baseCurrency, {
      for (final currency in units)
        currency: confirmed[currency] ?? quotes[currency]!.rate,
    });
  }
}
