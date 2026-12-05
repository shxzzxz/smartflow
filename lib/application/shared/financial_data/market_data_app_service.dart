import 'dart:async';
import 'dart:math' as math;
import 'package:decimal/decimal.dart';
import 'market.dart';
import 'query_budget.dart';
import 'market_sources.dart';

typedef _TradeKey = ({
  QuoteInstrument instrument,
  DateTime day,
  DataProvider? only,
});

class MarketDataAppService implements SecurityMarketData {
  MarketDataAppService(this._sources, {DateTime Function()? now})
    : _now = now ?? DateTime.now;
  final List<MarketSource> _sources;
  final DateTime Function() _now;

  Future<Observation<ProductName>> lookupProductName(
    ProductMarket market,
    String code,
  ) => _name(market, code, null);

  Future<Observation<ProductName>> lookupProductNameFrom(
    QueryTarget target,
    ProductMarket market,
    String code,
  ) => _name(market, code, target);

  Future<Observation<ProductName>> _name(
    ProductMarket market,
    String code,
    QueryTarget? target,
  ) => financialQuery(() async {
    final sources = _sources.whereType<ProductNameSource>().where(
      (s) =>
          s.coversNames(market) &&
          (target == null || target.provider == s.provider),
    );
    if (sources.isEmpty) return const Observation.unsupported();
    var failed = false;
    for (final source in sources) {
      try {
        final value = await source.lookupName(market, code);
        if (value != null) {
          return Observation.found((name: value, source: source.provider));
        }
      } on Exception {
        failed = true;
      }
    }
    return failed
        ? const Observation.unavailable()
        : const Observation.absent();
  });
  final _pending = <_TradeKey, Future<Observation<MarketPrice>>>{};
  final _batches = <TradeSource, Map<QuoteInstrument, Completer<LastTrade?>>>{};

  @override
  Future<Map<QuoteInstrument, Observation<MarketPrice>>> latestTrades(
    Iterable<QuoteInstrument> instruments,
    DateTime tradingDay,
  ) => _trades(instruments, tradingDay, null);

  Future<Map<QuoteInstrument, Observation<MarketPrice>>> latestTradesFrom(
    QueryTarget target,
    Iterable<QuoteInstrument> instruments,
    DateTime tradingDay,
  ) => target.provider == null
      ? Future.value({
          for (final i in instruments) i: const Observation.unsupported(),
        })
      : _trades(instruments, tradingDay, target.provider);

  Future<Map<QuoteInstrument, Observation<MarketPrice>>> _trades(
    Iterable<QuoteInstrument> instruments,
    DateTime tradingDay,
    DataProvider? only,
  ) async => Map.fromEntries(
    await Future.wait(
      instruments.toSet().map((i) async {
        final key = (instrument: i, day: tradingDay, only: only);
        return MapEntry(
          i,
          await _pending.putIfAbsent(
            key,
            () => financialQuery(() => _latestTrade(i, tradingDay, only))
                .whenComplete(() {
                  _pending.remove(key);
                }),
          ),
        );
      }),
    ),
  );

  Future<Observation<MarketPrice>> _latestTrade(
    QuoteInstrument i,
    DateTime day,
    DataProvider? only,
  ) async {
    final sources = _sources.whereType<TradeSource>().where(
      (s) => only == null || s.provider == only,
    );
    if (sources.isEmpty || i.market != 'sh' && i.market != 'sz') {
      return const Observation.unsupported();
    }
    var failed = false;
    for (final source in sources) {
      try {
        final trade = await _trade(source, i);
        if (trade == null) continue;
        final local = trade.tradedAt.toUtc().add(const Duration(hours: 8));
        if (DateTime.utc(local.year, local.month, local.day) != day ||
            trade.price <= Decimal.zero ||
            trade.tradedAt.isAfter(_now().add(const Duration(minutes: 5)))) {
          continue;
        }
        return Observation.found((
          price: trade.price,
          time: trade.tradedAt,
          source: source.provider,
          currency: QuoteCurrency.cny,
        ));
      } on Exception {
        failed = true;
      }
    }
    return failed
        ? const Observation.unavailable()
        : const Observation.absent();
  }

