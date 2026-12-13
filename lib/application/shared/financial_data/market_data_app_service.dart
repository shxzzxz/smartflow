import 'package:decimal/decimal.dart';
import 'security_data.dart';
import 'query_budget.dart';

class MarketDataAppService implements SecurityData {
  MarketDataAppService(
    this._securitySources, {
    DateTime Function()? now,
    DataProvider? defaultSecuritySource,
  }) : _defaultSecuritySource = defaultSecuritySource,
       _now = now ?? DateTime.now;
  final List<SecurityDataSource> _securitySources;
  final DataProvider? _defaultSecuritySource;
  final DateTime Function() _now;
  final _securityPending =
      <
        ({String method, SecurityRef ref, DataProvider? source}),
        Future<Observation<Object>>
      >{};

  Future<Observation<T>> _securityQuery<T extends Object>(
    String method,
    SecurityRef ref,
    DataProvider? requested,
    Future<Observation<T>> Function(SecurityDataSource) fetch,
  ) async {
    final pinned = requested ?? _defaultSecuritySource;
    final providers = _providers(method, ref, pinned);
    final adapters = [
      for (final provider in providers)
        ..._securitySources.where((s) => s.provider == provider).take(1),
    ];
    if (adapters.isEmpty) {
      return const Observation.unsupported();
    }
    final key = (method: method, ref: ref, source: pinned);
    final result = await _securityPending.putIfAbsent(
      key,
      () =>
          financialQuery(() async {
            var supported = false;
            Observation<T>? failure;
            for (final adapter in adapters) {
              try {
                final observation = await fetch(adapter);
                if (observation.value case final value?) {
                  _validate(ref, value);
                  return Observation<T>.found(
                    value,
                    source: adapter.provider,
                    fetchedAt: _now().toUtc(),
                  );
                }
                supported |=
                    observation.status != ObservationStatus.unsupported;
                if (observation.status == ObservationStatus.unavailable) {
                  failure = observation;
                }
              } on FormatException {
                failure = Observation<T>.unavailable(
                  reason: 'source_response_invalid',
                );
              } on Exception {
                failure = Observation<T>.unavailable(
                  reason: 'source_unavailable',
                );
              }
            }
            return failure ??
                (supported
                    ? Observation<T>.absent()
                    : Observation<T>.unsupported());
          }).whenComplete(() {
            _securityPending.remove(key);
          }),
    );
    return switch (result.status) {
      ObservationStatus.found => Observation<T>.found(
        result.value! as T,
        source: result.source,
        fetchedAt: result.fetchedAt,
      ),
      ObservationStatus.absent => const Observation.absent(),
      ObservationStatus.unsupported => const Observation.unsupported(),
      ObservationStatus.unavailable => Observation.unavailable(
        reason: result.reason,
      ),
    };
  }

  List<DataProvider> _providers(
    String method,
    SecurityRef ref,
    DataProvider? pinned,
  ) {
    if (pinned != null) return [pinned];
    final quote = method == 'stock_quote' || method == 'exchange_fund_quote';
    if (!quote) return const [DataProvider.eastmoney];
    return switch (ref.exchange) {
      SecurityExchange.sse || SecurityExchange.szse => const [
        DataProvider.tencent,
        DataProvider.eastmoney,
      ],
      SecurityExchange.hkex ||
      SecurityExchange.nasdaq ||
      SecurityExchange.nyse ||
      SecurityExchange.amex => const [DataProvider.yahoo],
      _ => const [DataProvider.eastmoney],
    };
  }

  void _validate(SecurityRef ref, Object value) {
    final SecurityRef returned;
    switch (value) {
      case StockInfo info:
        returned = info.ref;
        if (info.name.trim().isEmpty) {
          throw const FormatException('Missing stock name');
        }
      case FundInfo info:
        returned = info.ref;
        if (info.name.trim().isEmpty) {
          throw const FormatException('Missing fund name');
        }
      case SecurityQuote quote:
        returned = quote.ref;
        if (quote.lastPrice != null && !_positive(quote.lastPrice) ||
            quote.previousClose != null && !_positive(quote.previousClose) ||
            quote.lastPrice == null && quote.previousClose == null) {
          throw const FormatException('Missing quote price');
        }
      case OffExchangeFundNav nav:
        returned = nav.ref;
        final date = DateTime.tryParse('${nav.navDate}T00:00:00Z');
        if (!_positive(nav.unitNav) ||
            !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(nav.navDate) ||
            date?.toIso8601String().substring(0, 10) != nav.navDate) {
          throw const FormatException('Invalid NAV');
        }
      default:
        throw const FormatException('Unknown security response');
    }
    if (returned != ref) {
      throw const FormatException('Security identity mismatch');
    }
  }

  bool _positive(String? value) {
    final price = value == null ? null : Decimal.tryParse(value);
    return price != null && price > Decimal.zero;
  }

  @override
  Future<Observation<StockInfo>> getStockInfo(
    StockRef ref, {
    DataProvider? source,
  }) => _securityQuery('stock_info', ref, source, (s) => s.getStockInfo(ref));
  @override
  Future<Observation<FundInfo>> getFundInfo(
    FundRef ref, {
    DataProvider? source,
  }) => _securityQuery('fund_info', ref, source, (s) => s.getFundInfo(ref));
  @override
  Future<Observation<SecurityQuote<StockRef>>> getStockQuote(
    StockRef ref, {
    DataProvider? source,
  }) => _securityQuery('stock_quote', ref, source, (s) => s.getStockQuote(ref));
  @override
  Future<Observation<SecurityQuote<ExchangeFundRef>>> getExchangeFundQuote(
    ExchangeFundRef ref, {
    DataProvider? source,
  }) => _securityQuery(
    'exchange_fund_quote',
    ref,
    source,
    (s) => s.getExchangeFundQuote(ref),
  );
  @override
  Future<Observation<OffExchangeFundNav>> getLatestOffExchangeFundNav(
    OffExchangeFundRef ref, {
    DataProvider? source,
  }) => _securityQuery(
    'off_exchange_fund_nav',
    ref,
    source,
    (s) => s.getLatestOffExchangeFundNav(ref),
  );
}
