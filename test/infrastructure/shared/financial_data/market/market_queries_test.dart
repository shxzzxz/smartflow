import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/shared/financial_data/market.dart';
import 'package:smartflow/application/shared/financial_data/market_data_app_service.dart';
import 'package:smartflow/application/shared/financial_data/market_sources.dart';

class _Trades implements TradeSource {
  _Trades(this.provider, this.fetch);
  @override
  final DataProvider provider;
  final Map<QuoteInstrument, LastTrade?> Function(List<QuoteInstrument>) fetch;
  final calls = <List<QuoteInstrument>>[];
  @override
  int get batchSize => 2;
  @override
  Future<Map<QuoteInstrument, LastTrade?>> latestTrades(
    List<QuoteInstrument> keys,
  ) async {
    calls.add(keys);
    return fetch(keys);
  }
}

void main() {
  final day = DateTime.utc(2026, 11, 30),
      at = day.add(const Duration(hours: 2));
  const a = (market: 'sh', code: '600001'),
      b = (market: 'sz', code: '000001'),
      c = (market: 'sz', code: '000002');
  test(
    'a pinned lookup cannot share the automatic result or fall back',
    () async {
      final tencent = _Trades(
        DataProvider.tencent,
        (keys) => {for (final k in keys) k: (tradedAt: at, price: Decimal.one)},
      );
      final eastmoney = _Trades(
        DataProvider.eastmoney,
        (_) => {a: (tradedAt: at, price: Decimal.fromInt(2))},
      );
      final service = MarketDataAppService([tencent, eastmoney], now: () => at);
      const only = QueryTarget.online(DataProvider.eastmoney);
      final [auto, pinned] = await Future.wait([
        service.latestTrades([a], day),
        service.latestTradesFrom(only, [a, b], day),
      ]);
      expect(auto[a]!.value!.source, DataProvider.tencent);
      expect(pinned[a]!.value!.source, DataProvider.eastmoney);
      expect(pinned[a]!.readMethod, ReadMethod.online);
      expect(pinned[b]!.status, ObservationStatus.absent);
      expect(
        (await service.latestTradesFrom(const QueryTarget.local(), [
          a,
        ], day))[a]!.status,
        ObservationStatus.unsupported,
      );
      expect(tencent.calls.single, [a]);
      expect(eastmoney.calls.single, [a, b]);
    },
  );
  test(
    'overlapping callers share each trade; split by capacity, retry only misses',
    () async {
      final trade = (price: Decimal.one, tradedAt: at);
      final first = _Trades(
        DataProvider.tencent,
        (keys) => {
          for (final k in keys)
            if (k != b) k: trade,
        },
      );
      final second = _Trades(
        DataProvider.eastmoney,
        (keys) => {for (final k in keys) k: trade},
      );
      final query = MarketDataAppService([first, second], now: () => at);
      final both = await Future.wait([
        query.latestTrades([a, b], day),
        query.latestTrades([b, c], day),
      ]);
      expect(first.calls, [
        [a, b],
        [c],
      ]);
      expect(second.calls, [
        [b],
      ]);
      expect(both.first[b]!.value?.source, DataProvider.eastmoney);
      expect(both.last[c]!.value?.currency, QuoteCurrency.cny);
    },
  );
  test(
    'empty plus failed cannot confirm absence; malformed sibling is isolated',
    () async {
      final first = _Trades(
        DataProvider.tencent,
        (_) => {a: (price: Decimal.one, tradedAt: at), b: null},
      );
      final empty = _Trades(DataProvider.eastmoney, (_) => {});
      final result = await MarketDataAppService([
        first,
        empty,
      ], now: () => at).latestTrades([a, b, c], day);
      expect(result[a]!.status, ObservationStatus.found);
      expect(result[b]!.status, ObservationStatus.unavailable);
      expect(result[c]!.status, ObservationStatus.absent);
    },
  );
}