  Future<LastTrade?> _trade(TradeSource source, QuoteInstrument i) {
    final batch = _batches.putIfAbsent(source, () => {});
    if (batch.isEmpty) {
      scheduleMicrotask(() {
        _batches.remove(source);
        final keys = batch.keys.toList();
        for (var k = 0; k < keys.length; k += source.batchSize) {
          final chunk = keys.sublist(
            k,
            math.min(k + source.batchSize, keys.length),
          );
          Future.sync(() => source.latestTrades(chunk)).then(
            (rows) {
              for (final symbol in chunk) {
                if (rows.containsKey(symbol) && rows[symbol] == null) {
                  batch[symbol]!.completeError(
                    const FormatException('Malformed trade observation'),
                  );
                } else {
                  batch[symbol]!.complete(rows[symbol]);
                }
              }
            },
            onError: (Object error, StackTrace stack) {
              for (final symbol in chunk) {
                batch[symbol]!.completeError(error, stack);
              }
            },
          );
        }
      });
    }
    return batch.putIfAbsent(i, Completer<LastTrade?>.new).future;
  }

  @override
  Future<Observation<MarketPrice>> latestClose(
    QuoteInstrument i,
    DateTime through,
  ) => _close(i, through, null);

  Future<Observation<MarketPrice>> latestCloseFrom(
    QueryTarget target,
    QuoteInstrument i,
    DateTime through,
  ) => _close(i, through, target);

  Future<Observation<MarketPrice>> _close(
    QuoteInstrument i,
    DateTime through,
    QueryTarget? target,
  ) {
    final overseas = i.market == 'hk' || i.market == 'us';
    final local = _now().toUtc().add(
      Duration(
        hours: switch (i.market) {
          'us' => -5,
          _ => 8,
        },
      ),
    );
    final complete = DateTime.utc(
      local.year,
      local.month,
      local.day - (local.hour >= (overseas ? 17 : 15) ? 0 : 1),
    );
    final end = through.isBefore(complete) ? through : complete;
    return _daily(
      i,
      end,
      _sources.whereType<CloseSource>().where(
        (s) =>
            (target == null || s.provider == target.provider) &&
            s.coversClose(i.market),
      ),
      (s, range) => s.dailyCloses(i, range),
    );
  }

  @override
  Future<Observation<MarketPrice>> latestUnitNav(
    String shareCode,
    DateTime through,
  ) => _nav(shareCode, through, null);

  Future<Observation<MarketPrice>> latestUnitNavFrom(
    QueryTarget target,
    String shareCode,
    DateTime through,
  ) => _nav(shareCode, through, target);

  Future<Observation<MarketPrice>> _nav(
    String shareCode,
    DateTime through,
    QueryTarget? target,
  ) => _daily(
    (market: 'fund', code: shareCode),
    through,
    _sources.whereType<NavSource>().where(
      (s) => target == null || s.provider == target.provider,
    ),
    (s, range) => s.unitNavs(shareCode, range),
  );

  Future<Observation<MarketPrice>> _daily<S extends MarketSource>(
    QuoteInstrument i,
    DateTime end,
    Iterable<S> sources,
    Future<List<DailyPrice>> Function(S, DateRange) read,
  ) => financialQuery(() async {
    if (sources.isEmpty) return const Observation.unsupported();
    final range = (start: end.subtract(const Duration(days: 365)), end: end);
    MarketPrice? best;
    var failed = false;
    for (final source in sources) {
      try {
        for (final row in await read(source, range)) {
          if (row.price <= Decimal.zero ||
              row.day.isBefore(range.start) ||
              row.day.isAfter(end) ||
              best != null && !row.day.isAfter(best.time)) {
            continue;
          }
          best = (
            price: row.price,
            time: row.day,
            source: source.provider,
            currency: switch (i.market) {
              'hk' => QuoteCurrency.hkd,
              'us' => QuoteCurrency.usd,
              _ => QuoteCurrency.cny,
            },
          );
        }
        if (best?.time == end) break;
      } on Exception {
        failed = true;
      }
    }
    return best != null
        ? Observation.found(best)
        : failed
        ? const Observation.unavailable()
        : const Observation.absent();
  });
}
