import 'package:rational/rational.dart';
import '../../../domain/shared/financial_data/quote_currency.dart';
import 'observation.dart';

typedef ExchangeQuote = ({
  QuoteCurrency currency,
  DateTime date,
  Rational cnyPerUnit,
  DataProvider source,
});

/// A null value means this currency's published cell was malformed, not absent.
typedef ParityRow = ({String currency, DateTime date, Rational? cnyPerUnit});

abstract interface class ParitySource {
  DataProvider get provider;
  Future<List<ParityRow>> fetch({
    required DateTime from,
    required DateTime through,
  });
}

typedef LatestCnyParities =
    Future<Map<QuoteCurrency, Observation<ExchangeQuote>>> Function(
      Set<QuoteCurrency> currencies,
    );
