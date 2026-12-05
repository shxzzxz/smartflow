import '../../../domain/shared/financial_data/quote_currency.dart';
import 'observation.dart';
import 'parities.dart';
export 'parities.dart' show ExchangeQuote;

typedef ExchangeQuoteSnapshot = ({
  DateTime? checkedAt,
  Map<QuoteCurrency, ExchangeQuote> quotes,
});

abstract interface class ExchangeQuoteStore {
  Future<ExchangeQuoteSnapshot> read();
  Stream<ExchangeQuoteSnapshot> watch();
  Future<void> merge(List<ExchangeQuote> quotes, DateTime checkedAt);
}

class ExchangeRateAppService {
  ExchangeRateAppService(this._store, this._fetch);
  final ExchangeQuoteStore _store;
  final LatestCnyParities _fetch;
  Future<void>? _active;

  Stream<ExchangeQuoteSnapshot> watchLocal() => _store.watch();

  Future<Map<QuoteCurrency, Observation<ExchangeQuote>>> latestCnyParities(
    Set<QuoteCurrency> currencies,
  ) => _fetch(currencies);

  Future<Map<QuoteCurrency, Observation<ExchangeQuote>>> latestCnyParitiesFrom(
    QueryTarget target,
    Set<QuoteCurrency> currencies,
  ) async {
    if (target.provider == DataProvider.safe) return _fetch(currencies);
    if (target.provider != null) {
      return {for (final c in currencies) c: const Observation.unsupported()};
    }
    final snapshot = await _store.read();
    return {
      for (final c in currencies)
        c: switch (snapshot.quotes[c]) {
          final quote? => Observation.found(quote, method: ReadMethod.local),
          null => const Observation.absent(),
        },
    };
  }

  Future<void> refresh(DateTime now, {bool force = false}) =>
      _active ??= _refresh(now, force).whenComplete(() => _active = null);

  Future<void> _refresh(DateTime now, bool force) async {
    final last = (await _store.read()).checkedAt?.toLocal();
    final day = now.toLocal();
    if (!force &&
        last != null &&
        last.year == day.year &&
        last.month == day.month &&
        last.day == day.day) {
      return;
    }
    final quotes = await _fetch(
      QuoteCurrency.values.where((c) => c != QuoteCurrency.cny).toSet(),
    );
    if (quotes.isEmpty ||
        quotes.values.every((r) => r.status == ObservationStatus.unavailable)) {
      throw const FormatException('人民币中间价暂不可用');
    }
    await _store.merge([for (final r in quotes.values) ?r.value], now);
  }
}
