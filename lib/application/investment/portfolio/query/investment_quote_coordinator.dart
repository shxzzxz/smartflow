import 'dart:async';
import 'package:decimal/decimal.dart';
import '../../../../domain/investment/entity/investment_product.dart';
import '../../../../domain/investment/valobj/holding_state.dart';
import '../../../../domain/investment/valobj/investment_enum.dart';
import '../../../../domain/investment/service/investment_valuation.dart';
import '../../../shared/financial_data/security_data.dart';
import '../../../shared/financial_data/exchange_rate_app_service.dart';
import '../../holding/query/investment_holding_read_models.dart';
import 'investment_security_ref.dart';

typedef _QuoteKey = String;

/// Shared quote state and request coordination for investment queries.
class InvestmentQuoteCoordinator {
  InvestmentQuoteCoordinator({
    required this.exchange,
    required this.securityData,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;
  final ExchangeRateAppService exchange;
  final SecurityData securityData;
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
    final key = investmentSecurityRef(product, holding.key.venue)?.cacheKey;
    final cached = key == null ? null : _quotes[key];
    final quote = cached != null && cached.price.currency == product.currency
        ? cached
        : null;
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
    final keys =
        <_QuoteKey, ({InvestmentProduct product, HoldingVenue venue})>{};
    for (final request in requests) {
      final ref = investmentSecurityRef(request.product, request.venue);
      if (ref != null) {
        keys[ref.cacheKey] = request;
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
          () =>
              _refresh(e.key, e.value.product, e.value.venue).whenComplete(() {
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

  Future<void> _refresh(
    _QuoteKey key,
    InvestmentProduct product,
    HoldingVenue venue,
  ) async {
    try {
      final ref = investmentSecurityRef(product, venue)!;
      InvestmentQuote? quote;
      if (ref is OffExchangeFundRef) {
        final result = await securityData.getLatestOffExchangeFundNav(ref);
        final nav = result.value;
        if (nav != null && result.source != null) {
          quote = _quote(
            nav.unitNav,
            nav.currency,
            DateTime.parse('${nav.navDate}T00:00:00Z'),
            result.source!,
            product,
            '单位净值',
          );
        }
      } else {
        final result = ref is StockRef
            ? await securityData.getStockQuote(ref)
            : await securityData.getExchangeFundQuote(ref as ExchangeFundRef);
        final value = result.value;
        if (value != null && result.source != null) {
          final latest = value.lastPrice;
          quote = _quote(
            latest ?? value.previousClose,
            value.currency,
            latest == null ? null : value.time?.at,
            result.source!,
            product,
            latest == null
                ? '昨收价'
                : value.time?.kind == QuoteTimeKind.trade
                ? '最新成交价'
                : '最新价',
          );
        }
      }
      if (quote == null) {
        _failures.add(key);
        return;
      }
      _quotes[key] = quote;
      _failures.remove(key);
    } on Exception {
      _failures.add(key);
    }
  }

  InvestmentQuote? _quote(
    String? rawPrice,
    String? sourceCurrency,
    DateTime? time,
    DataProvider source,
    InvestmentProduct product,
    String basis,
  ) {
    // Time is source metadata, not an investment eligibility condition.
    if (rawPrice == null ||
        sourceCurrency != null && sourceCurrency != product.currency.code) {
      return null;
    }
    final price = Decimal.tryParse(rawPrice);
    if (price == null || price <= Decimal.zero) return null;
    return InvestmentQuote((
      price: price,
      currency: product.currency,
      time: time,
      source: source,
    ), basis);
  }
}
