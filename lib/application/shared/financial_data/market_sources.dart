import 'package:decimal/decimal.dart';

import 'market.dart';
export 'observation.dart' show DataProvider;

typedef DateRange = ({DateTime start, DateTime end});
typedef LastTrade = ({Decimal price, DateTime tradedAt});
// Calendar dates encoded as UTC midnight; not instants of publication.
typedef DailyPrice = ({DateTime day, Decimal price});

abstract interface class MarketSource {
  DataProvider get provider;
}

abstract interface class ProductNameSource implements MarketSource {
  bool coversNames(ProductMarket market);
  Future<String?> lookupName(ProductMarket market, String input);
}

abstract interface class TradeSource implements MarketSource {
  int get batchSize;

  /// Omitted: no trade. A null entry means malformed data for this symbol.
  Future<Map<QuoteInstrument, LastTrade?>> latestTrades(
    List<QuoteInstrument> instruments,
  );
}

abstract interface class CloseSource implements MarketSource {
  bool coversClose(String market);
  Future<List<DailyPrice>> dailyCloses(
    QuoteInstrument instrument,
    DateRange range,
  );
}

abstract interface class NavSource implements MarketSource {
  Future<List<DailyPrice>> unitNavs(String shareCode, DateRange range);
}
