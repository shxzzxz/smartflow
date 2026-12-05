import 'package:decimal/decimal.dart';
import '../../../domain/shared/financial_data/quote_currency.dart';
import 'observation.dart';

export 'observation.dart';
export '../../../domain/shared/financial_data/quote_currency.dart';

typedef QuoteInstrument = ({String market, String code});
typedef MarketPrice = ({
  Decimal price,
  QuoteCurrency currency,
  DateTime time,
  DataProvider source,
});

abstract interface class SecurityMarketData {
  Future<Map<QuoteInstrument, Observation<MarketPrice>>> latestTrades(
    Iterable<QuoteInstrument> instruments,
    DateTime tradingDay,
  );
  Future<Observation<MarketPrice>> latestClose(
    QuoteInstrument instrument,
    DateTime through,
  );
  Future<Observation<MarketPrice>> latestUnitNav(
    String shareCode,
    DateTime through,
  );
}

enum ProductMarket { mainland, hongKong, usa, fund }

typedef ProductName = ({String name, DataProvider source});
typedef LookupProductName =
    Future<Observation<ProductName>> Function(
      ProductMarket market,
      String code,
    );
