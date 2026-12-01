import 'package:decimal/decimal.dart';

typedef QuoteInstrument = ({String market, String code});
typedef DateRange = ({DateTime start, DateTime end});
typedef LastTrade = ({Decimal price, DateTime tradedAt});
// Calendar dates encoded as UTC midnight; not instants of publication.
typedef DailyPrice = ({DateTime day, Decimal price});

abstract interface class MarketSource {
  String get name;
  String get limitGroup;
}

abstract interface class TradeSource implements MarketSource {
  int get batchSize;
  Future<Map<QuoteInstrument, LastTrade>> latestTrades(
    List<QuoteInstrument> instruments,
  );
}

abstract interface class CloseSource implements MarketSource {
  Future<List<DailyPrice>> dailyCloses(
    QuoteInstrument instrument,
    DateRange range,
  );
}

abstract interface class NavSource implements MarketSource {
  Future<List<DailyPrice>> unitNavs(String shareCode, DateRange range);
}

class QuoteThrottled implements Exception {
  const QuoteThrottled([this.delay]);
  final Duration? delay;
}
