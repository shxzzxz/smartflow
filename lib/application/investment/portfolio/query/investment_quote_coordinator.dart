import 'dart:async';
import '../../../../domain/investment/entity/investment_product.dart';
import '../../../../domain/investment/valobj/holding_state.dart';
import '../../../../domain/investment/valobj/investment_enum.dart';
import '../../../../domain/investment/service/investment_valuation.dart';
import '../../../shared/financial_data/market.dart';
import '../../../shared/financial_data/exchange_rate_app_service.dart';
import '../../holding/query/investment_holding_read_models.dart';

typedef _QuoteKey = ({
  InvestmentMarket market,
  String code,
  HoldingVenue venue,
});

/// Shared quote state and request coordination for investment queries.
class InvestmentQuoteCoordinator {
  InvestmentQuoteCoordinator({
    required this.market,
    required this.exchange,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;
  final SecurityMarketData market;
  final ExchangeRateAppService exchange;
  final DateTime Function() _now;
  static const _valuation = InvestmentValuation();
  final _quotes = <_QuoteKey, InvestmentQuote>{};
  final _failures = <_QuoteKey>{};
  final _pending = <_QuoteKey, Future<void>>{};
  Future<void>? _pendingRates;
  final _changes = StreamController<void>.broadcast();
  Stream<void> watchChanges() async* {
    yield null;
    yield* _changes.stream;
  }

  Future<void> dispose() => _changes.close();

  ValuedHolding valueHolding(
    HoldingState holding,
    InvestmentProduct product, {
    required bool archived,
  }) {
    final market = investmentMarketForHolding(product, holding.key.venue);
    final key = market == null
        ? null
        : (market: market, code: product.code, venue: holding.key.venue);
    final quote = key == null ? null : _quotes[key];
    return ValuedHolding(
      holding: holding,
      product: product,
      archived: archived,
      quote: quote,
      value: _valuation.value(holding, product, quote?.price.price),
      quoteFailed: key != null && _failures.contains(key),
    );
  }

  Future<void> refresh(
    Iterable<({InvestmentProduct product, HoldingVenue venue})> requests,
  ) async {
    final keys = <_QuoteKey, InvestmentProduct>{};
    for (final request in requests) {
      final market = investmentMarketForHolding(request.product, request.venue);
      if (market != null) {
        keys[(
              market: market,
              code: request.product.code,
              venue: request.venue,
            )] =
            request.product;
      }
    }
    final rates = _pendingRates ??= _refreshRates().whenComplete(() {
      _pendingRates = null;
    });
    await Future.wait([
      rates,
      ...keys.entries.map(
        (e) => _pending.putIfAbsent(
          e.key,
          () => _refresh(e.key, e.value).whenComplete(() {
            _pending.remove(e.key);
          }),
        ),
      ),
    ]);
    if (!_changes.isClosed) _changes.add(null);
  }

  Future<void> _refreshRates() async {
    try {
      await exchange.refresh(_now(), force: true);
    } on Exception {
      // Existing reference rates remain available when their source is offline.
    }
  }

  Future<void> _refresh(_QuoteKey key, InvestmentProduct product) async {
    try {
      final now = _now().toUtc();
      final day = _valuation.marketDay(now);
      final instrument = (market: key.market.name, code: product.code);
      MarketPrice? price;
      var basis = '收盘价';
      if (key.venue == HoldingVenue.offExchange) {
        price = (await market.latestUnitNav(product.code, day)).value;
        basis = '单位净值';
      } else {
        if (_valuation.usesLatestTrade(key.market, now)) {
          final trade = (await market.latestTrades([
            instrument,
          ], day))[instrument]?.value;
          if (trade != null &&
              _valid(trade, product, now) &&
              _valuation.marketDay(trade.time) == day) {
            price = trade;
            basis = '最新成交价';
          }
        }
        if (price == null) {
          final through = _valuation.closeThrough(key.market, now);
          price = (await market.latestClose(instrument, through)).value;
          if (price != null && price.time.isAfter(through)) price = null;
        }
      }
      if (price == null || !_valid(price, product, now)) {
        _failures.add(key);
        return;
      }
      final old = _quotes[key];
      if (old == null || !price.time.isBefore(old.price.time)) {
        _quotes[key] = InvestmentQuote(price, basis);
      }
      _failures.remove(key);
    } on Exception {
      _failures.add(key);
    }
  }

  bool _valid(MarketPrice p, InvestmentProduct product, DateTime now) =>
      _valuation.accepts(
        price: p.price,
        currency: p.currency,
        time: p.time,
        product: product,
        now: now,
      );
}
